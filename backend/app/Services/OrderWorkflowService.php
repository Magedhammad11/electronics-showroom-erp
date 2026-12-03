<?php

namespace App\Services;

use App\Enums\OrderAction;
use App\Enums\OrderStatus;
use App\Enums\Permission;
use App\Enums\RoleName;
use App\Events\OrderStatusChanged;
use App\Exceptions\BusinessException;
use App\Exceptions\InvalidTransitionException;
use App\Models\Order;
use App\Models\OrderStatusHistory;
use App\Models\User;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;

/**
 * Enforces the approved order lifecycle (docs/ARCHITECTURE.md §3).
 *
 * Every transition: locks the order row (SELECT ... FOR UPDATE), re-reads its status, checks the
 * transition against OrderStatus, applies stock effects through InventoryService, writes history
 * + audit, all in ONE transaction. Concurrent or repeated calls therefore see the new status and
 * fail with INVALID_TRANSITION instead of reserving/releasing/deducting twice.
 */
class OrderWorkflowService
{
    public const PROOF_DISK = 'local';

    public function __construct(
        private readonly InventoryService $inventory,
        private readonly AuditLogger $audit,
        private readonly SettingsService $settings,
    ) {}

    public function approve(Order $order, User $actor): Order
    {
        return $this->transition($order, $actor, OrderStatus::Approved, function (Order $o) use ($actor) {
            if ($o->stock_reserved_at !== null) {
                throw new BusinessException(__('messages.orders.already_reserved'), 'ALREADY_RESERVED', 409);
            }
            $this->inventory->reserveForOrder($o, $actor);
            $o->forceFill(['approved_by' => $actor->id, 'approved_at' => now(), 'stock_reserved_at' => now()]);
        });
    }

    public function reject(Order $order, User $actor, string $reason): Order
    {
        return $this->transition($order, $actor, OrderStatus::Rejected, function (Order $o) use ($reason) {
            $o->forceFill(['rejection_reason' => $reason]);
        }, $reason);
    }

    public function prepare(Order $order, User $actor): Order
    {
        return $this->transition($order, $actor, OrderStatus::Preparing);
    }

    public function ready(Order $order, User $actor): Order
    {
        return $this->transition($order, $actor, OrderStatus::ReadyForPickup);
    }

    public function assignDelivery(Order $order, User $actor, User $representative): Order
    {
        if (! $representative->isActive() || ! $representative->hasRole(RoleName::Delivery)) {
            throw new BusinessException(__('messages.orders.invalid_delivery_user'), 'INVALID_DELIVERY_USER', 422);
        }

        return $this->transition($order, $actor, OrderStatus::Assigned, function (Order $o) use ($representative) {
            $o->forceFill(['delivery_id' => $representative->id, 'assigned_at' => now()]);
        }, $representative->name);
    }

    /** received / out_for_delivery / arrived — strictly in order, by the assigned representative. */
    public function updateDeliveryStatus(Order $order, User $actor, OrderStatus $status, ?string $notes = null): Order
    {
        if (! in_array($status, [OrderStatus::Received, OrderStatus::OutForDelivery, OrderStatus::Arrived], true)) {
            throw new InvalidTransitionException($order->status, $status);
        }

        return $this->transition($order, $actor, $status, function (Order $o) use ($actor) {
            $this->assertAssignedRepresentative($o, $actor);
        }, $notes);
    }

    /**
     * arrived -> delivered: final stock deduction (reserved -> sold).
     *
     * @param  array{recipient_name?:string|null, notes?:string|null}  $data
     */
    public function confirmDelivery(Order $order, User $actor, array $data, ?UploadedFile $proof = null, ?UploadedFile $signature = null): Order
    {
        if ($this->settings->get('delivery_proof_required') && ! $proof && ! $signature) {
            throw new BusinessException(__('messages.orders.delivery_proof_required'), 'DELIVERY_PROOF_REQUIRED', 422);
        }

        $stored = [];
        try {
            if ($proof) {
                $stored['delivery_proof_path'] = $proof->store("delivery-proofs/{$order->id}", self::PROOF_DISK);
            }
            if ($signature) {
                $stored['signature_path'] = $signature->store("delivery-proofs/{$order->id}", self::PROOF_DISK);
            }

            return $this->transition($order, $actor, OrderStatus::Delivered, function (Order $o) use ($actor, $data, $stored) {
                $this->assertAssignedRepresentative($o, $actor);
                if ($o->stock_reserved_at === null || $o->stock_released_at !== null || $o->stock_committed_at !== null) {
                    throw new BusinessException(__('messages.orders.stock_state_invalid'), 'STOCK_STATE_INVALID', 409);
                }
                $this->inventory->commitForOrder($o, $actor);
                $o->forceFill(array_merge($stored, [
                    'delivered_at' => now(),
                    'stock_committed_at' => now(),
                    'recipient_name' => $data['recipient_name'] ?? null,
                    'delivery_notes' => $data['notes'] ?? null,
                ]));
            }, $data['notes'] ?? null);
        } catch (\Throwable $e) {
            foreach ($stored as $path) {
                Storage::disk(self::PROOF_DISK)->delete($path);
            }
            throw $e;
        }
    }

    /** Cancel before delivery; releases the reservation exactly once if one exists. */
    public function cancel(Order $order, User $actor, string $reason): Order
    {
        return $this->transition($order, $actor, OrderStatus::Cancelled, function (Order $o, OrderStatus $from) use ($actor, $reason) {
            if ($from->holdsReservation()) {
                if ($o->stock_reserved_at === null || $o->stock_released_at !== null || $o->stock_committed_at !== null) {
                    throw new BusinessException(__('messages.orders.stock_state_invalid'), 'STOCK_STATE_INVALID', 409);
                }
                $this->inventory->releaseForOrder($o, $actor, $reason);
                $o->forceFill(['stock_released_at' => now()]);
            }
            $o->forceFill([
                'cancellation_reason' => $reason,
                'cancelled_by' => $actor->id,
                'cancelled_at' => now(),
            ]);
        }, $reason);
    }

    /**
     * Actions the given user may perform right now (drives the buttons in Flutter;
     * every action is still re-validated server-side when called).
     *
     * @return list<string>
     */
    public function allowedActions(Order $order, User $user): array
    {
        $s = $order->status;
        $isRep = $user->hasPermission(Permission::OrdersDeliver)
            && ($order->delivery_id === $user->id || $user->isSuperAdmin());

        $actions = [];
        if ($s === OrderStatus::PendingApproval && $user->hasPermission(Permission::OrdersApprove)) {
            $actions[] = OrderAction::Approve;
            $actions[] = OrderAction::Reject;
        }
        if ($s === OrderStatus::Approved && $user->hasPermission(Permission::OrdersProcess)) {
            $actions[] = OrderAction::Prepare;
        }
        if ($s === OrderStatus::Preparing && $user->hasPermission(Permission::OrdersProcess)) {
            $actions[] = OrderAction::Ready;
        }
        if (in_array($s, [OrderStatus::ReadyForPickup, OrderStatus::Assigned], true) && $user->hasPermission(Permission::OrdersAssignDelivery)) {
            $actions[] = OrderAction::AssignDelivery;
        }
        if ($isRep && $order->delivery_id !== null) {
            $actions = array_merge($actions, match ($s) {
                OrderStatus::Assigned => [OrderAction::MarkReceived],
                OrderStatus::Received => [OrderAction::MarkOutForDelivery],
                OrderStatus::OutForDelivery => [OrderAction::MarkArrived],
                OrderStatus::Arrived => [OrderAction::ConfirmDelivery],
                default => [],
            });
        }
        if (! $s->isFinal() && $user->hasPermission(Permission::OrdersCancel)) {
            $actions[] = OrderAction::Cancel;
        }
        if ($s === OrderStatus::Delivered && $user->hasPermission(Permission::InvoicesCreate) && ! $order->invoice()->exists()) {
            $actions[] = OrderAction::CreateInvoice;
        }

        return array_map(fn (OrderAction $a) => $a->value, $actions);
    }

    /**
     * @param  (callable(Order, OrderStatus): void)|null  $effects
     */
    private function transition(Order $order, User $actor, OrderStatus $to, ?callable $effects = null, ?string $notes = null): Order
    {
        [$locked, $from, $previousDeliveryId] = DB::transaction(function () use ($order, $actor, $to, $effects, $notes) {
            /** @var Order $locked */
            $locked = Order::query()->whereKey($order->id)->lockForUpdate()->firstOrFail();
            $from = $locked->status;
            $previousDeliveryId = $locked->delivery_id;

            if (! $from->canTransitionTo($to)) {
                throw new InvalidTransitionException($from, $to);
            }

            $locked->load('items');
            if ($effects) {
                $effects($locked, $from);
            }

            $locked->status = $to;
            $locked->save();

            OrderStatusHistory::create([
                'order_id' => $locked->id,
                'from_status' => $from,
                'to_status' => $to,
                'user_id' => $actor->id,
                'notes' => $notes,
            ]);

            $this->audit->log('order.'.$to->value, 'order', $locked->id,
                ['status' => $from->value],
                array_filter(['status' => $to->value, 'notes' => $notes, 'delivery_id' => $locked->delivery_id]),
                $actor);

            return [$locked, $from, $previousDeliveryId];
        }, 3);

        event(new OrderStatusChanged(
            $locked,
            $from,
            $actor->id,
            $previousDeliveryId !== $locked->delivery_id ? $previousDeliveryId : null,
        ));

        return $locked;
    }

    private function assertAssignedRepresentative(Order $order, User $actor): void
    {
        if ($order->delivery_id !== $actor->id && ! $actor->isSuperAdmin()) {
            throw new BusinessException(__('messages.orders.not_assigned_to_you'), 'FORBIDDEN', 403);
        }
    }
}

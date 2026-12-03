<?php

namespace App\Listeners;

use App\Enums\OrderStatus;
use App\Enums\RoleName;
use App\Events\OrderCreated;
use App\Events\OrderStatusChanged;
use App\Models\Order;
use App\Models\User;
use App\Services\NotificationService;
use Illuminate\Support\Collection;

/**
 * Notification matrix (product spec §11):
 *  New order            -> managers
 *  Approved / Rejected  -> technician
 *  Preparing            -> technician + managers
 *  Ready for pickup     -> technician + delivery representatives
 *  Delivery assigned    -> assigned representative
 *  Out for delivery     -> technician + managers
 *  Delivered            -> technician + managers
 *  Cancelled            -> technician + assigned representative + managers
 * The user who performed the action is never notified about it.
 */
class SendOrderNotifications
{
    public function __construct(private readonly NotificationService $notifications) {}

    public function handleCreated(OrderCreated $event): void
    {
        $order = $event->order->loadMissing('technician');
        $this->notifications->notifyManagers(
            'order.created',
            $this->text('order_created.title', $order),
            $this->text('order_created.body', $order),
            $order->id,
            ['order_id' => (string) $order->id, 'status' => $order->status->value],
            $order->technician_id,
        );
    }

    public function handleStatusChanged(OrderStatusChanged $event): void
    {
        $order = $event->order->loadMissing(['technician', 'delivery']);
        $status = $order->status;

        $recipients = match ($status) {
            OrderStatus::Approved, OrderStatus::Rejected => $this->users($order->technician),
            OrderStatus::Preparing, OrderStatus::OutForDelivery, OrderStatus::Delivered => $this->users($order->technician)->merge($this->notifications->managers()),
            OrderStatus::ReadyForPickup => $this->users($order->technician)->merge(
                User::query()->active()->withRole(RoleName::Delivery)->get()
            ),
            OrderStatus::Assigned => $this->users($order->delivery),
            OrderStatus::Cancelled => $this->users($order->technician, $order->delivery)->merge($this->notifications->managers()),
            default => collect(),
        };

        if ($recipients->isEmpty()) {
            return;
        }

        $this->notifications->send(
            $recipients,
            'order.'.$status->value,
            $this->text("order_{$status->value}.title", $order),
            $this->text("order_{$status->value}.body", $order),
            $order->id,
            ['order_id' => (string) $order->id, 'status' => $status->value],
            $event->actorId,
        );
    }

    /** @return Collection<int, User> */
    private function users(?User ...$users): Collection
    {
        return collect($users)->filter()->values();
    }

    private function text(string $key, Order $order): string
    {
        return __('messages.notifications.'.$key, [
            'number' => $order->order_number,
            'technician' => $order->technician?->name,
            'delivery' => $order->delivery?->name,
            'customer' => $order->customer_name,
            'reason' => $order->rejection_reason ?? $order->cancellation_reason,
        ], config('app.locale'));
    }
}

<?php

namespace App\Services;

use App\Enums\InventoryTransactionType as Type;
use App\Events\InventoryUpdated;
use App\Exceptions\BusinessException;
use App\Exceptions\InsufficientStockException;
use App\Models\Inventory;
use App\Models\InventoryTransaction;
use App\Models\Invoice;
use App\Models\Order;
use App\Models\Product;
use App\Models\User;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use LogicException;

/**
 * The ONLY place that changes inventory quantities.
 *
 * Every mutation: runs inside a DB transaction, locks the affected `inventories` rows with
 * SELECT ... FOR UPDATE in ascending product_id order (deadlock-safe), validates, updates,
 * and writes one `inventory_transactions` row with before/after snapshots.
 */
class InventoryService
{
    public function __construct(
        private readonly AuditLogger $audit,
        private readonly NotificationService $notifications,
        private readonly SettingsService $settings,
    ) {}

    public function stockIn(Product $product, int $quantity, User $user, ?string $notes = null): InventoryTransaction
    {
        if ($quantity < 1) {
            throw new BusinessException(__('messages.inventory.invalid_quantity'), 'VALIDATION_ERROR', 422);
        }

        return DB::transaction(function () use ($product, $quantity, $user, $notes) {
            $inv = $this->lock([$product->id])->get($product->id);
            $before = $this->snapshot($inv);
            $inv->available_quantity += $quantity;
            $inv->save();

            return $this->record($inv, Type::StockIn, $quantity, $before, $user, notes: $notes);
        }, 3);
    }

    /** Manager-approved correction of the available quantity (reason is mandatory). */
    public function adjust(Product $product, int $newAvailable, string $reason, User $user): InventoryTransaction
    {
        return DB::transaction(function () use ($product, $newAvailable, $reason, $user) {
            $inv = $this->lock([$product->id])->get($product->id);
            $delta = $newAvailable - $inv->available_quantity;

            if ($delta === 0) {
                throw new BusinessException(__('messages.inventory.adjust_no_change'), 'NO_CHANGE', 422);
            }

            $before = $this->snapshot($inv);
            $inv->available_quantity = $newAvailable;
            $inv->save();

            $tx = $this->record($inv, Type::Adjustment, $delta, $before, $user, notes: $reason);
            $this->audit->log('inventory.adjusted', 'product', $product->id,
                ['available_quantity' => $before['available']],
                ['available_quantity' => $newAvailable, 'reason' => $reason], $user);

            return $tx;
        }, 3);
    }

    /** available -> reserved for every order line. All-or-nothing. */
    public function reserveForOrder(Order $order, User $user): void
    {
        $this->assertInTransaction();
        $lines = $this->orderLines($order);
        $rows = $this->lock(array_keys($lines));
        $this->assertAvailable($rows, $lines, $order->items->pluck('product_name', 'product_id')->all());

        foreach ($lines as $productId => $qty) {
            $inv = $rows->get($productId);
            $before = $this->snapshot($inv);
            $inv->available_quantity -= $qty;
            $inv->reserved_quantity += $qty;
            $inv->save();
            $this->record($inv, Type::Reserve, $qty, $before, $user, orderId: $order->id);
        }
    }

    /** reserved -> available (cancellation before delivery). */
    public function releaseForOrder(Order $order, User $user, ?string $notes = null): void
    {
        $this->assertInTransaction();
        $lines = $this->orderLines($order);
        $rows = $this->lock(array_keys($lines));

        foreach ($lines as $productId => $qty) {
            $inv = $rows->get($productId);
            $this->assertReservedCovers($inv, $qty);
            $before = $this->snapshot($inv);
            $inv->reserved_quantity -= $qty;
            $inv->available_quantity += $qty;
            $inv->save();
            $this->record($inv, Type::Release, $qty, $before, $user, orderId: $order->id, notes: $notes);
        }
    }

    /** reserved -> sold (final deduction on delivery). */
    public function commitForOrder(Order $order, User $user): void
    {
        $this->assertInTransaction();
        $lines = $this->orderLines($order);
        $rows = $this->lock(array_keys($lines));

        foreach ($lines as $productId => $qty) {
            $inv = $rows->get($productId);
            $this->assertReservedCovers($inv, $qty);
            $before = $this->snapshot($inv);
            $inv->reserved_quantity -= $qty;
            $inv->sold_quantity += $qty;
            $inv->save();
            $this->record($inv, Type::Deliver, $qty, $before, $user, orderId: $order->id);
        }
    }

    /**
     * available -> sold for a POS invoice. All-or-nothing.
     *
     * @param  array<int,int>  $lines  product_id => quantity
     * @param  array<int,string>  $names  product_id => name (for error messages)
     */
    public function sellForInvoice(Invoice $invoice, array $lines, array $names, User $user): void
    {
        $this->assertInTransaction();
        $rows = $this->lock(array_keys($lines));
        $this->assertAvailable($rows, $lines, $names);

        foreach ($lines as $productId => $qty) {
            $inv = $rows->get($productId);
            $before = $this->snapshot($inv);
            $inv->available_quantity -= $qty;
            $inv->sold_quantity += $qty;
            $inv->save();
            $this->record($inv, Type::Sale, $qty, $before, $user, invoiceId: $invoice->id);
        }
    }

    /** sold -> available when a POS invoice is cancelled. */
    public function reverseSaleForInvoice(Invoice $invoice, User $user, ?string $notes = null): void
    {
        $this->assertInTransaction();
        $lines = $invoice->items->pluck('quantity', 'product_id')->map(fn ($q) => (int) $q)->all();
        $rows = $this->lock(array_keys($lines));

        foreach ($lines as $productId => $qty) {
            $inv = $rows->get($productId);
            if ($inv->sold_quantity < $qty) {
                throw new LogicException("Inventory integrity error: sold < {$qty} for product {$productId}");
            }
            $before = $this->snapshot($inv);
            $inv->sold_quantity -= $qty;
            $inv->available_quantity += $qty;
            $inv->save();
            $this->record($inv, Type::SaleReversal, $qty, $before, $user, invoiceId: $invoice->id, notes: $notes);
        }
    }

    /**
     * Lock inventory rows (creating missing ones) in ascending product_id order.
     *
     * @param  list<int>  $productIds
     * @return Collection<int, Inventory>
     */
    private function lock(array $productIds): Collection
    {
        $ids = array_values(array_unique(array_map('intval', $productIds)));
        sort($ids);

        $rows = Inventory::query()->whereIn('product_id', $ids)->orderBy('product_id')->lockForUpdate()->get()->keyBy('product_id');

        $missing = array_diff($ids, $rows->keys()->all());
        if ($missing !== []) {
            foreach ($missing as $id) {
                Inventory::query()->insertOrIgnore(['product_id' => $id, 'created_at' => now(), 'updated_at' => now()]);
            }

            return $this->lock($ids);
        }

        return $rows;
    }

    /** @return array<int,int> product_id => quantity */
    private function orderLines(Order $order): array
    {
        $order->loadMissing('items');

        return $order->items->pluck('quantity', 'product_id')->map(fn ($q) => (int) $q)->all();
    }

    /**
     * @param  Collection<int, Inventory>  $rows
     * @param  array<int,int>  $lines
     * @param  array<int,string>  $names
     */
    private function assertAvailable(Collection $rows, array $lines, array $names): void
    {
        $shortages = [];
        foreach ($lines as $productId => $qty) {
            $available = $rows->get($productId)?->available_quantity ?? 0;
            if ($qty > $available) {
                $shortages[] = [
                    'product_id' => $productId,
                    'product_name' => $names[$productId] ?? (string) $productId,
                    'requested' => $qty,
                    'available' => $available,
                ];
            }
        }

        if ($shortages !== []) {
            throw new InsufficientStockException($shortages);
        }
    }

    private function assertReservedCovers(Inventory $inv, int $qty): void
    {
        if ($inv->reserved_quantity < $qty) {
            throw new LogicException("Inventory integrity error: reserved < {$qty} for product {$inv->product_id}");
        }
    }

    private function assertInTransaction(): void
    {
        if (DB::transactionLevel() < 1) {
            throw new LogicException('Inventory changes must run inside a database transaction.');
        }
    }

    /** @return array{available:int, reserved:int, sold:int} */
    private function snapshot(Inventory $inv): array
    {
        return [
            'available' => $inv->available_quantity,
            'reserved' => $inv->reserved_quantity,
            'sold' => $inv->sold_quantity,
        ];
    }

    private function record(
        Inventory $inv,
        Type $type,
        int $quantity,
        array $before,
        User $user,
        ?int $orderId = null,
        ?int $invoiceId = null,
        ?string $notes = null,
    ): InventoryTransaction {
        $tx = InventoryTransaction::create([
            'product_id' => $inv->product_id,
            'user_id' => $user->id,
            'order_id' => $orderId,
            'invoice_id' => $invoiceId,
            'type' => $type,
            'quantity' => $quantity,
            'available_before' => $before['available'],
            'available_after' => $inv->available_quantity,
            'reserved_before' => $before['reserved'],
            'reserved_after' => $inv->reserved_quantity,
            'sold_before' => $before['sold'],
            'sold_after' => $inv->sold_quantity,
            'notes' => $notes,
        ]);

        event(new InventoryUpdated($inv->product_id, $inv->available_quantity, $inv->reserved_quantity, $inv->sold_quantity));
        $this->maybeAlertLowStock($inv, $before['available']);

        return $tx;
    }

    /** Notify managers once, when available stock crosses down to the minimum level. */
    private function maybeAlertLowStock(Inventory $inv, int $availableBefore): void
    {
        if (! $this->settings->get('low_stock_alerts')) {
            return;
        }

        $product = Product::withTrashed()->find($inv->product_id);
        if (! $product || $product->minimum_stock < 1) {
            return;
        }

        if ($availableBefore > $product->minimum_stock && $inv->available_quantity <= $product->minimum_stock) {
            $this->notifications->notifyManagers(
                'inventory.low_stock',
                __('messages.notifications.low_stock.title', [], config('app.locale')),
                __('messages.notifications.low_stock.body', [
                    'name' => $product->name,
                    'code' => $product->code,
                    'available' => $inv->available_quantity,
                ], config('app.locale')),
                $product->id,
            );
        }
    }
}

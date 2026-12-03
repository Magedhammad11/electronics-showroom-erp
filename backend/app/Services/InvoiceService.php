<?php

namespace App\Services;

use App\Enums\InvoiceSource;
use App\Enums\InvoiceStatus;
use App\Enums\OrderStatus;
use App\Enums\PaymentMethod;
use App\Exceptions\BusinessException;
use App\Models\Invoice;
use App\Models\Order;
use App\Models\User;
use Illuminate\Support\Facades\DB;

class InvoiceService
{
    public function __construct(
        private readonly InventoryService $inventory,
        private readonly AuditLogger $audit,
    ) {}

    /** One invoice per delivered order. No stock movement: it was deducted on delivery. */
    public function createForOrder(Order $order, User $user, PaymentMethod $method): Invoice
    {
        $invoice = DB::transaction(function () use ($order, $user, $method) {
            /** @var Order $locked */
            $locked = Order::query()->whereKey($order->id)->lockForUpdate()->firstOrFail();

            if ($locked->status !== OrderStatus::Delivered) {
                throw new BusinessException(__('messages.invoices.order_not_delivered'), 'ORDER_NOT_DELIVERED', 409);
            }
            if (Invoice::query()->where('order_id', $locked->id)->exists()) {
                throw new BusinessException(__('messages.invoices.order_already_invoiced'), 'ORDER_ALREADY_INVOICED', 409);
            }

            $locked->load('items');
            $invoice = Invoice::create([
                'source' => InvoiceSource::Order,
                'order_id' => $locked->id,
                'customer_name' => $locked->customer_name,
                'customer_phone' => $locked->customer_phone,
                'subtotal' => $locked->total_amount,
                'discount' => 0,
                'total' => $locked->total_amount,
                'payment_method' => $method,
                'status' => InvoiceStatus::Paid,
                'created_by' => $user->id,
            ]);
            $invoice->invoice_number = sprintf('INV-%s-%06d', now()->format('Y'), $invoice->id);
            $invoice->save();

            foreach ($locked->items as $item) {
                $invoice->items()->create($item->only(['product_id', 'product_name', 'product_code', 'quantity', 'unit_price', 'total_price']));
            }

            $this->audit->log('invoice.created', 'invoice', $invoice->id, [], [
                'invoice_number' => $invoice->invoice_number,
                'source' => InvoiceSource::Order->value,
                'order_number' => $locked->order_number,
                'total' => (float) $invoice->total,
                'payment_method' => $method->value,
            ], $user);

            return $invoice;
        }, 3);

        return $invoice->load(['items', 'creator', 'order']);
    }

    /** Manager cancellation. POS invoices return their quantities to available stock (once). */
    public function cancel(Invoice $invoice, User $user, string $reason): Invoice
    {
        $invoice = DB::transaction(function () use ($invoice, $user, $reason) {
            /** @var Invoice $locked */
            $locked = Invoice::query()->whereKey($invoice->id)->lockForUpdate()->firstOrFail();

            if ($locked->status === InvoiceStatus::Cancelled) {
                throw new BusinessException(__('messages.invoices.already_cancelled'), 'INVOICE_ALREADY_CANCELLED', 409);
            }

            $locked->load('items');
            if ($locked->source === InvoiceSource::Pos) {
                $this->inventory->reverseSaleForInvoice($locked, $user, $reason);
            }

            $locked->forceFill([
                'status' => InvoiceStatus::Cancelled,
                'cancelled_by' => $user->id,
                'cancelled_at' => now(),
                'cancel_reason' => $reason,
            ])->save();

            $this->audit->log('invoice.cancelled', 'invoice', $locked->id,
                ['status' => InvoiceStatus::Paid->value],
                ['status' => InvoiceStatus::Cancelled->value, 'reason' => $reason, 'stock_restored' => $locked->source === InvoiceSource::Pos],
                $user);

            return $locked;
        }, 3);

        return $invoice->load(['items', 'creator', 'canceller', 'order']);
    }

    public function markPrinted(Invoice $invoice, User $user): Invoice
    {
        Invoice::query()->whereKey($invoice->id)->increment('print_count');
        $invoice->refresh();
        $this->audit->log('invoice.printed', 'invoice', $invoice->id, [], ['print_count' => $invoice->print_count], $user);

        return $invoice;
    }
}

<?php

namespace App\Services;

use App\Enums\InvoiceSource;
use App\Enums\InvoiceStatus;
use App\Enums\PaymentMethod;
use App\Enums\Permission;
use App\Exceptions\BusinessException;
use App\Models\Invoice;
use App\Models\Product;
use App\Models\User;
use Illuminate\Support\Facades\DB;

class PosService
{
    public function __construct(
        private readonly InventoryService $inventory,
        private readonly AuditLogger $audit,
    ) {}

    /**
     * Direct showroom sale. Stock check, stock deduction and invoice creation happen in ONE
     * database transaction: either everything is saved or nothing is.
     *
     * @param  array{items: list<array{product_id:int, quantity:int}>, payment_method:string,
     *               discount?:float|null, customer_name?:string|null, customer_phone?:string|null, notes?:string|null}  $data
     */
    public function checkout(User $cashier, array $data): Invoice
    {
        $discount = round((float) ($data['discount'] ?? 0), 2);
        if ($discount > 0 && ! $cashier->hasPermission(Permission::PosDiscount)) {
            throw new BusinessException(__('messages.pos.discount_not_allowed'), 'FORBIDDEN', 403);
        }

        $invoice = DB::transaction(function () use ($cashier, $data, $discount) {
            $lines = [];
            foreach ($data['items'] as $item) {
                $lines[(int) $item['product_id']] = (int) $item['quantity'];
            }

            $products = Product::query()->whereIn('id', array_keys($lines))->get()->keyBy('id');
            foreach (array_keys($lines) as $productId) {
                $product = $products->get($productId);
                if (! $product || ! $product->isActive()) {
                    throw new BusinessException(__('messages.orders.product_unavailable', ['id' => $productId]), 'PRODUCT_UNAVAILABLE', 422);
                }
            }

            $subtotal = 0.0;
            foreach ($lines as $productId => $qty) {
                $subtotal += $qty * (float) $products->get($productId)->selling_price;
            }
            $subtotal = round($subtotal, 2);

            if ($discount > $subtotal) {
                throw new BusinessException(__('messages.pos.discount_exceeds'), 'VALIDATION_ERROR', 422, [
                    'discount' => [__('messages.pos.discount_exceeds')],
                ]);
            }

            $invoice = Invoice::create([
                'source' => InvoiceSource::Pos,
                'customer_name' => $data['customer_name'] ?? null,
                'customer_phone' => $data['customer_phone'] ?? null,
                'subtotal' => $subtotal,
                'discount' => $discount,
                'total' => round($subtotal - $discount, 2),
                'payment_method' => PaymentMethod::from($data['payment_method']),
                'status' => InvoiceStatus::Paid,
                'notes' => $data['notes'] ?? null,
                'created_by' => $cashier->id,
            ]);
            $invoice->invoice_number = sprintf('INV-%s-%06d', now()->format('Y'), $invoice->id);
            $invoice->save();

            foreach ($lines as $productId => $qty) {
                $product = $products->get($productId);
                $invoice->items()->create([
                    'product_id' => $productId,
                    'product_name' => $product->name,
                    'product_code' => $product->code,
                    'quantity' => $qty,
                    'unit_price' => $product->selling_price,
                    'total_price' => round($qty * (float) $product->selling_price, 2),
                ]);
            }

            $this->inventory->sellForInvoice($invoice, $lines, $products->pluck('name', 'id')->all(), $cashier);

            $this->audit->log('invoice.created', 'invoice', $invoice->id, [], [
                'invoice_number' => $invoice->invoice_number,
                'source' => InvoiceSource::Pos->value,
                'total' => (float) $invoice->total,
                'discount' => $discount,
                'payment_method' => $invoice->payment_method->value,
            ], $cashier);

            return $invoice;
        }, 3);

        return $invoice->load(['items', 'creator']);
    }
}

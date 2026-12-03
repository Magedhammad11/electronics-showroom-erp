<?php

namespace App\Services;

use App\Enums\OrderStatus;
use App\Events\OrderCreated;
use App\Exceptions\BusinessException;
use App\Exceptions\InsufficientStockException;
use App\Models\Order;
use App\Models\OrderStatusHistory;
use App\Models\Product;
use App\Models\User;
use Illuminate\Support\Facades\DB;

class OrderService
{
    public function __construct(private readonly AuditLogger $audit) {}

    /**
     * Technician creates an order from the customer's location. Prices come from the
     * database (never from the client) and are frozen on the order lines.
     *
     * @param  array{items: list<array{product_id:int, quantity:int}>}  $data
     */
    public function create(User $technician, array $data): Order
    {
        $order = DB::transaction(function () use ($technician, $data) {
            $lines = [];
            foreach ($data['items'] as $item) {
                $lines[(int) $item['product_id']] = (int) $item['quantity'];
            }

            $products = Product::query()->with('inventory')->whereIn('id', array_keys($lines))->get()->keyBy('id');

            $shortages = [];
            foreach ($lines as $productId => $qty) {
                $product = $products->get($productId);
                if (! $product || ! $product->isActive()) {
                    throw new BusinessException(
                        __('messages.orders.product_unavailable', ['id' => $productId]),
                        'PRODUCT_UNAVAILABLE',
                        422,
                    );
                }
                $available = $product->inventory?->available_quantity ?? 0;
                if ($qty > $available) {
                    $shortages[] = ['product_id' => $productId, 'product_name' => $product->name, 'requested' => $qty, 'available' => $available];
                }
            }
            // Early feedback only; the authoritative, locked check happens at approval.
            if ($shortages !== []) {
                throw new InsufficientStockException($shortages);
            }

            $total = 0.0;
            foreach ($lines as $productId => $qty) {
                $total += $qty * (float) $products->get($productId)->selling_price;
            }

            $order = Order::create([
                'technician_id' => $technician->id,
                'customer_name' => $data['customer_name'],
                'customer_phone' => $data['customer_phone'],
                'governorate' => $data['governorate'],
                'city' => $data['city'],
                'area' => $data['area'],
                'address' => $data['address'],
                'latitude' => $data['latitude'] ?? null,
                'longitude' => $data['longitude'] ?? null,
                'work_description' => $data['work_description'] ?? null,
                'notes' => $data['notes'] ?? null,
                'status' => OrderStatus::PendingApproval,
                'total_amount' => round($total, 2),
            ]);
            $order->order_number = sprintf('ORD-%s-%06d', now()->format('Ymd'), $order->id);
            $order->save();

            foreach ($lines as $productId => $qty) {
                $product = $products->get($productId);
                $order->items()->create([
                    'product_id' => $productId,
                    'product_name' => $product->name,
                    'product_code' => $product->code,
                    'quantity' => $qty,
                    'unit_price' => $product->selling_price,
                    'total_price' => round($qty * (float) $product->selling_price, 2),
                ]);
            }

            OrderStatusHistory::create([
                'order_id' => $order->id,
                'from_status' => null,
                'to_status' => OrderStatus::PendingApproval,
                'user_id' => $technician->id,
            ]);

            $this->audit->log('order.created', 'order', $order->id, [], [
                'order_number' => $order->order_number,
                'total_amount' => (float) $order->total_amount,
                'items' => $lines,
            ], $technician);

            return $order;
        }, 3);

        event(new OrderCreated($order));

        return $order;
    }
}

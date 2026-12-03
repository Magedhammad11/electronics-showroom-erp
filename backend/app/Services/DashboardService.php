<?php

namespace App\Services;

use App\Enums\InvoiceStatus;
use App\Enums\OrderStatus;
use App\Models\Invoice;
use App\Models\Order;
use App\Models\Product;
use App\Models\User;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Facades\DB;

class DashboardService
{
    public function manager(): array
    {
        $stock = DB::table('inventories')
            ->join('products', 'products.id', '=', 'inventories.product_id')
            ->whereNull('products.deleted_at')
            ->selectRaw('COALESCE(SUM(available_quantity),0) AS available, COALESCE(SUM(reserved_quantity),0) AS reserved, COALESCE(SUM(sold_quantity),0) AS sold')
            ->first();

        $paid = Invoice::query()->where('status', InvoiceStatus::Paid->value);
        $today = [now()->startOfDay(), now()->endOfDay()];

        $lowStock = $this->lowStockQuery();

        return [
            'products_count' => Product::query()->count(),
            'total_available' => (int) $stock->available,
            'total_reserved' => (int) $stock->reserved,
            'total_sold' => (int) $stock->sold,
            'sales_total' => round((float) (clone $paid)->sum('total'), 2),
            'sales_today' => round((float) (clone $paid)->whereBetween('created_at', $today)->sum('total'), 2),
            'invoices_today' => (clone $paid)->whereBetween('created_at', $today)->count(),
            'orders_total' => Order::query()->count(),
            'orders_by_status' => $this->countByStatus(Order::query()),
            'low_stock_count' => (clone $lowStock)->count(),
            'low_stock_products' => (clone $lowStock)->with(['category', 'inventory'])->limit(10)->get(),
            'recent_orders' => Order::query()->with(['technician', 'delivery'])->withCount('items')->latest('id')->limit(10)->get(),
        ];
    }

    public function technician(User $user): array
    {
        $base = Order::query()->where('technician_id', $user->id);

        return [
            'orders_total' => (clone $base)->count(),
            'orders_by_status' => $this->countByStatus(clone $base),
            'recent_orders' => (clone $base)->with(['technician', 'delivery'])->withCount('items')->latest('id')->limit(10)->get(),
        ];
    }

    public function delivery(User $user): array
    {
        $base = Order::query()->where('delivery_id', $user->id);

        return [
            'orders_total' => (clone $base)->count(),
            'orders_by_status' => $this->countByStatus(clone $base),
            'delivered_today' => (clone $base)->where('status', OrderStatus::Delivered->value)
                ->whereBetween('delivered_at', [now()->startOfDay(), now()->endOfDay()])->count(),
            'recent_orders' => (clone $base)->with(['technician', 'delivery'])->withCount('items')->latest('id')->limit(10)->get(),
        ];
    }

    /** Active products whose available quantity is at or below the minimum stock level. */
    public function lowStockQuery(): Builder
    {
        return Product::query()
            ->active()
            ->whereHas('inventory', fn (Builder $q) => $q->whereColumn('inventories.available_quantity', '<=', 'products.minimum_stock'))
            ->orderBy('name');
    }

    /** @return array<string,int> */
    private function countByStatus(Builder $query): array
    {
        $counts = $query->toBase()->select('status', DB::raw('COUNT(*) AS c'))->groupBy('status')->pluck('c', 'status')->all();

        $result = [];
        foreach (OrderStatus::cases() as $status) {
            $result[$status->value] = (int) ($counts[$status->value] ?? 0);
        }

        return $result;
    }
}

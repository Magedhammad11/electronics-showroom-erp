<?php

namespace App\Services;

use App\Enums\InvoiceSource;
use App\Enums\InvoiceStatus;
use App\Enums\OrderStatus;
use App\Enums\PaymentMethod;
use App\Enums\RoleName;
use App\Models\Invoice;
use App\Models\Order;
use App\Models\User;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;

/**
 * Read-only aggregations. Ranges are inclusive calendar days in the app timezone.
 * Sales figures come from PAID invoices (POS + invoices issued for delivered orders).
 */
class ReportService
{
    public function __construct(private readonly DashboardService $dashboard) {}

    /** @return array{0: CarbonImmutable, 1: CarbonImmutable} */
    public function range(?string $from, ?string $to): array
    {
        $end = $to ? CarbonImmutable::parse($to)->endOfDay() : CarbonImmutable::now()->endOfDay();
        $start = $from ? CarbonImmutable::parse($from)->startOfDay() : $end->subDays(29)->startOfDay();

        return [$start, $end];
    }

    public function summary(array $range): array
    {
        $paid = Invoice::query()->where('status', InvoiceStatus::Paid->value)->whereBetween('created_at', $range);
        $byMethod = (clone $paid)->toBase()->select('payment_method', DB::raw('SUM(total) AS t'))->groupBy('payment_method')->pluck('t', 'payment_method');

        $delivered = Order::query()->where('status', OrderStatus::Delivered->value)->whereBetween('delivered_at', $range);

        return [
            'sales_total' => round((float) (clone $paid)->sum('total'), 2),
            'cash_total' => round((float) ($byMethod[PaymentMethod::Cash->value] ?? 0), 2),
            'instapay_total' => round((float) ($byMethod[PaymentMethod::InstaPay->value] ?? 0), 2),
            'invoices_count' => (clone $paid)->count(),
            'discount_total' => round((float) (clone $paid)->sum('discount'), 2),
            'orders_total' => Order::query()->whereBetween('created_at', $range)->count(),
            'orders_delivered' => (clone $delivered)->count(),
            'orders_cancelled' => Order::query()->where('status', OrderStatus::Cancelled->value)->whereBetween('cancelled_at', $range)->count(),
            'orders_rejected' => Order::query()->where('status', OrderStatus::Rejected->value)->whereBetween('updated_at', $range)->count(),
            'delivered_orders_value' => round((float) (clone $delivered)->sum('total_amount'), 2),
        ];
    }

    public function sales(array $range, string $groupBy = 'day'): array
    {
        $period = $this->periodExpression($groupBy === 'month' ? 'month' : 'day');

        return Invoice::query()->toBase()
            ->where('status', InvoiceStatus::Paid->value)
            ->whereBetween('created_at', $range)
            ->selectRaw("{$period} AS period, COUNT(*) AS invoices_count, SUM(total) AS total,
                SUM(CASE WHEN payment_method = ? THEN total ELSE 0 END) AS cash_total,
                SUM(CASE WHEN payment_method = ? THEN total ELSE 0 END) AS instapay_total",
                [PaymentMethod::Cash->value, PaymentMethod::InstaPay->value])
            ->groupBy('period')
            ->orderBy('period')
            ->get()
            ->map(fn ($r) => [
                'period' => (string) $r->period,
                'invoices_count' => (int) $r->invoices_count,
                'total' => round((float) $r->total, 2),
                'cash_total' => round((float) $r->cash_total, 2),
                'instapay_total' => round((float) $r->instapay_total, 2),
            ])->all();
    }

    /** POS sales + delivered technician orders (order invoices are excluded to avoid double counting). */
    public function bestSelling(array $range, int $limit = 10): array
    {
        $pos = DB::table('invoice_items')
            ->join('invoices', 'invoices.id', '=', 'invoice_items.invoice_id')
            ->where('invoices.status', InvoiceStatus::Paid->value)
            ->where('invoices.source', InvoiceSource::Pos->value)
            ->whereBetween('invoices.created_at', $range)
            ->groupBy('invoice_items.product_id')
            ->selectRaw('invoice_items.product_id, SUM(invoice_items.quantity) AS qty, SUM(invoice_items.total_price) AS revenue')
            ->get();

        $orders = DB::table('order_items')
            ->join('orders', 'orders.id', '=', 'order_items.order_id')
            ->where('orders.status', OrderStatus::Delivered->value)
            ->whereBetween('orders.delivered_at', $range)
            ->groupBy('order_items.product_id')
            ->selectRaw('order_items.product_id, SUM(order_items.quantity) AS qty, SUM(order_items.total_price) AS revenue')
            ->get();

        $totals = [];
        foreach ($pos->concat($orders) as $row) {
            $id = (int) $row->product_id;
            $totals[$id]['quantity'] = ($totals[$id]['quantity'] ?? 0) + (int) $row->qty;
            $totals[$id]['revenue'] = ($totals[$id]['revenue'] ?? 0) + (float) $row->revenue;
        }

        $products = DB::table('products')->whereIn('id', array_keys($totals))->get(['id', 'name', 'code'])->keyBy('id');

        return collect($totals)
            ->map(fn ($t, $id) => [
                'product_id' => $id,
                'product_name' => $products[$id]->name ?? '',
                'product_code' => $products[$id]->code ?? '',
                'quantity' => $t['quantity'],
                'revenue' => round($t['revenue'], 2),
            ])
            ->sortByDesc('quantity')
            ->take(max(1, min(100, $limit)))
            ->values()
            ->all();
    }

    public function lowStock()
    {
        return $this->dashboard->lowStockQuery()->with(['category', 'inventory'])->get();
    }

    public function inventoryMovement(array $range, ?int $productId = null): array
    {
        return DB::table('inventory_transactions')
            ->whereBetween('created_at', $range)
            ->when($productId, fn ($q) => $q->where('product_id', $productId))
            ->groupBy('type')
            ->selectRaw('type, COUNT(*) AS transactions_count, SUM(quantity) AS total_quantity')
            ->orderBy('type')
            ->get()
            ->map(fn ($r) => [
                'type' => $r->type,
                'transactions_count' => (int) $r->transactions_count,
                'total_quantity' => (int) $r->total_quantity,
            ])->all();
    }

    public function technicians(array $range): array
    {
        $stats = Order::query()->toBase()
            ->whereBetween('created_at', $range)
            ->groupBy('technician_id')
            ->selectRaw('technician_id, COUNT(*) AS total,
                SUM(CASE WHEN status = ? THEN 1 ELSE 0 END) AS delivered,
                SUM(CASE WHEN status = ? THEN 1 ELSE 0 END) AS rejected,
                SUM(CASE WHEN status = ? THEN 1 ELSE 0 END) AS cancelled,
                SUM(CASE WHEN status = ? THEN total_amount ELSE 0 END) AS delivered_value',
                [OrderStatus::Delivered->value, OrderStatus::Rejected->value, OrderStatus::Cancelled->value, OrderStatus::Delivered->value])
            ->get()->keyBy('technician_id');

        return User::withTrashed()->withRole(RoleName::Technician)->orderBy('name')->get()
            ->map(fn (User $u) => [
                'user_id' => $u->id,
                'name' => $u->name,
                'orders_total' => (int) ($stats[$u->id]->total ?? 0),
                'delivered' => (int) ($stats[$u->id]->delivered ?? 0),
                'rejected' => (int) ($stats[$u->id]->rejected ?? 0),
                'cancelled' => (int) ($stats[$u->id]->cancelled ?? 0),
                'delivered_value' => round((float) ($stats[$u->id]->delivered_value ?? 0), 2),
            ])->values()->all();
    }

    public function delivery(array $range): array
    {
        $orders = Order::query()
            ->whereNotNull('delivery_id')
            ->whereBetween('assigned_at', $range)
            ->get(['id', 'delivery_id', 'status', 'assigned_at', 'delivered_at'])
            ->groupBy('delivery_id');

        $inProgress = OrderStatus::inDelivery();

        return User::withTrashed()->withRole(RoleName::Delivery)->orderBy('name')->get()
            ->map(function (User $u) use ($orders, $inProgress) {
                $mine = $orders->get($u->id, collect());
                $delivered = $mine->filter(fn (Order $o) => $o->status === OrderStatus::Delivered && $o->delivered_at && $o->assigned_at);
                $avg = $delivered->isEmpty() ? null
                    : (int) round($delivered->avg(fn (Order $o) => $o->assigned_at->diffInMinutes($o->delivered_at)));

                return [
                    'user_id' => $u->id,
                    'name' => $u->name,
                    'assigned_total' => $mine->count(),
                    'delivered' => $mine->where('status', OrderStatus::Delivered)->count(),
                    'in_progress' => $mine->filter(fn (Order $o) => in_array($o->status, $inProgress, true))->count(),
                    'avg_delivery_minutes' => $avg,
                ];
            })->values()->all();
    }

    /**
     * Rows for CSV export.
     *
     * @return array{0: list<string>, 1: list<array>}
     */
    public function exportRows(string $type, array $range, array $options = []): array
    {
        return match ($type) {
            'sales' => [['period', 'invoices_count', 'total', 'cash_total', 'instapay_total'], $this->sales($range, $options['group_by'] ?? 'day')],
            'best-selling' => [['product_id', 'product_name', 'product_code', 'quantity', 'revenue'], $this->bestSelling($range, (int) ($options['limit'] ?? 50))],
            'low-stock' => [['product_id', 'name', 'code', 'available_quantity', 'minimum_stock'], $this->lowStock()->map(fn ($p) => [
                $p->id, $p->name, $p->code, $p->inventory?->available_quantity ?? 0, $p->minimum_stock,
            ])->all()],
            'inventory-movement' => [['type', 'transactions_count', 'total_quantity'], $this->inventoryMovement($range, $options['product_id'] ?? null)],
            'technicians' => [['user_id', 'name', 'orders_total', 'delivered', 'rejected', 'cancelled', 'delivered_value'], $this->technicians($range)],
            'delivery' => [['user_id', 'name', 'assigned_total', 'delivered', 'in_progress', 'avg_delivery_minutes'], $this->delivery($range)],
        };
    }

    private function periodExpression(string $groupBy): string
    {
        $driver = DB::connection()->getDriverName();

        if ($driver === 'sqlite') {
            return $groupBy === 'month' ? "strftime('%Y-%m', created_at)" : "strftime('%Y-%m-%d', created_at)";
        }

        return $groupBy === 'month' ? "DATE_FORMAT(created_at, '%Y-%m')" : 'DATE(created_at)';
    }
}

<?php

namespace Tests\Concurrency;

use App\Models\Inventory;
use App\Models\InventoryTransaction;
use App\Models\Invoice;
use App\Models\Order;
use App\Models\Product;
use App\Models\User;
use App\Services\OrderService;
use App\Services\OrderWorkflowService;
use Database\Seeders\RolesAndPermissionsSeeder;
use Illuminate\Foundation\Testing\DatabaseMigrations;
use Illuminate\Support\Facades\DB;
use Symfony\Component\Process\Process;
use Tests\TestCase;

/**
 * Real concurrency: N separate PHP processes run the same sensitive operation at the same
 * instant against MySQL/MariaDB (row locks are a no-op on SQLite, so this suite is skipped there).
 *
 *   DB_CONNECTION=mariadb DB_DATABASE=almas_test php artisan test --testsuite=Concurrency
 */
class ConcurrentStockTest extends TestCase
{
    use DatabaseMigrations;

    protected bool $seedRoles = false;

    private User $manager;

    private User $technician;

    protected function setUp(): void
    {
        parent::setUp();

        if (! in_array(DB::connection()->getDriverName(), ['mysql', 'mariadb'], true)) {
            $this->markTestSkipped('Concurrency tests need MySQL/MariaDB (InnoDB row locks).');
        }

        $this->seed(RolesAndPermissionsSeeder::class);
        $this->manager = User::factory()->manager()->create();
        $this->technician = User::factory()->technician()->create();
    }

    public function test_many_approvals_competing_for_the_same_stock_never_oversell(): void
    {
        $product = Product::factory()->withStock(10)->create();
        $orders = collect(range(1, 8))->map(fn () => $this->order($product, 3)); // demand 24, stock 10

        $results = $this->runConcurrently($orders->map(fn (Order $o) => ['approve', $o->id, $this->manager->id])->all());

        $ok = collect($results)->where('ok', true)->count();
        $this->assertSame(3, $ok, 'Exactly floor(10/3) approvals may succeed: '.json_encode($results));
        $this->assertSame(5, collect($results)->where('code', 'INSUFFICIENT_STOCK')->count(), json_encode($results));

        $inv = Inventory::where('product_id', $product->id)->first();
        $this->assertSame([1, 9, 0], [$inv->available_quantity, $inv->reserved_quantity, $inv->sold_quantity]);
        $this->assertSame(3, InventoryTransaction::where('type', 'reserve')->count());
        $this->assertSame(3, Order::where('status', 'approved')->count());
        $this->assertSame(5, Order::where('status', 'pending_approval')->count());
    }

    public function test_the_same_order_approved_concurrently_is_reserved_only_once(): void
    {
        $product = Product::factory()->withStock(10)->create();
        $order = $this->order($product, 4);

        $results = $this->runConcurrently(array_fill(0, 6, ['approve', $order->id, $this->manager->id]));

        $this->assertSame(1, collect($results)->where('ok', true)->count(), json_encode($results));
        $this->assertSame(1, InventoryTransaction::where('order_id', $order->id)->where('type', 'reserve')->count());
        $inv = Inventory::where('product_id', $product->id)->first();
        $this->assertSame([6, 4], [$inv->available_quantity, $inv->reserved_quantity]);
    }

    public function test_pos_sales_and_order_approval_race_for_the_last_units(): void
    {
        $product = Product::factory()->withStock(2)->create();
        $order = $this->order($product, 2);

        $results = $this->runConcurrently([
            ['approve', $order->id, $this->manager->id],
            ['pos', $this->manager->id, $product->id, 2],
            ['pos', $this->manager->id, $product->id, 2],
        ]);

        $this->assertSame(1, collect($results)->where('ok', true)->count(), json_encode($results));
        $inv = Inventory::where('product_id', $product->id)->first();
        $this->assertSame(0, $inv->available_quantity);
        $this->assertSame(2, $inv->reserved_quantity + $inv->sold_quantity);
        $this->assertSame($inv->sold_quantity / 2, Invoice::count());
    }

    public function test_concurrent_cancellations_release_the_reservation_once(): void
    {
        $product = Product::factory()->withStock(10)->create();
        $order = $this->order($product, 5);
        app(OrderWorkflowService::class)->approve($order, $this->manager);

        $results = $this->runConcurrently(array_fill(0, 5, ['cancel', $order->id, $this->manager->id]));

        $this->assertSame(1, collect($results)->where('ok', true)->count(), json_encode($results));
        $this->assertSame(1, InventoryTransaction::where('order_id', $order->id)->where('type', 'release')->count());
        $inv = Inventory::where('product_id', $product->id)->first();
        $this->assertSame([10, 0], [$inv->available_quantity, $inv->reserved_quantity]);
    }

    private function order(Product $product, int $qty): Order
    {
        return app(OrderService::class)->create($this->technician, $this->orderPayload([[$product, $qty]]));
    }

    /**
     * @param  list<array<int, int|string>>  $jobs
     * @return list<array<string, mixed>>
     */
    private function runConcurrently(array $jobs): array
    {
        $startAt = microtime(true) + 2.5;
        $worker = __DIR__.'/worker.php';

        $processes = array_map(function (array $job) use ($worker, $startAt) {
            $process = new Process([PHP_BINARY, $worker, sprintf('%.6f', $startAt), ...array_map('strval', $job)], base_path());
            $process->setTimeout(60);
            $process->start();

            return $process;
        }, $jobs);

        return array_map(function (Process $process) {
            $process->wait();
            $line = trim(collect(explode("\n", trim($process->getOutput())))->last() ?? '');
            $decoded = json_decode($line, true);

            return is_array($decoded) ? $decoded : ['ok' => false, 'code' => 'NO_OUTPUT', 'raw' => $process->getOutput().$process->getErrorOutput()];
        }, $processes);
    }
}

<?php

namespace Tests\Feature;

use App\Enums\RoleName;
use App\Events\InventoryUpdated;
use App\Events\NotificationCreated;
use App\Events\OrderCreated;
use App\Events\OrderStatusChanged;
use App\Jobs\SendPushNotification;
use App\Models\UserNotification;
use Illuminate\Broadcasting\PrivateChannel;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Queue;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class NotificationsReportsTest extends TestCase
{
    use RefreshDatabase;

    public function test_workflow_events_are_broadcast_on_the_right_private_channels(): void
    {
        Event::fake([OrderCreated::class, OrderStatusChanged::class, InventoryUpdated::class]);
        $manager = $this->userWithRole(RoleName::Manager);
        $technician = $this->userWithRole(RoleName::Technician);
        $product = $this->product(5);

        $order = $this->createOrderAs($technician, [[$product, 1]]);
        Event::assertDispatched(OrderCreated::class, function (OrderCreated $e) use ($technician) {
            $names = array_map(fn (PrivateChannel $c) => $c->name, $e->broadcastOn());

            return $names === ['private-managers', 'private-user.'.$technician->id] && $e->broadcastAs() === 'order.created';
        });

        Sanctum::actingAs($manager);
        $this->postJson("/api/v1/orders/{$order->id}/approve")->assertOk();

        Event::assertDispatched(OrderStatusChanged::class, fn (OrderStatusChanged $e) => $e->broadcastAs() === 'order.updated'
            && $e->broadcastWith()['order']['status'] === 'approved'
            && $e->actorId === $manager->id);
        Event::assertDispatched(InventoryUpdated::class, fn (InventoryUpdated $e) => $e->productId === $product->id && $e->reservedQuantity === 1);
    }

    public function test_notifications_are_stored_pushed_and_broadcast(): void
    {
        Queue::fake();
        Event::fake([NotificationCreated::class]);
        $this->userWithRole(RoleName::Manager);
        $product = $this->product(5);

        $this->createOrderAs($this->userWithRole(RoleName::Technician), [[$product, 1]]);

        Event::assertDispatched(NotificationCreated::class, fn (NotificationCreated $e) => $e->broadcastAs() === 'notification.created');
        Queue::assertPushed(SendPushNotification::class);
    }

    public function test_user_reads_only_own_notifications(): void
    {
        $manager = $this->userWithRole(RoleName::Manager);
        $other = $this->userWithRole(RoleName::Manager);
        $product = $this->product(5);
        $this->createOrderAs($this->userWithRole(RoleName::Technician), [[$product, 1]]);

        Sanctum::actingAs($manager);
        $this->getJson('/api/v1/notifications/unread-count')->assertOk()->assertJsonPath('data.count', 1);
        $id = $this->getJson('/api/v1/notifications?unread=1')->assertJsonCount(1, 'data')->json('data.0.id');

        $otherId = UserNotification::where('user_id', $other->id)->value('id');
        $this->postJson("/api/v1/notifications/{$otherId}/read")->assertNotFound();

        $this->postJson("/api/v1/notifications/{$id}/read")->assertOk();
        $this->getJson('/api/v1/notifications/unread-count')->assertJsonPath('data.count', 0);
    }

    public function test_low_stock_alert_is_sent_once_when_crossing_the_minimum(): void
    {
        $manager = $this->actingAsRole(RoleName::Manager);
        $product = $this->product(5, ['minimum_stock' => 3]);

        $this->checkoutOne($product, 1); // 4 left — above minimum
        $this->checkoutOne($product, 1); // 3 left — crosses
        $this->checkoutOne($product, 1); // 2 left — already low, no new alert

        $this->assertSame(1, UserNotification::where('user_id', $manager->id)->where('type', 'inventory.low_stock')->count());
    }

    public function test_reports_summary_sales_best_selling_and_csv_export(): void
    {
        $manager = $this->actingAsRole(RoleName::Manager);
        $a = $this->product(20, ['selling_price' => 100, 'name' => 'Kettle']);
        $b = $this->product(20, ['selling_price' => 1000, 'name' => '=HYPERLINK("x")']);

        $this->checkoutOne($a, 3, 'cash');
        $this->checkoutOne($b, 1, 'instapay');

        $delivery = $this->userWithRole(RoleName::Delivery);
        $order = $this->createOrderAs($this->userWithRole(RoleName::Technician), [[$a, 5]]);
        $this->advanceOrder($order, 'delivered', $manager, $delivery);
        Sanctum::actingAs($manager);

        $this->getJson('/api/v1/reports/summary')->assertOk()
            ->assertJsonPath('data.sales_total', 1300.0)
            ->assertJsonPath('data.cash_total', 300.0)
            ->assertJsonPath('data.instapay_total', 1000.0)
            ->assertJsonPath('data.invoices_count', 2)
            ->assertJsonPath('data.orders_delivered', 1)
            ->assertJsonPath('data.delivered_orders_value', 500.0);

        $this->getJson('/api/v1/reports/sales?group_by=day')->assertOk()
            ->assertJsonPath('data.0.total', 1300.0)
            ->assertJsonPath('data.0.period', now()->format('Y-m-d'));

        $this->getJson('/api/v1/reports/best-selling')->assertOk()
            ->assertJsonPath('data.0.product_id', $a->id)
            ->assertJsonPath('data.0.quantity', 8);

        $this->getJson('/api/v1/reports/technicians')->assertOk()->assertJsonPath('data.0.delivered', 1);
        $this->getJson('/api/v1/reports/delivery')->assertOk()->assertJsonPath('data.0.delivered', 1);
        $this->getJson('/api/v1/reports/inventory-movement')->assertOk();
        $this->getJson('/api/v1/reports/sales?from=2026-12-01&to=2026-01-01')->assertStatus(422);

        $csv = $this->get('/api/v1/reports/best-selling/export')->assertOk()->streamedContent();
        $this->assertStringStartsWith("\xEF\xBB\xBF", $csv);
        $this->assertStringContainsString('Kettle', $csv);
        $this->assertStringContainsString("'=HYPERLINK", $csv);

        $this->get('/api/v1/reports/unknown/export')->assertNotFound();
    }

    public function test_public_branding_exposes_only_the_store_name(): void
    {
        $this->getJson('/api/v1/settings/public')->assertOk()
            ->assertExactJson(['success' => true, 'message' => 'OK', 'data' => ['store_name' => 'ERP System']]);

        $this->actingAsRole(RoleName::Manager);
        $this->putJson('/api/v1/settings', ['store_name' => 'معرض النور'])->assertOk();
        $this->getJson('/api/v1/settings/public')->assertJsonPath('data.store_name', 'معرض النور');
    }

    public function test_settings_and_audit_logs(): void
    {
        $this->actingAsRole(RoleName::Manager);
        $this->putJson('/api/v1/settings', ['store_name' => 'ALMAS Nasr City', 'delivery_proof_required' => true])->assertOk()
            ->assertJsonPath('data.store_name', 'ALMAS Nasr City')
            ->assertJsonPath('data.delivery_proof_required', true);

        $this->actingAsRole(RoleName::Technician);
        $this->getJson('/api/v1/settings')->assertOk()->assertJsonPath('data.store_name', 'ALMAS Nasr City');
        $this->putJson('/api/v1/settings', ['store_name' => 'x'])->assertStatus(403);

        $this->actingAsRole(RoleName::SuperAdmin);
        $this->getJson('/api/v1/audit-logs?action=settings')->assertOk()->assertJsonPath('data.0.action', 'settings.updated');
    }

    private function checkoutOne($product, int $qty, string $method = 'cash'): void
    {
        $this->postIdempotent('/api/v1/pos/checkout', [
            'items' => [['product_id' => $product->id, 'quantity' => $qty]],
            'payment_method' => $method,
        ])->assertCreated();
    }
}

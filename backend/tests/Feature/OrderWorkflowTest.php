<?php

namespace Tests\Feature;

use App\Enums\RoleName;
use App\Models\InventoryTransaction;
use App\Models\Order;
use App\Models\Product;
use App\Models\User;
use App\Models\UserNotification;
use App\Services\SettingsService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class OrderWorkflowTest extends TestCase
{
    use RefreshDatabase;

    private User $manager;

    private User $technician;

    private User $delivery;

    protected function setUp(): void
    {
        parent::setUp();
        $this->manager = $this->userWithRole(RoleName::Manager);
        $this->technician = $this->userWithRole(RoleName::Technician);
        $this->delivery = $this->userWithRole(RoleName::Delivery);
    }

    private function act(User $user): static
    {
        Sanctum::actingAs($user);

        return $this;
    }

    private function txCount(Order $order, string $type): int
    {
        return InventoryTransaction::query()->where('order_id', $order->id)->where('type', $type)->count();
    }

    // ---------------------------------------------------------------- creation

    public function test_technician_creates_order_with_server_side_prices_and_manager_is_notified(): void
    {
        $fridge = $this->product(5, ['selling_price' => 25000]);
        $ac = $this->product(5, ['selling_price' => 2750.5]);

        $this->act($this->technician);
        $payload = $this->orderPayload([[$fridge, 1], [$ac, 2]]);
        $payload['items'][0]['unit_price'] = 1; // ignored: prices never come from the client

        $response = $this->postIdempotent('/api/v1/orders', $payload)->assertCreated();

        $response->assertJsonPath('data.status', 'pending_approval')
            ->assertJsonPath('data.total_amount', 30501.0)
            ->assertJsonPath('data.items.0.unit_price', 25000.0)
            ->assertJsonPath('data.technician.id', $this->technician->id)
            ->assertJsonPath('data.history.0.to_status', 'pending_approval')
            ->assertJsonPath('data.allowed_actions', []);
        $this->assertMatchesRegularExpression('/^ORD-\d{8}-\d{6}$/', $response->json('data.order_number'));

        // Creating an order never touches stock.
        $this->assertSame(5, $this->inventoryOf($fridge)->available_quantity);
        $this->assertSame(0, $this->inventoryOf($fridge)->reserved_quantity);

        $this->assertDatabaseHas('notifications', ['user_id' => $this->manager->id, 'type' => 'order.created', 'related_id' => $response->json('data.id')]);
    }

    public function test_order_creation_requires_idempotency_key_and_is_deduplicated(): void
    {
        $product = $this->product(5);
        $this->act($this->technician);
        $payload = $this->orderPayload([[$product, 1]]);

        $this->postJson('/api/v1/orders', $payload)->assertStatus(428)->assertJsonPath('code', 'IDEMPOTENCY_KEY_REQUIRED');

        $first = $this->postIdempotent('/api/v1/orders', $payload, 'same-key')->assertCreated();
        $retry = $this->postIdempotent('/api/v1/orders', $payload, 'same-key')->assertCreated();

        $this->assertSame($first->json('data.id'), $retry->json('data.id'));
        $this->assertSame(1, Order::count());
    }

    public function test_order_creation_validation(): void
    {
        $inactive = Product::factory()->inactive()->withStock(5)->create();
        $few = $this->product(1);
        $this->act($this->technician);

        $this->postIdempotent('/api/v1/orders', $this->orderPayload([[$inactive, 1]]))
            ->assertStatus(422)->assertJsonPath('code', 'PRODUCT_UNAVAILABLE');

        $this->postIdempotent('/api/v1/orders', $this->orderPayload([[$few, 2]]))
            ->assertStatus(409)->assertJsonPath('code', 'INSUFFICIENT_STOCK');

        $this->postIdempotent('/api/v1/orders', $this->orderPayload([[$few, 1], [$few, 1]]))
            ->assertStatus(422)->assertJsonValidationErrors(['items.0.product_id'], 'errors');

        $bad = $this->orderPayload([[$few, 1]]);
        unset($bad['customer_phone'], $bad['address']);
        $this->postIdempotent('/api/v1/orders', $bad)->assertStatus(422)->assertJsonValidationErrors(['customer_phone', 'address'], 'errors');

        $this->assertSame(0, Order::count());
    }

    public function test_order_visibility_per_role(): void
    {
        $product = $this->product(10);
        $mine = $this->createOrderAs($this->technician, [[$product, 1]]);
        $otherTech = $this->userWithRole(RoleName::Technician);
        $theirs = $this->createOrderAs($otherTech, [[$product, 1]]);

        $this->act($this->technician);
        $this->getJson('/api/v1/orders')->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $mine->id);
        $this->getJson("/api/v1/orders/{$theirs->id}")->assertStatus(403);

        $this->act($this->delivery);
        $this->getJson('/api/v1/orders')->assertJsonCount(0, 'data');
        $this->getJson("/api/v1/orders/{$mine->id}")->assertStatus(403);

        $this->act($this->manager);
        $this->getJson('/api/v1/orders')->assertJsonCount(2, 'data');
        $this->getJson('/api/v1/orders?status=pending_approval&search='.$mine->order_number)->assertJsonCount(1, 'data');
    }

    // ---------------------------------------------------------------- approval & reservation

    public function test_approval_reserves_stock_inside_one_transaction(): void
    {
        $a = $this->product(5);
        $b = $this->product(3, ['minimum_stock' => 0]);
        $order = $this->createOrderAs($this->technician, [[$a, 2], [$b, 3]]);

        $this->act($this->manager);
        $this->getJson("/api/v1/orders/{$order->id}")->assertJsonPath('data.allowed_actions', ['approve', 'reject', 'cancel']);

        $this->postJson("/api/v1/orders/{$order->id}/approve")->assertOk()
            ->assertJsonPath('data.status', 'approved')
            ->assertJsonPath('data.approved_by.id', $this->manager->id);

        $invA = $this->inventoryOf($a);
        $this->assertSame([3, 2, 0], [$invA->available_quantity, $invA->reserved_quantity, $invA->sold_quantity]);
        $invB = $this->inventoryOf($b);
        $this->assertSame([0, 3, 0], [$invB->available_quantity, $invB->reserved_quantity, $invB->sold_quantity]);

        $this->assertSame(2, $this->txCount($order, 'reserve'));
        $this->assertDatabaseHas('inventory_transactions', [
            'order_id' => $order->id, 'product_id' => $a->id, 'type' => 'reserve',
            'available_before' => 5, 'available_after' => 3, 'reserved_before' => 0, 'reserved_after' => 2, 'user_id' => $this->manager->id,
        ]);
        $this->assertNotNull($order->fresh()->stock_reserved_at);
        $this->assertDatabaseHas('notifications', ['user_id' => $this->technician->id, 'type' => 'order.approved']);
    }

    public function test_approval_fails_without_partial_reservation_when_one_product_is_short(): void
    {
        $a = $this->product(5);
        $b = $this->product(2);
        $order = $this->createOrderAs($this->technician, [[$a, 2], [$b, 2]]);

        // Stock of B drops after the order was created (e.g. sold at the POS).
        $this->act($this->manager);
        $this->postJson("/api/v1/inventory/{$b->id}/adjust", ['available_quantity' => 1, 'reason' => 'تالف'])->assertOk();

        $this->postJson("/api/v1/orders/{$order->id}/approve")
            ->assertStatus(409)
            ->assertJsonPath('code', 'INSUFFICIENT_STOCK')
            ->assertJsonStructure(['errors' => ["product_{$b->id}"]]);

        $this->assertSame('pending_approval', $order->fresh()->status->value);
        $this->assertSame(5, $this->inventoryOf($a)->available_quantity);
        $this->assertSame(0, $this->inventoryOf($a)->reserved_quantity);
        $this->assertSame(0, $this->txCount($order, 'reserve'));
    }

    public function test_double_approval_never_reserves_twice(): void
    {
        $product = $this->product(10);
        $order = $this->createOrderAs($this->technician, [[$product, 4]]);

        $this->act($this->manager);
        $this->postJson("/api/v1/orders/{$order->id}/approve")->assertOk();
        $this->postJson("/api/v1/orders/{$order->id}/approve")->assertStatus(409)->assertJsonPath('code', 'INVALID_TRANSITION');

        $inv = $this->inventoryOf($product);
        $this->assertSame([6, 4], [$inv->available_quantity, $inv->reserved_quantity]);
        $this->assertSame(1, $this->txCount($order, 'reserve'));
    }

    public function test_reject_requires_reason_notifies_technician_and_is_final(): void
    {
        $product = $this->product(10);
        $order = $this->createOrderAs($this->technician, [[$product, 1]]);

        $this->act($this->manager);
        $this->postJson("/api/v1/orders/{$order->id}/reject", [])->assertStatus(422);
        $this->postJson("/api/v1/orders/{$order->id}/reject", ['reason' => 'العميل خارج نطاق التغطية'])->assertOk()
            ->assertJsonPath('data.status', 'rejected')
            ->assertJsonPath('data.rejection_reason', 'العميل خارج نطاق التغطية');

        $this->postJson("/api/v1/orders/{$order->id}/approve")->assertStatus(409);
        $this->assertSame(0, $this->inventoryOf($product)->reserved_quantity);

        $notification = UserNotification::where('user_id', $this->technician->id)->where('type', 'order.rejected')->first();
        $this->assertNotNull($notification);
        $this->assertStringContainsString('العميل خارج نطاق التغطية', $notification->body);
    }

    // ---------------------------------------------------------------- delivery

    public function test_full_workflow_until_delivery_moves_reserved_to_sold(): void
    {
        $product = $this->product(10);
        $order = $this->createOrderAs($this->technician, [[$product, 3]]);

        $order = $this->advanceOrder($order, 'arrived', $this->manager, $this->delivery);
        $this->assertSame('arrived', $order->status->value);

        $this->act($this->delivery);
        $this->getJson("/api/v1/orders/{$order->id}")->assertOk()->assertJsonPath('data.allowed_actions', ['confirm_delivery']);
        $this->postJson("/api/v1/orders/{$order->id}/confirm-delivery", ['recipient_name' => 'محمد'])->assertOk()
            ->assertJsonPath('data.status', 'delivered')
            ->assertJsonPath('data.recipient_name', 'محمد');

        $inv = $this->inventoryOf($product);
        $this->assertSame([7, 0, 3], [$inv->available_quantity, $inv->reserved_quantity, $inv->sold_quantity]);
        $this->assertSame(1, $this->txCount($order, 'deliver'));
        $this->assertNotNull($order->fresh()->delivered_at);

        $statuses = $order->history()->pluck('to_status')->map->value->all();
        $this->assertSame(['pending_approval', 'approved', 'preparing', 'ready_for_pickup', 'assigned', 'received', 'out_for_delivery', 'arrived', 'delivered'], $statuses);

        foreach ([$this->technician, $this->manager] as $user) {
            $this->assertDatabaseHas('notifications', ['user_id' => $user->id, 'type' => 'order.delivered']);
        }
        $this->assertDatabaseHas('notifications', ['user_id' => $this->delivery->id, 'type' => 'order.assigned']);

        // Delivered is final: no second deduction, no cancellation.
        $this->postJson("/api/v1/orders/{$order->id}/confirm-delivery")->assertStatus(409);
        $this->act($this->manager);
        $this->postJson("/api/v1/orders/{$order->id}/cancel", ['reason' => 'late cancel'])->assertStatus(409);
        $this->assertSame(3, $this->inventoryOf($product)->sold_quantity);
    }

    public function test_workflow_steps_cannot_be_skipped(): void
    {
        $product = $this->product(10);
        $order = $this->createOrderAs($this->technician, [[$product, 1]]);

        $this->act($this->manager);
        $this->postJson("/api/v1/orders/{$order->id}/prepare")->assertStatus(409)->assertJsonPath('code', 'INVALID_TRANSITION');
        $this->postJson("/api/v1/orders/{$order->id}/assign-delivery", ['delivery_id' => $this->delivery->id])->assertStatus(409);

        $this->advanceOrder($order, 'assigned', $this->manager, $this->delivery);

        $this->act($this->delivery);
        $this->postJson("/api/v1/orders/{$order->id}/delivery-status", ['status' => 'arrived'])->assertStatus(409);
        $this->postJson("/api/v1/orders/{$order->id}/confirm-delivery")->assertStatus(409);
        $this->postJson("/api/v1/orders/{$order->id}/delivery-status", ['status' => 'delivered'])->assertStatus(422);
    }

    public function test_only_the_assigned_representative_updates_delivery(): void
    {
        $product = $this->product(10);
        $order = $this->createOrderAs($this->technician, [[$product, 1]]);
        $this->advanceOrder($order, 'assigned', $this->manager, $this->delivery);

        $otherRep = $this->userWithRole(RoleName::Delivery);
        $this->act($otherRep);
        $this->getJson("/api/v1/orders/{$order->id}")->assertStatus(403);
        $this->postJson("/api/v1/orders/{$order->id}/delivery-status", ['status' => 'received'])->assertStatus(403);

        $this->act($this->delivery);
        $this->postJson("/api/v1/orders/{$order->id}/delivery-status", ['status' => 'received'])->assertOk()
            ->assertJsonPath('data.status', 'received');
    }

    public function test_assignment_requires_an_active_delivery_representative_and_can_be_reassigned(): void
    {
        $product = $this->product(10);
        $order = $this->createOrderAs($this->technician, [[$product, 1]]);
        $this->advanceOrder($order, 'ready_for_pickup', $this->manager);

        $this->act($this->manager);
        $this->postJson("/api/v1/orders/{$order->id}/assign-delivery", ['delivery_id' => $this->technician->id])
            ->assertStatus(422)->assertJsonPath('code', 'INVALID_DELIVERY_USER');

        $this->postJson("/api/v1/orders/{$order->id}/assign-delivery", ['delivery_id' => $this->delivery->id])->assertOk();

        $second = $this->userWithRole(RoleName::Delivery);
        $this->postJson("/api/v1/orders/{$order->id}/assign-delivery", ['delivery_id' => $second->id])->assertOk()
            ->assertJsonPath('data.delivery.id', $second->id);

        $this->act($this->delivery);
        $this->getJson("/api/v1/orders/{$order->id}")->assertStatus(403);
    }

    public function test_delivery_proof_setting_and_private_signed_files(): void
    {
        Storage::fake('local');
        app(SettingsService::class)->update(['delivery_proof_required' => true], $this->manager);

        $product = $this->product(10);
        $order = $this->createOrderAs($this->technician, [[$product, 1]]);
        $this->advanceOrder($order, 'arrived', $this->manager, $this->delivery);

        $this->act($this->delivery);
        $this->postJson("/api/v1/orders/{$order->id}/confirm-delivery", [])
            ->assertStatus(422)->assertJsonPath('code', 'DELIVERY_PROOF_REQUIRED');
        $this->assertSame(1, $this->inventoryOf($product)->reserved_quantity);

        $response = $this->post("/api/v1/orders/{$order->id}/confirm-delivery", [
            'signature_image' => UploadedFile::fake()->image('signature.png', 400, 200),
        ], ['Accept' => 'application/json'])->assertOk();

        $url = $response->json('data.signature_url');
        $this->assertNotNull($url);
        $this->get($url)->assertOk();
        $this->get(preg_replace('/signature=[^&]+/', 'signature=tampered', $url))->assertStatus(403);
        $this->getJson("/api/v1/orders/{$order->id}/files/signature")->assertStatus(403);
    }

    // ---------------------------------------------------------------- cancellation

    public function test_cancellation_releases_the_reservation_exactly_once(): void
    {
        $product = $this->product(10);
        $order = $this->createOrderAs($this->technician, [[$product, 4]]);
        $this->advanceOrder($order, 'out_for_delivery', $this->manager, $this->delivery);
        $this->assertSame(4, $this->inventoryOf($product)->reserved_quantity);

        $this->act($this->manager);
        $this->postJson("/api/v1/orders/{$order->id}/cancel", [])->assertStatus(422);
        $this->postJson("/api/v1/orders/{$order->id}/cancel", ['reason' => 'العميل ألغى'])->assertOk()
            ->assertJsonPath('data.status', 'cancelled')
            ->assertJsonPath('data.cancelled_by.id', $this->manager->id);
        $this->postJson("/api/v1/orders/{$order->id}/cancel", ['reason' => 'again'])->assertStatus(409);

        $inv = $this->inventoryOf($product);
        $this->assertSame([10, 0, 0], [$inv->available_quantity, $inv->reserved_quantity, $inv->sold_quantity]);
        $this->assertSame(1, $this->txCount($order, 'release'));
        $this->assertSame(0, $this->txCount($order, 'deliver'));

        foreach ([$this->technician, $this->delivery] as $user) {
            $this->assertDatabaseHas('notifications', ['user_id' => $user->id, 'type' => 'order.cancelled']);
        }
    }

    public function test_cancelling_a_pending_order_touches_no_stock(): void
    {
        $product = $this->product(10);
        $order = $this->createOrderAs($this->technician, [[$product, 4]]);

        $this->act($this->manager);
        $this->postJson("/api/v1/orders/{$order->id}/cancel", ['reason' => 'مكرر'])->assertOk();

        $this->assertSame(10, $this->inventoryOf($product)->available_quantity);
        $this->assertSame(0, InventoryTransaction::where('order_id', $order->id)->count());
    }

    public function test_old_orders_keep_their_prices_when_product_price_changes(): void
    {
        $product = $this->product(10, ['selling_price' => 1000]);
        $order = $this->createOrderAs($this->technician, [[$product, 2]]);

        $this->act($this->manager);
        $this->putJson("/api/v1/products/{$product->id}", ['selling_price' => 1500])->assertOk();

        $this->getJson("/api/v1/orders/{$order->id}")
            ->assertJsonPath('data.total_amount', 2000.0)
            ->assertJsonPath('data.items.0.unit_price', 1000.0);
    }

    public function test_dashboards_count_orders_by_status(): void
    {
        $product = $this->product(10);
        $order = $this->createOrderAs($this->technician, [[$product, 1]]);
        $this->createOrderAs($this->technician, [[$product, 1]]);
        $this->advanceOrder($order, 'assigned', $this->manager, $this->delivery);

        $this->act($this->manager);
        $this->getJson('/api/v1/dashboard/manager')->assertOk()
            ->assertJsonPath('data.orders_total', 2)
            ->assertJsonPath('data.orders_by_status.pending_approval', 1)
            ->assertJsonPath('data.orders_by_status.assigned', 1)
            ->assertJsonPath('data.total_reserved', 1);

        $this->act($this->technician);
        $this->getJson('/api/v1/dashboard/technician')->assertOk()->assertJsonPath('data.orders_total', 2);

        $this->act($this->delivery);
        $this->getJson('/api/v1/dashboard/delivery')->assertOk()
            ->assertJsonPath('data.orders_total', 1)
            ->assertJsonPath('data.orders_by_status.assigned', 1);
    }
}

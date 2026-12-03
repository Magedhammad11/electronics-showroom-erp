<?php

namespace Tests\Feature;

use App\Enums\RoleName;
use App\Models\InventoryTransaction;
use App\Models\Invoice;
use App\Models\Permission;
use App\Models\Role;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class PosInvoiceTest extends TestCase
{
    use RefreshDatabase;

    private function checkout(array $lines, array $extra = [], ?string $key = null)
    {
        return $this->postIdempotent('/api/v1/pos/checkout', array_merge([
            'items' => array_map(fn ($l) => ['product_id' => $l[0]->id, 'quantity' => $l[1]], $lines),
            'payment_method' => 'cash',
        ], $extra), $key);
    }

    public function test_checkout_deducts_stock_and_creates_invoice_atomically(): void
    {
        $manager = $this->actingAsRole(RoleName::Manager);
        $tv = $this->product(5, ['selling_price' => 20000]);
        $kettle = $this->product(10, ['selling_price' => 750.25]);

        $response = $this->checkout([[$tv, 1], [$kettle, 2]], [
            'payment_method' => 'instapay', 'discount' => 500.5, 'customer_name' => 'عميل', 'customer_phone' => '01234567890',
        ])->assertCreated();

        $response->assertJsonPath('data.subtotal', 21500.5)
            ->assertJsonPath('data.discount', 500.5)
            ->assertJsonPath('data.total', 21000.0)
            ->assertJsonPath('data.payment_method', 'instapay')
            ->assertJsonPath('data.source', 'pos')
            ->assertJsonPath('data.status', 'paid')
            ->assertJsonPath('data.created_by.id', $manager->id)
            ->assertJsonPath('data.store.name', 'ERP System')
            ->assertJsonCount(2, 'data.items');
        $this->assertMatchesRegularExpression('/^INV-\d{4}-\d{6}$/', $response->json('data.invoice_number'));

        $inv = $this->inventoryOf($tv);
        $this->assertSame([4, 0, 1], [$inv->available_quantity, $inv->reserved_quantity, $inv->sold_quantity]);
        $this->assertDatabaseHas('inventory_transactions', [
            'invoice_id' => $response->json('data.id'), 'product_id' => $kettle->id, 'type' => 'sale', 'quantity' => 2,
            'available_before' => 10, 'available_after' => 8, 'sold_before' => 0, 'sold_after' => 2,
        ]);
    }

    public function test_checkout_with_insufficient_stock_changes_nothing(): void
    {
        $this->actingAsRole(RoleName::Manager);
        $ok = $this->product(5);
        $short = $this->product(1);

        $this->checkout([[$ok, 2], [$short, 2]])->assertStatus(409)->assertJsonPath('code', 'INSUFFICIENT_STOCK');

        $this->assertSame(5, $this->inventoryOf($ok)->available_quantity);
        $this->assertSame(0, Invoice::count());
        $this->assertDatabaseCount('inventory_transactions', 0);
    }

    public function test_checkout_is_idempotent_and_requires_the_key(): void
    {
        $this->actingAsRole(RoleName::Manager);
        $product = $this->product(5);

        $this->postJson('/api/v1/pos/checkout', ['items' => [['product_id' => $product->id, 'quantity' => 1]], 'payment_method' => 'cash'])
            ->assertStatus(428);

        $a = $this->checkout([[$product, 1]], [], 'pos-key-1')->assertCreated();
        $b = $this->checkout([[$product, 1]], [], 'pos-key-1')->assertCreated()->assertHeader('Idempotent-Replayed', 'true');

        $this->assertSame($a->json('data.invoice_number'), $b->json('data.invoice_number'));
        $this->assertSame(1, Invoice::count());
        $this->assertSame(4, $this->inventoryOf($product)->available_quantity);
    }

    public function test_discount_rules(): void
    {
        $this->actingAsRole(RoleName::Manager);
        $product = $this->product(5, ['selling_price' => 100]);

        $this->checkout([[$product, 1]], ['discount' => 150])->assertStatus(422)->assertJsonValidationErrors(['discount'], 'errors');

        // A role that may sell but not discount.
        $cashier = Role::create(['name' => 'cashier', 'label' => 'Cashier']);
        $cashier->permissions()->sync(Permission::whereIn('name', ['pos.sell'])->pluck('id'));
        $user = User::factory()->create(['role_id' => $cashier->id]);
        Sanctum::actingAs($user->load('role'));

        $this->checkout([[$product, 1]], ['discount' => 10])->assertStatus(403);
        $this->checkout([[$product, 1]])->assertCreated();
    }

    public function test_only_cash_and_instapay_are_accepted(): void
    {
        $this->actingAsRole(RoleName::Manager);
        $product = $this->product(5);

        $this->checkout([[$product, 1]], ['payment_method' => 'card'])->assertStatus(422)->assertJsonValidationErrors(['payment_method'], 'errors');
    }

    public function test_cancelling_a_pos_invoice_restores_stock_exactly_once(): void
    {
        $this->actingAsRole(RoleName::Manager);
        $product = $this->product(5);
        $id = $this->checkout([[$product, 3]])->json('data.id');

        $this->postJson("/api/v1/invoices/{$id}/cancel", ['reason' => 'مرتجع'])->assertOk()
            ->assertJsonPath('data.status', 'cancelled')
            ->assertJsonPath('data.cancel_reason', 'مرتجع');
        $this->postJson("/api/v1/invoices/{$id}/cancel", ['reason' => 'again'])->assertStatus(409)->assertJsonPath('code', 'INVOICE_ALREADY_CANCELLED');

        $inv = $this->inventoryOf($product);
        $this->assertSame([5, 0, 0], [$inv->available_quantity, $inv->reserved_quantity, $inv->sold_quantity]);
        $this->assertDatabaseCount('inventory_transactions', 2);

        $actions = collect($this->getJson("/api/v1/invoices/{$id}/history")->assertOk()->json('data'))->pluck('action')->all();
        $this->assertSame(['invoice.created', 'invoice.cancelled'], $actions);
    }

    public function test_invoice_for_delivered_order_is_unique_and_does_not_move_stock(): void
    {
        $manager = $this->userWithRole(RoleName::Manager);
        $delivery = $this->userWithRole(RoleName::Delivery);
        $product = $this->product(10, ['selling_price' => 500]);
        $order = $this->createOrderAs($this->userWithRole(RoleName::Technician), [[$product, 2]]);

        $this->advanceOrder($order, 'approved', $manager);
        Sanctum::actingAs($manager);
        $this->postJson("/api/v1/orders/{$order->id}/invoice", ['payment_method' => 'cash'])->assertStatus(409)->assertJsonPath('code', 'ORDER_NOT_DELIVERED');

        $order = $this->advanceOrder($order, 'delivered', $manager, $delivery);
        $txBefore = InventoryTransaction::count();

        Sanctum::actingAs($manager);
        $this->getJson("/api/v1/orders/{$order->id}")->assertJsonPath('data.allowed_actions', ['create_invoice']);
        $response = $this->postJson("/api/v1/orders/{$order->id}/invoice", ['payment_method' => 'instapay'])->assertCreated()
            ->assertJsonPath('data.source', 'order')
            ->assertJsonPath('data.order_number', $order->order_number)
            ->assertJsonPath('data.total', 1000.0);
        $this->postJson("/api/v1/orders/{$order->id}/invoice", ['payment_method' => 'cash'])->assertStatus(409);

        // Cancelling an order invoice does not return delivered goods to stock.
        $this->postJson('/api/v1/invoices/'.$response->json('data.id').'/cancel', ['reason' => 'خطأ في الفاتورة'])->assertOk();
        $this->assertSame($txBefore, InventoryTransaction::count());
        $this->assertSame(2, $this->inventoryOf($product)->sold_quantity);
    }

    public function test_invoice_search_reprint_counter_and_filters(): void
    {
        $this->actingAsRole(RoleName::Manager);
        $product = $this->product(10);
        $first = $this->checkout([[$product, 1]], ['customer_name' => 'Karim', 'payment_method' => 'cash'])->json('data');
        $this->checkout([[$product, 1]], ['payment_method' => 'instapay']);

        $this->getJson('/api/v1/invoices?search=Karim')->assertOk()->assertJsonCount(1, 'data');
        $this->getJson('/api/v1/invoices?search='.$first['invoice_number'])->assertJsonCount(1, 'data');
        $this->getJson('/api/v1/invoices?payment_method=instapay')->assertJsonCount(1, 'data');

        $this->postJson("/api/v1/invoices/{$first['id']}/printed")->assertOk()->assertJsonPath('data.print_count', 1);
        $this->postJson("/api/v1/invoices/{$first['id']}/printed")->assertOk()->assertJsonPath('data.print_count', 2);
    }
}

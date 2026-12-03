<?php

namespace Tests\Feature;

use App\Enums\RoleName;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class InventoryTest extends TestCase
{
    use RefreshDatabase;

    public function test_stock_in_increases_available_and_is_logged(): void
    {
        $manager = $this->actingAsRole(RoleName::Manager);
        $product = $this->product(3);

        $this->postJson("/api/v1/inventory/{$product->id}/stock-in", ['quantity' => 5, 'notes' => 'شحنة جديدة'])
            ->assertOk()->assertJsonPath('data.product.available_quantity', 8);

        $this->assertDatabaseHas('inventory_transactions', [
            'product_id' => $product->id, 'type' => 'stock_in', 'quantity' => 5,
            'available_before' => 3, 'available_after' => 8, 'user_id' => $manager->id, 'notes' => 'شحنة جديدة',
        ]);
    }

    public function test_adjustment_requires_reason_and_records_signed_delta(): void
    {
        $this->actingAsRole(RoleName::Manager);
        $product = $this->product(10);

        $this->postJson("/api/v1/inventory/{$product->id}/adjust", ['available_quantity' => 7])
            ->assertStatus(422)->assertJsonValidationErrors(['reason'], 'errors');

        $this->postJson("/api/v1/inventory/{$product->id}/adjust", ['available_quantity' => 7, 'reason' => 'جرد: 3 تالف'])
            ->assertOk()->assertJsonPath('data.product.available_quantity', 7);

        $this->assertDatabaseHas('inventory_transactions', ['product_id' => $product->id, 'type' => 'adjustment', 'quantity' => -3]);
        $this->assertDatabaseHas('audit_logs', ['action' => 'inventory.adjusted', 'entity_id' => $product->id]);

        $this->postJson("/api/v1/inventory/{$product->id}/adjust", ['available_quantity' => 7, 'reason' => 'same'])
            ->assertStatus(422)->assertJsonPath('code', 'NO_CHANGE');
    }

    public function test_stock_in_with_same_idempotency_key_is_applied_once(): void
    {
        $this->actingAsRole(RoleName::Manager);
        $product = $this->product(0);

        $first = $this->postIdempotent("/api/v1/inventory/{$product->id}/stock-in", ['quantity' => 4], 'stock-key-1')->assertOk();
        $second = $this->postIdempotent("/api/v1/inventory/{$product->id}/stock-in", ['quantity' => 4], 'stock-key-1')->assertOk();

        $second->assertHeader('Idempotent-Replayed', 'true');
        $this->assertSame($first->json(), $second->json());
        $this->assertSame(4, $this->inventoryOf($product)->available_quantity);
        $this->assertDatabaseCount('inventory_transactions', 1);

        $this->postIdempotent("/api/v1/inventory/{$product->id}/stock-in", ['quantity' => 9], 'stock-key-1')
            ->assertStatus(422)->assertJsonPath('code', 'IDEMPOTENCY_KEY_REUSED');
    }

    public function test_transactions_log_filters(): void
    {
        $this->actingAsRole(RoleName::Manager);
        $a = $this->product(0);
        $b = $this->product(0);
        $this->postJson("/api/v1/inventory/{$a->id}/stock-in", ['quantity' => 2])->assertOk();
        $this->postJson("/api/v1/inventory/{$b->id}/stock-in", ['quantity' => 3])->assertOk();
        $this->postJson("/api/v1/inventory/{$b->id}/adjust", ['available_quantity' => 1, 'reason' => 'تالف'])->assertOk();

        $this->getJson("/api/v1/inventory/transactions?product_id={$b->id}")->assertOk()->assertJsonCount(2, 'data');
        $this->getJson('/api/v1/inventory/transactions?type=adjustment')->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.reserved_before', 0)
            ->assertJsonPath('data.0.product.id', $b->id);
    }
}

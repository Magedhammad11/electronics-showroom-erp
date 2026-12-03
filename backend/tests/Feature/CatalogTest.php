<?php

namespace Tests\Feature;

use App\Enums\RoleName;
use App\Models\Category;
use App\Models\Product;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class CatalogTest extends TestCase
{
    use RefreshDatabase;

    private function productPayload(Category $category, array $overrides = []): array
    {
        return array_merge([
            'category_id' => $category->id,
            'name' => 'ثلاجة 18 قدم',
            'code' => 'FR-018',
            'sku' => 'SKU-FR-018',
            'barcode' => '6221234567890',
            'description' => 'نوفروست',
            'purchase_price' => 21000,
            'selling_price' => 25000,
            'minimum_stock' => 3,
            'status' => 'active',
            'initial_quantity' => 7,
        ], $overrides);
    }

    public function test_manager_creates_product_with_initial_stock_and_generated_qr(): void
    {
        $manager = $this->actingAsRole(RoleName::Manager);
        $category = Category::factory()->create();

        $response = $this->postJson('/api/v1/products', $this->productPayload($category))->assertCreated();

        $response->assertJsonPath('data.qr_code', 'P-FR-018')
            ->assertJsonPath('data.available_quantity', 7)
            ->assertJsonPath('data.reserved_quantity', 0)
            ->assertJsonPath('data.purchase_price', 21000.0)
            ->assertJsonPath('data.selling_price', 25000.0);

        $this->assertDatabaseHas('inventory_transactions', [
            'product_id' => $response->json('data.id'), 'type' => 'stock_in', 'quantity' => 7,
            'available_before' => 0, 'available_after' => 7, 'user_id' => $manager->id,
        ]);
        $this->assertDatabaseHas('audit_logs', ['action' => 'product.created', 'entity_id' => $response->json('data.id')]);
    }

    public function test_codes_must_be_unique(): void
    {
        $this->actingAsRole(RoleName::Manager);
        $category = Category::factory()->create();
        $this->postJson('/api/v1/products', $this->productPayload($category))->assertCreated();

        $this->postJson('/api/v1/products', $this->productPayload($category, ['sku' => 'OTHER', 'barcode' => null]))
            ->assertStatus(422)->assertJsonValidationErrors(['code'], 'errors');
    }

    public function test_update_does_not_touch_quantities_and_price_change_is_audited(): void
    {
        $this->actingAsRole(RoleName::Manager);
        $product = $this->product(5, ['selling_price' => 1000]);

        $this->putJson("/api/v1/products/{$product->id}", ['selling_price' => 1200, 'initial_quantity' => 99])
            ->assertStatus(422);

        $this->putJson("/api/v1/products/{$product->id}", ['selling_price' => 1200])
            ->assertOk()->assertJsonPath('data.selling_price', 1200.0)->assertJsonPath('data.available_quantity', 5);

        $this->assertDatabaseHas('audit_logs', ['action' => 'product.price_changed', 'entity_id' => $product->id]);
    }

    public function test_technician_sees_only_active_products_without_purchase_price(): void
    {
        $active = $this->product(4);
        $inactive = Product::factory()->inactive()->withStock(4)->create();
        $this->actingAsRole(RoleName::Technician);

        $response = $this->getJson('/api/v1/products')->assertOk();

        $ids = collect($response->json('data'))->pluck('id');
        $this->assertTrue($ids->contains($active->id));
        $this->assertFalse($ids->contains($inactive->id));
        $this->assertArrayNotHasKey('purchase_price', $response->json('data.0'));
        $this->assertArrayNotHasKey('reserved_quantity', $response->json('data.0'));
        $this->assertSame(4, $response->json('data.0.available_quantity'));

        $this->getJson("/api/v1/products/{$inactive->id}")->assertNotFound();
    }

    public function test_search_filter_low_stock_and_pagination(): void
    {
        $this->actingAsRole(RoleName::Manager);
        $category = Category::factory()->create();
        $fridge = $this->product(10, ['name' => 'Fridge Deluxe', 'category_id' => $category->id, 'minimum_stock' => 2]);
        $low = $this->product(1, ['name' => 'Washer', 'minimum_stock' => 3]);

        $this->getJson('/api/v1/products?search=Deluxe')->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $fridge->id);
        $this->getJson("/api/v1/products?category_id={$category->id}")->assertJsonCount(1, 'data');
        $this->getJson('/api/v1/products?low_stock=1')->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $low->id);
        $this->getJson('/api/v1/products?per_page=1')->assertJsonPath('meta.per_page', 1)->assertJsonPath('meta.total', 2);
    }

    public function test_lookup_by_barcode_qr_and_sku(): void
    {
        $product = $this->product(3, ['barcode' => '6220000000017']);
        $this->actingAsRole(RoleName::Technician);

        foreach (['6220000000017', $product->qr_code, $product->sku, $product->code] as $code) {
            $this->getJson('/api/v1/products/lookup?code='.urlencode($code))->assertOk()->assertJsonPath('data.id', $product->id);
        }

        $this->getJson('/api/v1/products/lookup?code=UNKNOWN')->assertNotFound();
    }

    public function test_product_image_upload(): void
    {
        Storage::fake('public');
        $this->actingAsRole(RoleName::Manager);
        $product = $this->product();

        $response = $this->postJson("/api/v1/products/{$product->id}/image", [
            'image' => UploadedFile::fake()->image('fridge.jpg', 600, 600),
        ])->assertOk();

        $this->assertNotNull($response->json('data.image_url'));
        Storage::disk('public')->assertExists($product->fresh()->image);

        $this->postJson("/api/v1/products/{$product->id}/image", ['image' => UploadedFile::fake()->create('doc.pdf', 10)])
            ->assertStatus(422);
    }

    public function test_product_with_reservations_cannot_be_deleted(): void
    {
        $manager = $this->actingAsRole(RoleName::Manager);
        $product = $this->product(5);
        $order = $this->createOrderAs($this->userWithRole(RoleName::Technician), [[$product, 2]]);
        $this->advanceOrder($order, 'approved', $manager);

        Sanctum::actingAs($manager);
        $this->deleteJson("/api/v1/products/{$product->id}")->assertStatus(409)->assertJsonPath('code', 'PRODUCT_HAS_RESERVATIONS');

        $free = $this->product(5);
        $this->deleteJson("/api/v1/products/{$free->id}")->assertOk();
        $this->assertSoftDeleted('products', ['id' => $free->id]);
    }

    public function test_category_crud_and_delete_rule(): void
    {
        Storage::fake('public');
        $this->actingAsRole(RoleName::Manager);

        $id = $this->postJson('/api/v1/categories', ['name' => 'تكييفات'])->assertCreated()->json('data.id');
        $this->postJson('/api/v1/categories', ['name' => 'تكييفات'])->assertStatus(422);
        $this->putJson("/api/v1/categories/{$id}", ['name' => 'تكييفات سبليت'])->assertOk()->assertJsonPath('data.name', 'تكييفات سبليت');
        $this->postJson("/api/v1/categories/{$id}/image", ['image' => UploadedFile::fake()->image('ac.png')])->assertOk();

        $this->product(1, ['category_id' => $id]);
        $this->deleteJson("/api/v1/categories/{$id}")->assertStatus(409)->assertJsonPath('code', 'CATEGORY_HAS_PRODUCTS');

        $empty = Category::factory()->create();
        $this->deleteJson("/api/v1/categories/{$empty->id}")->assertOk();
        $this->assertSoftDeleted('categories', ['id' => $empty->id]);
    }
}

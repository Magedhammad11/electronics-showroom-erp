<?php

namespace Database\Factories;

use App\Enums\RecordStatus;
use App\Models\Category;
use App\Models\Inventory;
use App\Models\Product;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * Test-only factory. Inventory rows are created directly here; application code must
 * always change quantities through InventoryService.
 *
 * @extends Factory<Product>
 */
class ProductFactory extends Factory
{
    public function definition(): array
    {
        $code = strtoupper(fake()->unique()->bothify('P-####??'));

        return [
            'category_id' => Category::factory(),
            'name' => fake()->words(3, true),
            'code' => $code,
            'sku' => 'SKU-'.$code,
            'barcode' => fake()->unique()->ean13(),
            'qr_code' => Product::generateQrCode($code),
            'description' => fake()->sentence(),
            'purchase_price' => 800,
            'selling_price' => 1000,
            'minimum_stock' => 1,
            'status' => RecordStatus::Active,
        ];
    }

    public function inactive(): static
    {
        return $this->state(fn () => ['status' => RecordStatus::Inactive]);
    }

    public function withStock(int $available, int $reserved = 0, int $sold = 0): static
    {
        return $this->afterCreating(function (Product $product) use ($available, $reserved, $sold) {
            Inventory::updateOrCreate(['product_id' => $product->id], [
                'available_quantity' => $available,
                'reserved_quantity' => $reserved,
                'sold_quantity' => $sold,
            ]);
        });
    }

    public function configure(): static
    {
        return $this->afterCreating(function (Product $product) {
            Inventory::firstOrCreate(['product_id' => $product->id]);
        });
    }
}

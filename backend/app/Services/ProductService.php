<?php

namespace App\Services;

use App\Exceptions\BusinessException;
use App\Models\Inventory;
use App\Models\Product;
use App\Models\User;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;

class ProductService
{
    private const TRACKED = ['name', 'code', 'sku', 'barcode', 'category_id', 'purchase_price', 'selling_price', 'minimum_stock', 'status'];

    public function __construct(
        private readonly InventoryService $inventory,
        private readonly AuditLogger $audit,
    ) {}

    public function create(array $data, User $user): Product
    {
        $initial = (int) ($data['initial_quantity'] ?? 0);
        unset($data['initial_quantity']);

        $product = DB::transaction(function () use ($data, $user, $initial) {
            $data['qr_code'] = Product::generateQrCode($data['code']);
            $product = Product::create($data);
            Inventory::create(['product_id' => $product->id]);

            if ($initial > 0) {
                $this->inventory->stockIn($product, $initial, $user, __('messages.inventory.initial_stock'));
            }

            $this->audit->log('product.created', 'product', $product->id, [], $product->only(self::TRACKED) + ['initial_quantity' => $initial], $user);

            return $product;
        });

        return $product->load(['category', 'inventory']);
    }

    public function update(Product $product, array $data, User $user): Product
    {
        unset($data['initial_quantity'], $data['qr_code']);
        $old = $product->only(self::TRACKED);

        if (isset($data['code']) && $data['code'] !== $product->code) {
            $data['qr_code'] = Product::generateQrCode($data['code']);
        }

        $product->update($data);
        $changes = array_intersect_key($product->getChanges(), array_flip(self::TRACKED));

        if ($changes !== []) {
            $this->audit->log(
                array_key_exists('selling_price', $changes) || array_key_exists('purchase_price', $changes) ? 'product.price_changed' : 'product.updated',
                'product', $product->id, array_intersect_key($old, $changes), $changes, $user,
            );
        }

        return $product->load(['category', 'inventory']);
    }

    public function updateImage(Product $product, UploadedFile $image, User $user): Product
    {
        $old = $product->image;
        $product->update(['image' => $image->store('products', 'public')]);
        if ($old) {
            Storage::disk('public')->delete($old);
        }
        $this->audit->log('product.image_updated', 'product', $product->id, ['image' => $old], ['image' => $product->image], $user);

        return $product->load(['category', 'inventory']);
    }

    public function delete(Product $product, User $user): void
    {
        DB::transaction(function () use ($product, $user) {
            $inventory = Inventory::query()->where('product_id', $product->id)->lockForUpdate()->first();
            if ($inventory && $inventory->reserved_quantity > 0) {
                throw new BusinessException(__('messages.products.has_reservations'), 'PRODUCT_HAS_RESERVATIONS', 409);
            }
            $product->delete();
            $this->audit->log('product.deleted', 'product', $product->id, $product->only(self::TRACKED), [], $user);
        });
    }
}

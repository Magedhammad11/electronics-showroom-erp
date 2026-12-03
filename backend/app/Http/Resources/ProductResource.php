<?php

namespace App\Http\Resources;

use App\Enums\Permission;
use App\Models\Product;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Facades\Storage;

/**
 * Purchase price and reserved/sold quantities are visible only to users with products.manage.
 *
 * @mixin Product
 */
class ProductResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $canManage = (bool) $request->user()?->hasPermission(Permission::ProductsManage);
        $inventory = $this->relationLoaded('inventory') ? $this->inventory : null;

        return [
            'id' => $this->id,
            'category_id' => $this->category_id,
            'category' => $this->whenLoaded('category', fn () => $this->category ? [
                'id' => $this->category->id,
                'name' => $this->category->name,
            ] : null),
            'name' => $this->name,
            'code' => $this->code,
            'sku' => $this->sku,
            'barcode' => $this->barcode,
            'qr_code' => $this->qr_code,
            'description' => $this->description,
            'selling_price' => (float) $this->selling_price,
            'purchase_price' => $this->when($canManage, fn () => (float) $this->purchase_price),
            'image_url' => $this->image ? Storage::disk('public')->url($this->image) : null,
            'minimum_stock' => $this->minimum_stock,
            'status' => $this->status?->value,
            'available_quantity' => (int) ($inventory?->available_quantity ?? 0),
            'reserved_quantity' => $this->when($canManage, fn () => (int) ($inventory?->reserved_quantity ?? 0)),
            'sold_quantity' => $this->when($canManage, fn () => (int) ($inventory?->sold_quantity ?? 0)),
            'is_low_stock' => ($inventory?->available_quantity ?? 0) <= $this->minimum_stock,
            'created_at' => $this->created_at,
            'updated_at' => $this->updated_at,
        ];
    }
}

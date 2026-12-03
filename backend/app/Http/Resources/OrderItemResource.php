<?php

namespace App\Http\Resources;

use App\Models\InvoiceItem;
use App\Models\OrderItem;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Facades\Storage;

/** @mixin OrderItem|InvoiceItem */
class OrderItemResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $image = $this->relationLoaded('product') ? $this->product?->image : null;

        return [
            'id' => $this->id,
            'product_id' => $this->product_id,
            'product_name' => $this->product_name,
            'product_code' => $this->product_code,
            'product_image_url' => $image ? Storage::disk('public')->url($image) : null,
            'quantity' => $this->quantity,
            'unit_price' => (float) $this->unit_price,
            'total_price' => (float) $this->total_price,
        ];
    }
}

<?php

namespace App\Http\Resources;

use App\Models\InventoryTransaction;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin InventoryTransaction */
class InventoryTransactionResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'product' => $this->whenLoaded('product', fn () => $this->product ? [
                'id' => $this->product->id,
                'name' => $this->product->name,
                'code' => $this->product->code,
            ] : null),
            'user' => $this->whenLoaded('user', fn () => $this->user ? ['id' => $this->user->id, 'name' => $this->user->name] : null),
            'order_id' => $this->order_id,
            'order_number' => $this->whenLoaded('order', fn () => $this->order?->order_number),
            'invoice_id' => $this->invoice_id,
            'invoice_number' => $this->whenLoaded('invoice', fn () => $this->invoice?->invoice_number),
            'type' => $this->type->value,
            'quantity' => $this->quantity,
            'available_before' => $this->available_before,
            'available_after' => $this->available_after,
            'reserved_before' => $this->reserved_before,
            'reserved_after' => $this->reserved_after,
            'sold_before' => $this->sold_before,
            'sold_after' => $this->sold_after,
            'notes' => $this->notes,
            'created_at' => $this->created_at,
        ];
    }
}

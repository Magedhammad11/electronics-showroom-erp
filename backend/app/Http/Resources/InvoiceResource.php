<?php

namespace App\Http\Resources;

use App\Models\Invoice;
use App\Services\SettingsService;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin Invoice */
class InvoiceResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $settings = app(SettingsService::class);

        return [
            'id' => $this->id,
            'invoice_number' => $this->invoice_number,
            'source' => $this->source->value,
            'order_id' => $this->order_id,
            'order_number' => $this->whenLoaded('order', fn () => $this->order?->order_number),
            'customer_name' => $this->customer_name,
            'customer_phone' => $this->customer_phone,
            'subtotal' => (float) $this->subtotal,
            'discount' => (float) $this->discount,
            'total' => (float) $this->total,
            'payment_method' => $this->payment_method->value,
            'status' => $this->status->value,
            'notes' => $this->notes,
            'created_by' => $this->whenLoaded('creator', fn () => $this->creator ? ['id' => $this->creator->id, 'name' => $this->creator->name] : null),
            'cancelled_by' => $this->whenLoaded('canceller', fn () => $this->canceller ? ['id' => $this->canceller->id, 'name' => $this->canceller->name] : null),
            'cancelled_at' => $this->cancelled_at,
            'cancel_reason' => $this->cancel_reason,
            'print_count' => $this->print_count,
            'items' => OrderItemResource::collection($this->whenLoaded('items')),
            'store' => $this->when($this->relationLoaded('items'), fn () => [
                'name' => $settings->get('store_name'),
                'phone' => $settings->get('store_phone') ?: null,
                'address' => $settings->get('store_address') ?: null,
                'tax_number' => $settings->get('tax_number') ?: null,
            ]),
            'created_at' => $this->created_at,
        ];
    }
}

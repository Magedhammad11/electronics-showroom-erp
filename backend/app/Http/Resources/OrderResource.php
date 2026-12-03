<?php

namespace App\Http\Resources;

use App\Models\Order;
use App\Services\OrderWorkflowService;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Facades\URL;

/** @mixin Order */
class OrderResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $user = $request->user();

        return [
            'id' => $this->id,
            'order_number' => $this->order_number,
            'status' => $this->status->value,
            'customer_name' => $this->customer_name,
            'customer_phone' => $this->customer_phone,
            'governorate' => $this->governorate,
            'city' => $this->city,
            'area' => $this->area,
            'address' => $this->address,
            'latitude' => $this->latitude,
            'longitude' => $this->longitude,
            'work_description' => $this->work_description,
            'notes' => $this->notes,
            'total_amount' => (float) $this->total_amount,
            'items_count' => $this->items_count ?? ($this->relationLoaded('items') ? $this->items->count() : null),
            'technician' => $this->whenLoaded('technician', fn () => $this->technician ? new UserBriefResource($this->technician) : null),
            'delivery' => $this->whenLoaded('delivery', fn () => $this->delivery ? new UserBriefResource($this->delivery) : null),
            'approved_by' => $this->whenLoaded('approver', fn () => $this->approver ? ['id' => $this->approver->id, 'name' => $this->approver->name] : null),
            'approved_at' => $this->approved_at,
            'rejection_reason' => $this->rejection_reason,
            'cancellation_reason' => $this->cancellation_reason,
            'cancelled_by' => $this->whenLoaded('canceller', fn () => $this->canceller ? ['id' => $this->canceller->id, 'name' => $this->canceller->name] : null),
            'cancelled_at' => $this->cancelled_at,
            'assigned_at' => $this->assigned_at,
            'delivered_at' => $this->delivered_at,
            'recipient_name' => $this->recipient_name,
            'delivery_notes' => $this->delivery_notes,
            'delivery_proof_url' => $this->proofUrl('proof', $this->delivery_proof_path),
            'signature_url' => $this->proofUrl('signature', $this->signature_path),
            'invoice_id' => $this->whenLoaded('invoice', fn () => $this->invoice?->id),
            'items' => OrderItemResource::collection($this->whenLoaded('items')),
            'history' => OrderStatusHistoryResource::collection($this->whenLoaded('history')),
            'allowed_actions' => $this->when(
                $user !== null && $this->relationLoaded('items'),
                fn () => app(OrderWorkflowService::class)->allowedActions($this->resource, $user),
            ),
            'created_at' => $this->created_at,
            'updated_at' => $this->updated_at,
        ];
    }

    /** Proof files are private; expose them through short-lived signed URLs only. */
    private function proofUrl(string $type, ?string $path): ?string
    {
        if (! $path || ! Storage::disk(OrderWorkflowService::PROOF_DISK)->exists($path)) {
            return null;
        }

        return URL::temporarySignedRoute('orders.proof', now()->addMinutes(30), ['order' => $this->id, 'type' => $type]);
    }
}

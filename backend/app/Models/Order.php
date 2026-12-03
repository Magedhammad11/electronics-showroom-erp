<?php

namespace App\Models;

use App\Enums\OrderStatus;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

/**
 * Status and stock markers are changed only by App\Services\OrderWorkflowService.
 */
#[Fillable([
    'order_number', 'technician_id', 'delivery_id',
    'customer_name', 'customer_phone', 'governorate', 'city', 'area', 'address',
    'latitude', 'longitude', 'work_description', 'notes', 'status', 'total_amount',
])]
class Order extends Model
{
    protected function casts(): array
    {
        return [
            'status' => OrderStatus::class,
            'technician_id' => 'integer',
            'delivery_id' => 'integer',
            'approved_by' => 'integer',
            'cancelled_by' => 'integer',
            'total_amount' => 'decimal:2',
            'latitude' => 'float',
            'longitude' => 'float',
            'approved_at' => 'datetime',
            'assigned_at' => 'datetime',
            'delivered_at' => 'datetime',
            'cancelled_at' => 'datetime',
            'stock_reserved_at' => 'datetime',
            'stock_released_at' => 'datetime',
            'stock_committed_at' => 'datetime',
        ];
    }

    public function items(): HasMany
    {
        return $this->hasMany(OrderItem::class);
    }

    public function history(): HasMany
    {
        return $this->hasMany(OrderStatusHistory::class)->orderBy('id');
    }

    public function technician(): BelongsTo
    {
        return $this->belongsTo(User::class, 'technician_id')->withTrashed();
    }

    public function delivery(): BelongsTo
    {
        return $this->belongsTo(User::class, 'delivery_id')->withTrashed();
    }

    public function approver(): BelongsTo
    {
        return $this->belongsTo(User::class, 'approved_by')->withTrashed();
    }

    public function canceller(): BelongsTo
    {
        return $this->belongsTo(User::class, 'cancelled_by')->withTrashed();
    }

    public function invoice(): HasOne
    {
        return $this->hasOne(Invoice::class);
    }

    /** Restrict a query to the orders the user is allowed to see. */
    public function scopeVisibleTo(Builder $query, User $user): Builder
    {
        if ($user->hasPermission('orders.view_all')) {
            return $query;
        }

        return $query->where(function (Builder $q) use ($user) {
            $q->where('technician_id', $user->id)->orWhere('delivery_id', $user->id);
        });
    }
}

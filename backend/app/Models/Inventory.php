<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * Never update quantities directly — go through App\Services\InventoryService,
 * which locks the row and writes an inventory_transactions entry.
 */
#[Fillable(['product_id', 'available_quantity', 'reserved_quantity', 'sold_quantity'])]
class Inventory extends Model
{
    protected function casts(): array
    {
        return [
            'available_quantity' => 'integer',
            'reserved_quantity' => 'integer',
            'sold_quantity' => 'integer',
        ];
    }

    public function product(): BelongsTo
    {
        return $this->belongsTo(Product::class)->withTrashed();
    }
}

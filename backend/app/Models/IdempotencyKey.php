<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['user_id', 'key', 'method', 'path', 'request_hash', 'status_code', 'response_body', 'completed_at'])]
class IdempotencyKey extends Model
{
    public const UPDATED_AT = null;

    protected function casts(): array
    {
        return [
            'status_code' => 'integer',
            'completed_at' => 'datetime',
        ];
    }
}

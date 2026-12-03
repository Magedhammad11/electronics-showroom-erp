<?php

namespace App\Console\Commands;

use App\Models\IdempotencyKey;
use Illuminate\Console\Command;

class PruneIdempotencyKeys extends Command
{
    protected $signature = 'almas:prune-idempotency-keys';

    protected $description = 'Delete Idempotency-Key records older than the configured TTL';

    public function handle(): int
    {
        $deleted = IdempotencyKey::query()
            ->where('created_at', '<', now()->subHours((int) config('almas.idempotency_ttl_hours', 24)))
            ->delete();

        $this->info("Pruned {$deleted} idempotency keys.");

        return self::SUCCESS;
    }
}

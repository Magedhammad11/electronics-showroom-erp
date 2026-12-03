<?php

use Illuminate\Support\Facades\Schedule;

/*
| Laravel Scheduler — on the server a single cron entry runs it every minute:
|   * * * * * cd /var/www/almas/backend && php artisan schedule:run >> /dev/null 2>&1
*/

Schedule::command('almas:prune-idempotency-keys')->hourly()->withoutOverlapping();
Schedule::command('sanctum:prune-expired --hours=24')->daily();
Schedule::command('queue:prune-failed --hours=168')->daily();
Schedule::command('model:prune')->daily();

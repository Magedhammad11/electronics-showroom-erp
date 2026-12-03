<?php

return [
    // Requests per minute per authenticated user (or IP) on the API.
    'rate_limit_per_minute' => (int) env('API_RATE_LIMIT', 120),

    // How long Idempotency-Key records are kept before pruning (hours).
    'idempotency_ttl_hours' => (int) env('IDEMPOTENCY_TTL_HOURS', 24),

    // Initial Super Admin account created by `php artisan db:seed` (password is never stored in code).
    'super_admin' => [
        'name' => env('SUPER_ADMIN_NAME', 'Super Admin'),
        'email' => env('SUPER_ADMIN_EMAIL'),
        'phone' => env('SUPER_ADMIN_PHONE'),
        'password' => env('SUPER_ADMIN_PASSWORD'),
    ],
];

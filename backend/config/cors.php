<?php

/*
| CORS for the Flutter Web app (the mobile apps are not affected by CORS).
| The API uses Bearer tokens, never cookies, so credentials are not shared.
| Production: CORS_ALLOWED_ORIGINS=https://app.example.com
*/

return [

    'paths' => ['api/*'],

    'allowed_methods' => ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],

    'allowed_origins' => array_filter(array_map('trim', explode(',', (string) env('CORS_ALLOWED_ORIGINS', '*')))),

    'allowed_origins_patterns' => [],

    'allowed_headers' => ['Authorization', 'Content-Type', 'Accept', 'Accept-Language', 'Idempotency-Key', 'X-Requested-With', 'X-Socket-ID'],

    'exposed_headers' => ['Idempotent-Replayed', 'Content-Disposition', 'Content-Language'],

    'max_age' => 3600,

    'supports_credentials' => false,

];

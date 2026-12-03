<?php

namespace App\Services\Push;

use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use RuntimeException;

/**
 * Minimal Firebase Cloud Messaging HTTP v1 client (service-account OAuth2, RS256 JWT).
 * Configure FCM_CREDENTIALS (path to the service-account JSON, kept outside the web root)
 * and FCM_PROJECT_ID. When not configured, push delivery is skipped silently.
 */
class FcmClient
{
    public const RESULT_OK = 'ok';

    public const RESULT_UNREGISTERED = 'unregistered';

    public const RESULT_FAILED = 'failed';

    public function __construct(
        private readonly ?string $credentialsPath,
        private readonly ?string $projectId,
    ) {}

    public function isConfigured(): bool
    {
        return $this->credentialsPath && $this->projectId && is_readable($this->credentialsPath);
    }

    public function send(string $deviceToken, string $title, string $body, array $data = []): string
    {
        $response = Http::withToken($this->accessToken())
            ->timeout(10)
            ->post("https://fcm.googleapis.com/v1/projects/{$this->projectId}/messages:send", [
                'message' => [
                    'token' => $deviceToken,
                    'notification' => ['title' => $title, 'body' => $body],
                    'data' => array_map('strval', $data),
                    'android' => ['priority' => 'high', 'notification' => ['sound' => 'default']],
                    'apns' => ['payload' => ['aps' => ['sound' => 'default']]],
                ],
            ]);

        if ($response->successful()) {
            return self::RESULT_OK;
        }

        $status = $response->json('error.status');
        if ($response->status() === 404 || in_array($status, ['NOT_FOUND', 'UNREGISTERED'], true)) {
            return self::RESULT_UNREGISTERED;
        }

        return self::RESULT_FAILED;
    }

    private function accessToken(): string
    {
        return Cache::remember('fcm.access_token', now()->addMinutes(50), function () {
            $credentials = json_decode((string) file_get_contents($this->credentialsPath), true);
            if (! is_array($credentials) || empty($credentials['private_key']) || empty($credentials['client_email'])) {
                throw new RuntimeException('Invalid FCM service-account file.');
            }

            $tokenUri = $credentials['token_uri'] ?? 'https://oauth2.googleapis.com/token';
            $now = time();
            $segments = [
                $this->base64Url(json_encode(['alg' => 'RS256', 'typ' => 'JWT'])),
                $this->base64Url(json_encode([
                    'iss' => $credentials['client_email'],
                    'scope' => 'https://www.googleapis.com/auth/firebase.messaging',
                    'aud' => $tokenUri,
                    'iat' => $now,
                    'exp' => $now + 3600,
                ])),
            ];

            $signature = '';
            if (! openssl_sign(implode('.', $segments), $signature, $credentials['private_key'], OPENSSL_ALGO_SHA256)) {
                throw new RuntimeException('Unable to sign FCM JWT.');
            }
            $segments[] = $this->base64Url($signature);

            $response = Http::asForm()->timeout(10)->post($tokenUri, [
                'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
                'assertion' => implode('.', $segments),
            ])->throw();

            return (string) $response->json('access_token');
        });
    }

    private function base64Url(string $value): string
    {
        return rtrim(strtr(base64_encode($value), '+/', '-_'), '=');
    }
}

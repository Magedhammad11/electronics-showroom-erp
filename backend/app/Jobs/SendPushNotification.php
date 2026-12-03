<?php

namespace App\Jobs;

use App\Models\DeviceToken;
use App\Services\Push\FcmClient;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;
use Illuminate\Support\Facades\Log;

/**
 * Delivers a push notification to the recipients' phones through FCM (which also relays to
 * APNs for iOS). FCM is used ONLY as a delivery channel — data lives in MySQL.
 */
class SendPushNotification implements ShouldQueue
{
    use Queueable;

    public int $tries = 3;

    public int $backoff = 30;

    /**
     * @param  list<int>  $userIds
     * @param  array<string, string>  $data
     */
    public function __construct(
        public array $userIds,
        public string $title,
        public string $body,
        public array $data = [],
    ) {}

    public function handle(FcmClient $fcm): void
    {
        if (! $fcm->isConfigured()) {
            return;
        }

        $tokens = DeviceToken::query()->whereIn('user_id', $this->userIds)->get();

        foreach ($tokens as $token) {
            $result = $fcm->send($token->token, $this->title, $this->body, $this->data);

            if ($result === FcmClient::RESULT_UNREGISTERED) {
                $token->delete();
            } elseif ($result === FcmClient::RESULT_OK) {
                $token->forceFill(['last_used_at' => now()])->save();
            } else {
                Log::warning('FCM push failed', ['device_token_id' => $token->id]);
            }
        }
    }
}

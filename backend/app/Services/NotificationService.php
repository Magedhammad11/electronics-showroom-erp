<?php

namespace App\Services;

use App\Enums\Permission;
use App\Events\NotificationCreated;
use App\Jobs\SendPushNotification;
use App\Models\User;
use App\Models\UserNotification;
use Illuminate\Support\Collection;

/**
 * Stores in-app notifications, broadcasts them over WebSocket (after commit)
 * and queues a mobile push (FCM) for the same recipients.
 */
class NotificationService
{
    /**
     * @param  iterable<User>|User  $users
     */
    public function send(iterable|User $users, string $type, string $title, string $body, ?int $relatedId = null, array $data = [], ?int $exceptUserId = null): void
    {
        $recipients = Collection::wrap($users instanceof User ? [$users] : $users)
            ->filter(fn ($u) => $u instanceof User && $u->isActive() && $u->id !== $exceptUserId)
            ->unique('id')
            ->values();

        if ($recipients->isEmpty()) {
            return;
        }

        foreach ($recipients as $user) {
            $notification = UserNotification::create([
                'user_id' => $user->id,
                'title' => $title,
                'body' => $body,
                'type' => $type,
                'related_id' => $relatedId,
                'data' => $data ?: null,
            ]);

            event(new NotificationCreated($notification));
        }

        SendPushNotification::dispatch(
            $recipients->pluck('id')->all(),
            $title,
            $body,
            array_merge($data, ['type' => $type, 'related_id' => (string) ($relatedId ?? '')]),
        )->afterCommit();
    }

    public function notifyManagers(string $type, string $title, string $body, ?int $relatedId = null, array $data = [], ?int $exceptUserId = null): void
    {
        $this->send($this->managers(), $type, $title, $body, $relatedId, $data, $exceptUserId);
    }

    /** @return Collection<int, User> */
    public function managers(): Collection
    {
        return User::query()->active()->withPermission(Permission::OrdersViewAll)->with('role')->get();
    }
}

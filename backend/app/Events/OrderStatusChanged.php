<?php

namespace App\Events;

use App\Enums\OrderStatus;
use App\Models\Order;
use Illuminate\Broadcasting\PrivateChannel;
use Illuminate\Contracts\Broadcasting\ShouldBroadcast;
use Illuminate\Contracts\Events\ShouldDispatchAfterCommit;
use Illuminate\Foundation\Events\Dispatchable;
use Illuminate\Queue\SerializesModels;

/**
 * Fired after every workflow transition. Broadcast as `order.updated` to managers, the
 * technician and the assigned delivery representative; App\Listeners\SendOrderNotifications
 * turns it into in-app + push notifications.
 */
class OrderStatusChanged implements ShouldBroadcast, ShouldDispatchAfterCommit
{
    use Dispatchable, SerializesModels;

    public function __construct(
        public Order $order,
        public OrderStatus $from,
        public ?int $actorId,
        public ?int $previousDeliveryId = null,
    ) {}

    public function broadcastOn(): array
    {
        $userIds = array_filter(array_unique([
            $this->order->technician_id,
            $this->order->delivery_id,
            $this->previousDeliveryId,
        ]));

        return [
            new PrivateChannel('managers'),
            ...array_map(fn ($id) => new PrivateChannel('user.'.$id), array_values($userIds)),
        ];
    }

    public function broadcastAs(): string
    {
        return 'order.updated';
    }

    public function broadcastWith(): array
    {
        return ['order' => self::summary($this->order)];
    }

    /** @return array<string, mixed> */
    public static function summary(Order $order): array
    {
        return [
            'id' => $order->id,
            'order_number' => $order->order_number,
            'status' => $order->status->value,
            'technician_id' => $order->technician_id,
            'delivery_id' => $order->delivery_id,
            'updated_at' => $order->updated_at?->toJSON(),
        ];
    }
}

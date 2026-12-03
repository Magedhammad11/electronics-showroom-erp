<?php

namespace App\Enums;

/**
 * Single source of truth for the order lifecycle (docs/ARCHITECTURE.md §3).
 */
enum OrderStatus: string
{
    case PendingApproval = 'pending_approval';
    case Approved = 'approved';
    case Rejected = 'rejected';
    case Preparing = 'preparing';
    case ReadyForPickup = 'ready_for_pickup';
    case Assigned = 'assigned';
    case Received = 'received';
    case OutForDelivery = 'out_for_delivery';
    case Arrived = 'arrived';
    case Delivered = 'delivered';
    case Cancelled = 'cancelled';

    /** @return array<string, list<OrderStatus>> */
    private static function transitions(): array
    {
        return [
            self::PendingApproval->value => [self::Approved, self::Rejected, self::Cancelled],
            self::Approved->value => [self::Preparing, self::Cancelled],
            self::Preparing->value => [self::ReadyForPickup, self::Cancelled],
            self::ReadyForPickup->value => [self::Assigned, self::Cancelled],
            // assigned -> assigned = re-assignment to another representative before pickup.
            self::Assigned->value => [self::Assigned, self::Received, self::Cancelled],
            self::Received->value => [self::OutForDelivery, self::Cancelled],
            self::OutForDelivery->value => [self::Arrived, self::Cancelled],
            self::Arrived->value => [self::Delivered, self::Cancelled],
            self::Delivered->value => [],
            self::Rejected->value => [],
            self::Cancelled->value => [],
        ];
    }

    public function canTransitionTo(self $to): bool
    {
        return in_array($to, self::transitions()[$this->value], true);
    }

    public function isFinal(): bool
    {
        return self::transitions()[$this->value] === [];
    }

    /** Statuses in which the order's quantities sit in reserved stock. */
    public function holdsReservation(): bool
    {
        return in_array($this, [
            self::Approved, self::Preparing, self::ReadyForPickup,
            self::Assigned, self::Received, self::OutForDelivery, self::Arrived,
        ], true);
    }

    /** @return list<OrderStatus> */
    public static function inDelivery(): array
    {
        return [self::Assigned, self::Received, self::OutForDelivery, self::Arrived];
    }

    /** @return list<string> */
    public static function values(): array
    {
        return array_column(self::cases(), 'value');
    }
}

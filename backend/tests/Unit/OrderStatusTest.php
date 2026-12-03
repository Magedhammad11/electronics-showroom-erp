<?php

namespace Tests\Unit;

use App\Enums\OrderStatus as S;
use PHPUnit\Framework\TestCase;

class OrderStatusTest extends TestCase
{
    public function test_happy_path_is_strictly_ordered(): void
    {
        $path = [S::PendingApproval, S::Approved, S::Preparing, S::ReadyForPickup, S::Assigned, S::Received, S::OutForDelivery, S::Arrived, S::Delivered];

        for ($i = 0; $i < count($path) - 1; $i++) {
            $this->assertTrue($path[$i]->canTransitionTo($path[$i + 1]), "{$path[$i]->value} -> {$path[$i + 1]->value}");

            // No skipping ahead by two or more steps.
            for ($j = $i + 2; $j < count($path); $j++) {
                $this->assertFalse($path[$i]->canTransitionTo($path[$j]), "{$path[$i]->value} must not jump to {$path[$j]->value}");
            }
        }
    }

    public function test_final_states_have_no_exit(): void
    {
        foreach ([S::Delivered, S::Rejected, S::Cancelled] as $final) {
            $this->assertTrue($final->isFinal());
            foreach (S::cases() as $to) {
                $this->assertFalse($final->canTransitionTo($to));
            }
        }
    }

    public function test_cancel_is_possible_from_every_non_final_state_and_reject_only_from_pending(): void
    {
        foreach (S::cases() as $status) {
            $this->assertSame(! $status->isFinal(), $status->canTransitionTo(S::Cancelled), $status->value);
            $this->assertSame($status === S::PendingApproval, $status->canTransitionTo(S::Rejected), $status->value);
        }
    }

    public function test_reservation_is_held_between_approval_and_delivery(): void
    {
        $holding = array_filter(S::cases(), fn (S $s) => $s->holdsReservation());

        $this->assertEqualsCanonicalizing(
            [S::Approved, S::Preparing, S::ReadyForPickup, S::Assigned, S::Received, S::OutForDelivery, S::Arrived],
            array_values($holding),
        );
    }
}

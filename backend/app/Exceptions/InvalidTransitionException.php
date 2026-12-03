<?php

namespace App\Exceptions;

use App\Enums\OrderStatus;

class InvalidTransitionException extends BusinessException
{
    public function __construct(OrderStatus $from, OrderStatus $to)
    {
        parent::__construct(
            __('messages.orders.invalid_transition', [
                'from' => __('messages.status.'.$from->value),
                'to' => __('messages.status.'.$to->value),
            ]),
            'INVALID_TRANSITION',
            409,
        );
    }
}

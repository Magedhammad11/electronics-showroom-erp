<?php

namespace App\Policies;

use App\Enums\Permission;
use App\Models\Order;
use App\Models\User;

class OrderPolicy
{
    /** Managers see everything; a technician sees own orders; a representative sees assigned ones. */
    public function view(User $user, Order $order): bool
    {
        return $user->hasPermission(Permission::OrdersViewAll)
            || $order->technician_id === $user->id
            || $order->delivery_id === $user->id;
    }

    /** Delivery-status updates and confirmation: only the assigned representative. */
    public function deliver(User $user, Order $order): bool
    {
        return $user->hasPermission(Permission::OrdersDeliver)
            && $order->delivery_id !== null
            && $order->delivery_id === $user->id;
    }
}

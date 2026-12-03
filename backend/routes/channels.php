<?php

use App\Enums\Permission;
use App\Models\User;
use Illuminate\Support\Facades\Broadcast;

/*
| Private WebSocket channels (Laravel Reverb). Authorised through
| POST /api/broadcasting/auth with the Sanctum bearer token.
*/

// Personal channel: notifications + updates of the user's own / assigned orders.
Broadcast::channel('user.{id}', fn (User $user, int $id) => $user->isActive() && $user->id === $id);

// Managers' live dashboard: every order and inventory change.
Broadcast::channel('managers', fn (User $user) => $user->isActive() && $user->hasPermission(Permission::OrdersViewAll));

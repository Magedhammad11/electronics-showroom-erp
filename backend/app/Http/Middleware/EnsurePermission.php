<?php

namespace App\Http\Middleware;

use App\Support\ApiResponse;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Route middleware: `permission:orders.approve` or `permission:a|b` (any of).
 */
class EnsurePermission
{
    public function handle(Request $request, Closure $next, string $permissions): Response
    {
        $user = $request->user();

        if (! $user) {
            return ApiResponse::error(__('messages.errors.unauthenticated'), 'UNAUTHENTICATED', 401);
        }

        foreach (explode('|', $permissions) as $permission) {
            if ($user->hasPermission(trim($permission))) {
                return $next($request);
            }
        }

        return ApiResponse::error(__('messages.errors.forbidden'), 'FORBIDDEN', 403);
    }
}

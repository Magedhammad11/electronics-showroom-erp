<?php

namespace App\Http\Middleware;

use App\Support\ApiResponse;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/** Blocks deactivated accounts even if they still hold a valid token. */
class EnsureUserIsActive
{
    public function handle(Request $request, Closure $next): Response
    {
        $user = $request->user();

        if ($user && ! $user->isActive()) {
            $user->revokeCurrentToken();

            return ApiResponse::error(__('messages.auth.inactive'), 'ACCOUNT_INACTIVE', 403);
        }

        return $next($request);
    }
}

<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\ChangePasswordRequest;
use App\Http\Requests\Auth\LoginRequest;
use App\Http\Resources\UserResource;
use App\Models\User;
use App\Services\AuditLogger;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;

class AuthController extends Controller
{
    public function __construct(private readonly AuditLogger $audit) {}

    public function login(LoginRequest $request): JsonResponse
    {
        $login = trim($request->string('login')->toString());
        $field = filter_var($login, FILTER_VALIDATE_EMAIL) ? 'email' : 'phone';
        $user = User::query()->with('role')->where($field, $field === 'email' ? mb_strtolower($login) : $login)->first();

        if (! $user || ! Hash::check($request->string('password')->toString(), $user->password)) {
            // Same response for unknown user and wrong password (no account enumeration).
            return ApiResponse::error(__('messages.auth.invalid_credentials'), 'INVALID_CREDENTIALS', 422, [
                'login' => [__('messages.auth.invalid_credentials')],
            ]);
        }

        if (! $user->isActive()) {
            return ApiResponse::error(__('messages.auth.inactive'), 'ACCOUNT_INACTIVE', 403);
        }

        $expiration = config('sanctum.expiration');
        $token = $user->createToken(
            $request->string('device_name')->limit(100, '')->toString(),
            ['*'],
            $expiration ? now()->addMinutes((int) $expiration) : null,
        );

        $user->forceFill(['last_login_at' => now()])->save();
        $this->audit->log('auth.login', 'user', $user->id, [], ['device' => $request->input('device_name')], $user);

        return ApiResponse::success([
            'token' => $token->plainTextToken,
            'token_type' => 'Bearer',
            'expires_at' => $token->accessToken->expires_at,
            'user' => new UserResource($user),
        ], __('messages.auth.logged_in'));
    }

    public function me(Request $request): JsonResponse
    {
        return ApiResponse::success(new UserResource($request->user()->load('role')));
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->revokeCurrentToken();

        return ApiResponse::success(null, __('messages.auth.logged_out'));
    }

    public function changePassword(ChangePasswordRequest $request): JsonResponse
    {
        $user = $request->user();
        $user->forceFill(['password' => $request->string('password')->toString()])->save();

        // Sign out every other device.
        $currentId = $user->currentAccessToken()?->id;
        $user->tokens()->when($currentId, fn ($q) => $q->where('id', '!=', $currentId))->delete();

        $this->audit->log('auth.password_changed', 'user', $user->id, [], [], $user);

        return ApiResponse::success(null, __('messages.auth.password_changed'));
    }
}

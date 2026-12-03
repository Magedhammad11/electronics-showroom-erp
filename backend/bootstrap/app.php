<?php

use App\Http\Middleware\EnsurePermission;
use App\Http\Middleware\EnsureUserIsActive;
use App\Http\Middleware\Idempotency;
use App\Http\Middleware\SetLocale;
use App\Support\ApiResponse;
use Illuminate\Auth\AuthenticationException;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpKernel\Exception\AccessDeniedHttpException;
use Symfony\Component\HttpKernel\Exception\HttpExceptionInterface;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;
use Symfony\Component\HttpKernel\Exception\TooManyRequestsHttpException;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    // Channel auth for mobile/web clients uses the Sanctum bearer token: POST /api/broadcasting/auth
    ->withBroadcasting(
        __DIR__.'/../routes/channels.php',
        ['prefix' => 'api', 'middleware' => ['api', 'auth:sanctum', 'active']],
    )
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->alias([
            'permission' => EnsurePermission::class,
            'active' => EnsureUserIsActive::class,
            'idempotent' => Idempotency::class,
        ]);
        $middleware->api(prepend: [SetLocale::class]);
        $middleware->throttleApi('api');
        // Behind Nginx on the VPS: trust the local reverse proxy for client IPs / HTTPS.
        $middleware->trustProxies(at: ['127.0.0.1', '::1']);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $isApi = fn (Request $request) => $request->is('api/*') || $request->expectsJson();

        $exceptions->shouldRenderJsonWhen($isApi);

        $exceptions->render(function (ValidationException $e, Request $request) use ($isApi) {
            return $isApi($request)
                ? ApiResponse::error(__('messages.errors.validation'), 'VALIDATION_ERROR', 422, $e->errors())
                : null;
        });

        $exceptions->render(function (AuthenticationException $e, Request $request) use ($isApi) {
            return $isApi($request) ? ApiResponse::error(__('messages.errors.unauthenticated'), 'UNAUTHENTICATED', 401) : null;
        });

        $exceptions->render(function (AccessDeniedHttpException $e, Request $request) use ($isApi) {
            return $isApi($request) ? ApiResponse::error(__('messages.errors.forbidden'), 'FORBIDDEN', 403) : null;
        });

        $exceptions->render(function (NotFoundHttpException $e, Request $request) use ($isApi) {
            return $isApi($request) ? ApiResponse::error(__('messages.errors.not_found'), 'NOT_FOUND', 404) : null;
        });

        $exceptions->render(function (TooManyRequestsHttpException $e, Request $request) use ($isApi) {
            if (! $isApi($request)) {
                return null;
            }

            return ApiResponse::error(__('messages.errors.too_many_requests'), 'TOO_MANY_REQUESTS', 429)
                ->withHeaders($e->getHeaders());
        });

        $exceptions->render(function (Throwable $e, Request $request) use ($isApi) {
            if (! $isApi($request)) {
                return null;
            }

            if ($e instanceof HttpExceptionInterface) {
                if ($e->getStatusCode() === 403 && $request->is('api/broadcasting/*')) {
                    return null;
                }

                return ApiResponse::error($e->getMessage() ?: __('messages.errors.http'), 'HTTP_'.$e->getStatusCode(), $e->getStatusCode())
                    ->withHeaders($e->getHeaders());
            }

            $response = ApiResponse::error(__('messages.errors.server_error'), 'SERVER_ERROR', 500);
            if (config('app.debug')) {
                $response->setData($response->getData(true) + ['debug' => $e->getMessage()]);
            }

            return $response;
        });
    })->create();

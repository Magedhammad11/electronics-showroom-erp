<?php

namespace App\Http\Middleware;

use App\Models\IdempotencyKey;
use App\Support\ApiResponse;
use Closure;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Idempotency-Key support for sensitive POST endpoints.
 *
 *  - `idempotent`          header optional (recommended)
 *  - `idempotent:required` header mandatory (428 if missing)
 *
 * The key row is inserted BEFORE the action runs; the unique (user_id, key) index makes a
 * concurrent duplicate fail fast with 409 instead of executing twice. A finished request with
 * the same key and payload gets the stored response replayed. Error responses free the key so the
 * client can retry.
 */
class Idempotency
{
    public const HEADER = 'Idempotency-Key';

    public function handle(Request $request, Closure $next, ?string $mode = null): Response
    {
        $key = trim((string) $request->header(self::HEADER));
        $user = $request->user();

        if ($key === '' || ! $user) {
            if ($mode === 'required') {
                return ApiResponse::error(__('messages.idempotency.required'), 'IDEMPOTENCY_KEY_REQUIRED', 428);
            }

            return $next($request);
        }

        if (strlen($key) > 100) {
            return ApiResponse::error(__('messages.idempotency.invalid'), 'VALIDATION_ERROR', 422);
        }

        $hash = $this->fingerprint($request);

        try {
            $record = IdempotencyKey::create([
                'user_id' => $user->id,
                'key' => $key,
                'method' => $request->method(),
                'path' => $request->path(),
                'request_hash' => $hash,
            ]);
        } catch (UniqueConstraintViolationException) {
            return $this->replay($user->id, $key, $hash);
        }

        try {
            $response = $next($request);
        } catch (\Throwable $e) {
            $record->delete();
            throw $e;
        }

        // Failed requests (4xx/5xx) changed nothing (their transaction rolled back), so the key is
        // released and the client may retry after fixing the cause. Only successes are replayed.
        if ($response->getStatusCode() >= 400) {
            $record->delete();

            return $response;
        }

        $record->update([
            'status_code' => $response->getStatusCode(),
            'response_body' => $response->getContent(),
            'completed_at' => now(),
        ]);

        return $response;
    }

    private function replay(int $userId, string $key, string $hash): Response
    {
        $existing = IdempotencyKey::where('user_id', $userId)->where('key', $key)->first();

        if (! $existing) {
            return ApiResponse::error(__('messages.idempotency.in_progress'), 'IDEMPOTENCY_IN_PROGRESS', 409);
        }

        if (! hash_equals($existing->request_hash, $hash)) {
            return ApiResponse::error(__('messages.idempotency.key_reused'), 'IDEMPOTENCY_KEY_REUSED', 422);
        }

        if ($existing->completed_at === null) {
            return ApiResponse::error(__('messages.idempotency.in_progress'), 'IDEMPOTENCY_IN_PROGRESS', 409);
        }

        return response((string) $existing->response_body, $existing->status_code ?? 200, [
            'Content-Type' => 'application/json; charset=utf-8',
            'Idempotent-Replayed' => 'true',
        ]);
    }

    private function fingerprint(Request $request): string
    {
        $files = [];
        foreach ($request->allFiles() as $name => $file) {
            $files[$name] = is_array($file) ? count($file) : $file->getSize();
        }

        $payload = $request->except(array_keys($files));
        ksort($payload);

        return hash('sha256', implode('|', [
            $request->method(),
            $request->path(),
            json_encode($payload),
            json_encode($files),
        ]));
    }
}

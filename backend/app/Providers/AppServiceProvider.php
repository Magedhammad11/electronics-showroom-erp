<?php

namespace App\Providers;

use App\Models\User;
use App\Services\Push\FcmClient;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->singleton(FcmClient::class, fn () => new FcmClient(
            config('services.fcm.credentials'),
            config('services.fcm.project_id'),
        ));
    }

    public function boot(): void
    {
        // Super Admin passes every policy check (full control per the spec).
        Gate::before(fn (User $user) => $user->isSuperAdmin() ? true : null);

        RateLimiter::for('api', fn (Request $request) => Limit::perMinute((int) config('almas.rate_limit_per_minute', 120))
            ->by($request->user()?->id ?: $request->ip()));

        RateLimiter::for('login', fn (Request $request) => [
            Limit::perMinute(5)->by(mb_strtolower((string) $request->input('login')).'|'.$request->ip()),
            Limit::perMinute(20)->by($request->ip()),
        ]);

        Model::preventSilentlyDiscardingAttributes(! $this->app->isProduction());
    }
}

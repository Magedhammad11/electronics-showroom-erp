<?php

namespace App\Services;

use App\Models\Setting;
use App\Models\User;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;

class SettingsService
{
    private const CACHE_KEY = 'almas.settings';

    public const DEFAULTS = [
        'store_name' => 'ERP System',
        'store_phone' => '',
        'store_address' => '',
        'tax_number' => '',
        'delivery_proof_required' => false,
        'low_stock_alerts' => true,
    ];

    private const BOOLEANS = ['delivery_proof_required', 'low_stock_alerts'];

    public function __construct(private readonly AuditLogger $audit) {}

    /** @return array<string, mixed> */
    public function all(): array
    {
        return Cache::rememberForever(self::CACHE_KEY, function () {
            $stored = Setting::query()->pluck('value', 'key')->all();
            $values = [];
            foreach (self::DEFAULTS as $key => $default) {
                $values[$key] = array_key_exists($key, $stored) ? $this->cast($key, $stored[$key]) : $default;
            }

            return $values;
        });
    }

    public function get(string $key): mixed
    {
        return $this->all()[$key] ?? self::DEFAULTS[$key] ?? null;
    }

    /** @return array<string, mixed> */
    public function update(array $values, User $user): array
    {
        $old = $this->all();
        $values = array_intersect_key($values, self::DEFAULTS);

        DB::transaction(function () use ($values) {
            foreach ($values as $key => $value) {
                $stored = in_array($key, self::BOOLEANS, true) ? ($value ? '1' : '0') : (string) ($value ?? '');
                Setting::updateOrCreate(['key' => $key], ['value' => $stored]);
            }
        });

        Cache::forget(self::CACHE_KEY);
        $new = $this->all();
        $this->audit->log('settings.updated', 'settings', null, array_intersect_key($old, $values), array_intersect_key($new, $values), $user);

        return $new;
    }

    private function cast(string $key, ?string $value): mixed
    {
        return in_array($key, self::BOOLEANS, true) ? $value === '1' : ($value ?? '');
    }
}

<?php

namespace App\Models;

use App\Enums\Permission as PermissionName;
use App\Enums\RoleName;
use App\Enums\UserStatus;
use Database\Factories\UserFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Casts\Attribute;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Laravel\Sanctum\HasApiTokens;
use Laravel\Sanctum\PersonalAccessToken;

#[Fillable(['name', 'email', 'phone', 'password', 'role_id', 'status'])]
#[Hidden(['password', 'remember_token'])]
class User extends Authenticatable
{
    /** @use HasFactory<UserFactory> */
    use HasApiTokens, HasFactory, SoftDeletes;

    /** @var list<string>|null */
    private ?array $permissionCache = null;

    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'last_login_at' => 'datetime',
            'password' => 'hashed',
            'status' => UserStatus::class,
        ];
    }

    /** Emails are stored lower-case so login is case-insensitive. */
    protected function email(): Attribute
    {
        return Attribute::set(fn (?string $value) => $value === null ? null : mb_strtolower(trim($value)));
    }

    public function role(): BelongsTo
    {
        return $this->belongsTo(Role::class);
    }

    /** Revoke the token used for the current request (no-op for non-database tokens). */
    public function revokeCurrentToken(): void
    {
        $token = $this->currentAccessToken();
        if ($token instanceof PersonalAccessToken) {
            $token->delete();
        }
    }

    public function deviceTokens(): HasMany
    {
        return $this->hasMany(DeviceToken::class);
    }

    public function isSuperAdmin(): bool
    {
        return $this->role?->name === RoleName::SuperAdmin->value;
    }

    public function hasRole(RoleName $role): bool
    {
        return $this->role?->name === $role->value;
    }

    public function isActive(): bool
    {
        return $this->status === UserStatus::Active;
    }

    /** @return list<string> */
    public function permissionNames(): array
    {
        if ($this->permissionCache === null) {
            $this->permissionCache = match (true) {
                $this->isSuperAdmin() => array_column(PermissionName::cases(), 'value'),
                $this->role === null => [],
                $this->role->relationLoaded('permissions') => $this->role->permissions->pluck('name')->all(),
                default => $this->role->permissions()->pluck('name')->all(),
            };
        }

        return $this->permissionCache;
    }

    public function hasPermission(PermissionName|string $permission): bool
    {
        $name = $permission instanceof PermissionName ? $permission->value : $permission;

        return $this->isSuperAdmin() || in_array($name, $this->permissionNames(), true);
    }

    public function flushPermissionCache(): void
    {
        $this->permissionCache = null;
        $this->unsetRelation('role');
    }

    public function scopeActive(Builder $query): Builder
    {
        return $query->where('status', UserStatus::Active->value);
    }

    public function scopeWithRole(Builder $query, RoleName $role): Builder
    {
        return $query->whereHas('role', fn (Builder $q) => $q->where('name', $role->value));
    }

    /** Active users holding a permission through their role (super admins always included). */
    public function scopeWithPermission(Builder $query, PermissionName $permission): Builder
    {
        return $query->whereHas('role', function (Builder $q) use ($permission) {
            $q->where('name', RoleName::SuperAdmin->value)
                ->orWhereHas('permissions', fn (Builder $p) => $p->where('name', $permission->value));
        });
    }
}

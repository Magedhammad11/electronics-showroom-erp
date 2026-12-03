<?php

namespace App\Services;

use App\Enums\RoleName;
use App\Enums\UserStatus;
use App\Exceptions\BusinessException;
use App\Models\Role;
use App\Models\User;
use Illuminate\Support\Facades\DB;

class UserService
{
    /** Roles a non-super-admin (manager) may assign and manage. */
    private const MANAGEABLE_BY_MANAGER = [RoleName::Technician->value, RoleName::Delivery->value];

    public function __construct(private readonly AuditLogger $audit) {}

    public function create(array $data, User $actor): User
    {
        $role = Role::findOrFail($data['role_id']);
        $this->assertCanManageRole($actor, $role);

        $user = User::create($data);
        $this->audit->log('user.created', 'user', $user->id, [], $this->auditable($user), $actor);

        return $user->load('role');
    }

    public function update(User $user, array $data, User $actor): User
    {
        $this->assertCanManageRole($actor, $user->role);
        if (isset($data['role_id'])) {
            $this->assertCanManageRole($actor, Role::findOrFail($data['role_id']));
        }
        if ($user->id === $actor->id && (($data['status'] ?? null) === UserStatus::Inactive->value || (isset($data['role_id']) && (int) $data['role_id'] !== $user->role_id))) {
            throw new BusinessException(__('messages.users.cannot_change_self'), 'FORBIDDEN', 403);
        }

        if (empty($data['password'])) {
            unset($data['password']);
        }

        $old = $this->auditable($user);

        DB::transaction(function () use ($user, $data) {
            $user->update($data);
            // Role change, deactivation or password reset invalidates existing sessions.
            if ($user->wasChanged(['role_id', 'status', 'password'])) {
                $user->tokens()->delete();
            }
        });

        $this->audit->log('user.updated', 'user', $user->id, $old, $this->auditable($user) + ($user->wasChanged('password') ? ['password' => 'changed'] : []), $actor);
        $user->flushPermissionCache();

        return $user->load('role');
    }

    public function delete(User $user, User $actor): void
    {
        if ($user->id === $actor->id) {
            throw new BusinessException(__('messages.users.cannot_change_self'), 'FORBIDDEN', 403);
        }
        $this->assertCanManageRole($actor, $user->role);

        DB::transaction(function () use ($user) {
            $user->tokens()->delete();
            $user->deviceTokens()->delete();
            $user->forceFill(['status' => UserStatus::Inactive])->save();
            $user->delete();
        });

        $this->audit->log('user.deleted', 'user', $user->id, $this->auditable($user), [], $actor);
    }

    public function assertCanManageRole(User $actor, ?Role $role): void
    {
        if ($actor->isSuperAdmin()) {
            return;
        }

        if (! $role || ! in_array($role->name, self::MANAGEABLE_BY_MANAGER, true)) {
            throw new BusinessException(__('messages.users.cannot_manage_role'), 'FORBIDDEN', 403);
        }
    }

    private function auditable(User $user): array
    {
        return [
            'name' => $user->name,
            'email' => $user->email,
            'phone' => $user->phone,
            'role_id' => $user->role_id,
            'status' => $user->status?->value,
        ];
    }
}

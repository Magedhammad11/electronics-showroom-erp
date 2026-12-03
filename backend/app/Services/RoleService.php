<?php

namespace App\Services;

use App\Enums\RoleName;
use App\Exceptions\BusinessException;
use App\Models\Permission;
use App\Models\Role;
use App\Models\User;
use Illuminate\Support\Facades\DB;

class RoleService
{
    public function __construct(private readonly AuditLogger $audit) {}

    public function create(array $data, User $actor): Role
    {
        $role = DB::transaction(function () use ($data) {
            $role = Role::create([
                'name' => $data['name'],
                'label' => $data['label'],
                'description' => $data['description'] ?? null,
                'is_system' => false,
            ]);
            $role->permissions()->sync($this->permissionIds($data['permissions'] ?? []));

            return $role;
        });

        $this->audit->log('role.created', 'role', $role->id, [], ['name' => $role->name, 'permissions' => $data['permissions'] ?? []], $actor);

        return $role->load('permissions');
    }

    public function update(Role $role, array $data, User $actor): Role
    {
        if ($role->name === RoleName::SuperAdmin->value && array_key_exists('permissions', $data)) {
            throw new BusinessException(__('messages.roles.super_admin_locked'), 'FORBIDDEN', 403);
        }

        $old = ['label' => $role->label, 'permissions' => $role->permissions()->pluck('name')->all()];

        DB::transaction(function () use ($role, $data) {
            $role->update(array_intersect_key($data, array_flip(['label', 'description'])));
            if (array_key_exists('permissions', $data)) {
                $role->permissions()->sync($this->permissionIds($data['permissions']));
                // Sessions keep working; permission checks read the role on every request.
            }
        });

        $this->audit->log('role.updated', 'role', $role->id, $old, [
            'label' => $role->label,
            'permissions' => $role->permissions()->pluck('name')->all(),
        ], $actor);

        return $role->load('permissions');
    }

    public function delete(Role $role, User $actor): void
    {
        if ($role->is_system) {
            throw new BusinessException(__('messages.roles.system_role'), 'SYSTEM_ROLE', 409);
        }
        if (User::withTrashed()->where('role_id', $role->id)->exists()) {
            throw new BusinessException(__('messages.roles.in_use'), 'ROLE_IN_USE', 409);
        }

        $role->delete();
        $this->audit->log('role.deleted', 'role', $role->id, ['name' => $role->name], [], $actor);
    }

    /** @param list<string> $names */
    private function permissionIds(array $names): array
    {
        return Permission::query()->whereIn('name', $names)->pluck('id')->all();
    }
}

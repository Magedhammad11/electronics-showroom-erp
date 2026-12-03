<?php

namespace Database\Seeders;

use App\Enums\Permission as PermissionName;
use App\Enums\RoleName;
use App\Models\Permission;
use App\Models\Role;
use Illuminate\Database\Seeder;

/**
 * Safe to re-run on every deploy:
 *  - creates missing permissions and system roles;
 *  - a NEW role gets its default permissions;
 *  - an EXISTING role only receives permissions that were created in this run
 *    (customisations made by the Super Admin are never overwritten).
 */
class RolesAndPermissionsSeeder extends Seeder
{
    public function run(): void
    {
        $newPermissions = [];
        foreach (PermissionName::cases() as $case) {
            $permission = Permission::firstOrCreate(['name' => $case->value], ['group' => $case->group()]);
            if ($permission->wasRecentlyCreated) {
                $newPermissions[] = $case->value;
            }
        }

        foreach (RoleName::cases() as $roleName) {
            $role = Role::firstOrCreate(
                ['name' => $roleName->value],
                ['label' => $roleName->label(), 'is_system' => true],
            );

            $defaults = array_map(fn (PermissionName $p) => $p->value, PermissionName::defaultsFor($roleName));
            $grant = $role->wasRecentlyCreated ? $defaults : array_values(array_intersect($defaults, $newPermissions));

            if ($grant !== []) {
                $role->permissions()->syncWithoutDetaching(Permission::query()->whereIn('name', $grant)->pluck('id'));
            }
        }
    }
}

<?php

namespace Database\Seeders;

use App\Enums\RoleName;
use App\Enums\UserStatus;
use App\Models\Role;
use App\Models\User;
use Illuminate\Database\Seeder;

/** Creates the first Super Admin from SUPER_ADMIN_* environment variables (never hard-coded). */
class SuperAdminSeeder extends Seeder
{
    public function run(): void
    {
        $config = config('almas.super_admin');

        if (empty($config['email']) || empty($config['password'])) {
            $this->command?->warn('SUPER_ADMIN_EMAIL / SUPER_ADMIN_PASSWORD are not set — Super Admin not created.');

            return;
        }

        if (User::withTrashed()->where('email', mb_strtolower($config['email']))->exists()) {
            $this->command?->info('Super Admin already exists — skipped.');

            return;
        }

        User::create([
            'name' => $config['name'] ?: 'Super Admin',
            'email' => mb_strtolower($config['email']),
            'phone' => $config['phone'] ?: null,
            'password' => $config['password'],
            'role_id' => Role::where('name', RoleName::SuperAdmin->value)->value('id'),
            'status' => UserStatus::Active,
        ]);

        $this->command?->info("Super Admin created: {$config['email']} — remove SUPER_ADMIN_PASSWORD from .env now.");
    }
}

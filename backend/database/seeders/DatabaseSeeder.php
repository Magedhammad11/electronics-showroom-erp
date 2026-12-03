<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;

/**
 * Production seed: roles, permissions and the first Super Admin only.
 * No sample data — products, users and stock are entered through the app.
 */
class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $this->call([
            RolesAndPermissionsSeeder::class,
            SuperAdminSeeder::class,
        ]);
    }
}

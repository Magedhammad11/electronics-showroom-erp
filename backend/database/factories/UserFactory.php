<?php

namespace Database\Factories;

use App\Enums\RoleName;
use App\Enums\UserStatus;
use App\Models\Role;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;

/**
 * @extends Factory<User>
 */
class UserFactory extends Factory
{
    protected static ?string $password;

    public function definition(): array
    {
        return [
            'name' => fake()->name(),
            'email' => fake()->unique()->safeEmail(),
            'phone' => '01'.fake()->unique()->numerify('#########'),
            'email_verified_at' => now(),
            'password' => static::$password ??= Hash::make('password'),
            'remember_token' => Str::random(10),
            'role_id' => fn () => $this->roleId(RoleName::Technician),
            'status' => UserStatus::Active,
        ];
    }

    public function role(RoleName $role): static
    {
        return $this->state(fn () => ['role_id' => $this->roleId($role)]);
    }

    public function superAdmin(): static
    {
        return $this->role(RoleName::SuperAdmin);
    }

    public function manager(): static
    {
        return $this->role(RoleName::Manager);
    }

    public function technician(): static
    {
        return $this->role(RoleName::Technician);
    }

    public function delivery(): static
    {
        return $this->role(RoleName::Delivery);
    }

    public function inactive(): static
    {
        return $this->state(fn () => ['status' => UserStatus::Inactive]);
    }

    private function roleId(RoleName $role): int
    {
        return Role::query()->where('name', $role->value)->value('id')
            ?? Role::create(['name' => $role->value, 'label' => $role->label(), 'is_system' => true])->id;
    }
}

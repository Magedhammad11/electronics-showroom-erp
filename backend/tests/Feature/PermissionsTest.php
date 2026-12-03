<?php

namespace Tests\Feature;

use App\Enums\RoleName;
use App\Models\Role;
use Illuminate\Foundation\Testing\RefreshDatabase;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

/**
 * Role matrix: authorization is decided by the backend, not by hiding buttons in Flutter.
 */
class PermissionsTest extends TestCase
{
    use RefreshDatabase;

    public static function forbiddenMatrix(): array
    {
        return [
            'technician cannot create products' => [RoleName::Technician, 'POST', '/api/v1/products'],
            'technician cannot adjust stock' => [RoleName::Technician, 'POST', '/api/v1/inventory/{product}/adjust'],
            'technician cannot stock-in' => [RoleName::Technician, 'POST', '/api/v1/inventory/{product}/stock-in'],
            'technician cannot approve' => [RoleName::Technician, 'POST', '/api/v1/orders/{order}/approve'],
            'technician cannot sell (POS)' => [RoleName::Technician, 'POST', '/api/v1/pos/checkout'],
            'technician cannot see reports' => [RoleName::Technician, 'GET', '/api/v1/reports/summary'],
            'technician cannot see invoices' => [RoleName::Technician, 'GET', '/api/v1/invoices'],
            'technician cannot see inventory log' => [RoleName::Technician, 'GET', '/api/v1/inventory/transactions'],
            'delivery cannot list products' => [RoleName::Delivery, 'GET', '/api/v1/products'],
            'delivery cannot edit products' => [RoleName::Delivery, 'PUT', '/api/v1/products/{product}'],
            'delivery cannot create orders' => [RoleName::Delivery, 'POST', '/api/v1/orders'],
            'delivery cannot cancel orders' => [RoleName::Delivery, 'POST', '/api/v1/orders/{order}/cancel'],
            'delivery cannot manage users' => [RoleName::Delivery, 'GET', '/api/v1/users'],
            'manager cannot manage roles' => [RoleName::Manager, 'POST', '/api/v1/roles'],
            'manager cannot list permissions' => [RoleName::Manager, 'GET', '/api/v1/permissions'],
            'manager cannot read audit logs' => [RoleName::Manager, 'GET', '/api/v1/audit-logs'],
            'manager cannot create technician orders' => [RoleName::Manager, 'POST', '/api/v1/orders'],
            'manager cannot update delivery status' => [RoleName::Manager, 'POST', '/api/v1/orders/{order}/delivery-status'],
        ];
    }

    #[DataProvider('forbiddenMatrix')]
    public function test_forbidden_actions(RoleName $role, string $method, string $uri): void
    {
        $product = $this->product();
        $order = $this->createOrderAs($this->userWithRole(RoleName::Technician), [[$product, 1]]);
        $this->actingAsRole($role);

        $uri = str_replace(['{product}', '{order}'], [(string) $product->id, (string) $order->id], $uri);

        $this->json($method, $uri, [], ['Idempotency-Key' => 'k-'.uniqid()])
            ->assertStatus(403)
            ->assertJsonPath('code', 'FORBIDDEN');
    }

    public function test_super_admin_can_access_everything(): void
    {
        $this->actingAsRole(RoleName::SuperAdmin);

        foreach (['/api/v1/roles', '/api/v1/audit-logs', '/api/v1/users', '/api/v1/reports/summary', '/api/v1/products', '/api/v1/dashboard/manager'] as $uri) {
            $this->getJson($uri)->assertOk();
        }
    }

    public function test_manager_can_only_manage_technicians_and_delivery(): void
    {
        $this->actingAsRole(RoleName::Manager);
        $managerRole = Role::where('name', 'manager')->first();
        $technicianRole = Role::where('name', 'technician')->first();

        $this->postJson('/api/v1/users', [
            'name' => 'Another manager', 'email' => 'm2@almas.test', 'password' => 'Secret123', 'role_id' => $managerRole->id,
        ])->assertStatus(403);

        $this->postJson('/api/v1/users', [
            'name' => 'New technician', 'email' => 't2@almas.test', 'phone' => '01111111111', 'password' => 'Secret123', 'role_id' => $technicianRole->id,
        ])->assertCreated()->assertJsonPath('data.role.name', 'technician');

        $admin = $this->userWithRole(RoleName::SuperAdmin);
        $this->getJson("/api/v1/users/{$admin->id}")->assertStatus(403);
        $this->deleteJson("/api/v1/users/{$admin->id}")->assertStatus(403);
    }

    public function test_manager_lists_only_the_roles_they_can_assign(): void
    {
        $this->actingAsRole(RoleName::Manager);

        $names = collect($this->getJson('/api/v1/roles')->assertOk()->json('data'))->pluck('name')->all();
        $this->assertEqualsCanonicalizing(['technician', 'delivery'], $names);

        $this->actingAsRole(RoleName::Technician);
        $this->getJson('/api/v1/roles')->assertStatus(403);
    }

    public function test_deactivating_a_user_revokes_their_tokens(): void
    {
        $this->actingAsRole(RoleName::Manager);
        $tech = $this->userWithRole(RoleName::Technician);
        $tech->createToken('phone');

        $this->putJson("/api/v1/users/{$tech->id}", ['status' => 'inactive'])->assertOk();

        $this->assertSame(0, $tech->tokens()->count());
    }

    public function test_super_admin_can_change_role_permissions_and_they_apply(): void
    {
        $this->actingAsRole(RoleName::SuperAdmin);
        $role = Role::where('name', 'technician')->first();

        $this->putJson("/api/v1/roles/{$role->id}", ['permissions' => ['products.view', 'categories.view']])
            ->assertOk()->assertJsonCount(2, 'data.permissions');

        $tech = $this->actingAsRole(RoleName::Technician);
        $this->postIdempotent('/api/v1/orders', [])->assertStatus(403);
        $this->assertFalse($tech->fresh()->load('role')->hasPermission('orders.create'));
    }

    public function test_system_roles_cannot_be_deleted(): void
    {
        $this->actingAsRole(RoleName::SuperAdmin);
        $role = Role::where('name', 'delivery')->first();

        $this->deleteJson("/api/v1/roles/{$role->id}")->assertStatus(409)->assertJsonPath('code', 'SYSTEM_ROLE');
    }
}

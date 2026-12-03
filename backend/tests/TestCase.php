<?php

namespace Tests;

use App\Enums\RoleName;
use App\Models\Inventory;
use App\Models\Order;
use App\Models\Product;
use App\Models\User;
use Database\Seeders\RolesAndPermissionsSeeder;
use Illuminate\Foundation\Testing\TestCase as BaseTestCase;
use Illuminate\Support\Str;
use Illuminate\Testing\TestResponse;
use Laravel\Sanctum\Sanctum;

abstract class TestCase extends BaseTestCase
{
    /** Seed roles & permissions for every test that uses the database. */
    protected bool $seedRoles = true;

    protected function setUpTraits(): array
    {
        $uses = parent::setUpTraits();

        if ($this->seedRoles && method_exists($this, 'refreshDatabase')) {
            $this->seed(RolesAndPermissionsSeeder::class);
        }

        return $uses;
    }

    protected function userWithRole(RoleName $role, array $attributes = []): User
    {
        return User::factory()->role($role)->create($attributes)->load('role');
    }

    protected function actingAsRole(RoleName $role, array $attributes = []): User
    {
        $user = $this->userWithRole($role, $attributes);
        Sanctum::actingAs($user);

        return $user;
    }

    protected function product(int $available = 10, array $attributes = []): Product
    {
        return Product::factory()->withStock($available)->create($attributes);
    }

    protected function inventoryOf(Product $product): Inventory
    {
        return Inventory::query()->where('product_id', $product->id)->firstOrFail();
    }

    /** Valid order payload for the given [product, qty] pairs. */
    protected function orderPayload(array $lines): array
    {
        return [
            'customer_name' => 'محمد أحمد',
            'customer_phone' => '01012345678',
            'governorate' => 'القاهرة',
            'city' => 'مدينة نصر',
            'area' => 'الحي السابع',
            'address' => 'شارع عباس العقاد، عمارة 5',
            'latitude' => 30.0561,
            'longitude' => 31.3301,
            'work_description' => 'تركيب تكييف',
            'items' => array_map(fn ($l) => ['product_id' => $l[0]->id, 'quantity' => $l[1]], $lines),
        ];
    }

    protected function postIdempotent(string $uri, array $data = [], ?string $key = null): TestResponse
    {
        return $this->postJson($uri, $data, ['Idempotency-Key' => $key ?? (string) Str::uuid()]);
    }

    /** Create an order through the API as the given technician. */
    protected function createOrderAs(User $technician, array $lines): Order
    {
        Sanctum::actingAs($technician);
        $response = $this->postIdempotent('/api/v1/orders', $this->orderPayload($lines))->assertCreated();

        return Order::findOrFail($response->json('data.id'));
    }

    /** Drive an order through the workflow up to (and including) the given status. */
    protected function advanceOrder(Order $order, string $until, User $manager, ?User $delivery = null): Order
    {
        $steps = [
            'approved' => fn () => [$manager, 'approve', []],
            'preparing' => fn () => [$manager, 'prepare', []],
            'ready_for_pickup' => fn () => [$manager, 'ready', []],
            'assigned' => fn () => [$manager, 'assign-delivery', ['delivery_id' => $delivery->id]],
            'received' => fn () => [$delivery, 'delivery-status', ['status' => 'received']],
            'out_for_delivery' => fn () => [$delivery, 'delivery-status', ['status' => 'out_for_delivery']],
            'arrived' => fn () => [$delivery, 'delivery-status', ['status' => 'arrived']],
            'delivered' => fn () => [$delivery, 'confirm-delivery', ['recipient_name' => 'العميل']],
        ];

        // Continue from the order's current status.
        $current = $order->fresh()->status->value;
        $sequence = array_keys($steps);
        $startAt = $current === 'pending_approval' ? 0 : array_search($current, $sequence, true) + 1;

        foreach (array_slice($steps, $startAt, null, true) as $status => $step) {
            [$actor, $action, $payload] = $step();
            Sanctum::actingAs($actor);
            $this->postJson("/api/v1/orders/{$order->id}/{$action}", $payload)->assertOk();
            if ($status === $until) {
                break;
            }
        }

        return $order->fresh();
    }
}

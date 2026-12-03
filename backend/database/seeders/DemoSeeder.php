<?php

namespace Database\Seeders;

use App\Enums\RoleName;
use App\Enums\UserStatus;
use App\Models\Category;
use App\Models\Product;
use App\Models\Role;
use App\Models\User;
use App\Services\ProductService;
use Illuminate\Database\Seeder;
use RuntimeException;

/**
 * LOCAL DEVELOPMENT ONLY — refuses to run in production.
 *   php artisan db:seed --class=DemoSeeder
 * Creates one account per role (password from DEMO_PASSWORD, default "Almas@2026")
 * plus a few categories/products so the apps can be tried end-to-end.
 */
class DemoSeeder extends Seeder
{
    public function run(ProductService $products): void
    {
        if (app()->isProduction()) {
            throw new RuntimeException('DemoSeeder must never run in production.');
        }

        $this->call(RolesAndPermissionsSeeder::class);
        $password = env('DEMO_PASSWORD', 'Almas@2026');

        $accounts = [
            [RoleName::SuperAdmin, 'Super Admin', 'admin@almas.local', '01000000001'],
            [RoleName::Manager, 'مدير المعرض', 'manager@almas.local', '01000000002'],
            [RoleName::Technician, 'فني - أحمد', 'tech@almas.local', '01000000003'],
            [RoleName::Delivery, 'مندوب - محمود', 'delivery@almas.local', '01000000004'],
        ];

        $users = [];
        foreach ($accounts as [$role, $name, $email, $phone]) {
            $users[$role->value] = User::firstOrCreate(['email' => $email], [
                'name' => $name,
                'phone' => $phone,
                'password' => $password,
                'role_id' => Role::where('name', $role->value)->value('id'),
                'status' => UserStatus::Active,
            ]);
        }

        $catalog = [
            'ثلاجات' => [['ثلاجة 18 قدم نوفروست', 'FR-018', 21000, 25000, 8], ['ثلاجة 14 قدم', 'FR-014', 15500, 18500, 5]],
            'تكييفات' => [['تكييف 1.5 حصان بارد/ساخن', 'AC-15', 19000, 23500, 6], ['تكييف 3 حصان', 'AC-30', 33000, 39000, 2]],
            'غسالات' => [['غسالة أتوماتيك 8 كيلو', 'WM-08', 12500, 15000, 10]],
            'شاشات' => [['شاشة 55 بوصة 4K', 'TV-55', 16000, 19999, 4]],
        ];

        foreach ($catalog as $categoryName => $items) {
            $category = Category::firstOrCreate(['name' => $categoryName], ['status' => 'active']);
            foreach ($items as [$name, $code, $purchase, $selling, $qty]) {
                if (Product::withTrashed()->where('code', $code)->exists()) {
                    continue;
                }
                $products->create([
                    'category_id' => $category->id,
                    'name' => $name,
                    'code' => $code,
                    'sku' => 'SKU-'.$code,
                    'barcode' => '622'.str_pad((string) crc32($code), 10, '0', STR_PAD_LEFT),
                    'purchase_price' => $purchase,
                    'selling_price' => $selling,
                    'minimum_stock' => 2,
                    'status' => 'active',
                    'initial_quantity' => $qty,
                ], $users[RoleName::Manager->value]);
            }
        }

        $this->command?->info("Demo accounts ready (password: {$password}): admin@, manager@, tech@, delivery@almas.local");
    }
}

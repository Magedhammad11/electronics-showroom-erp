<?php

use App\Http\Controllers\Api\V1\AuditLogController;
use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\CategoryController;
use App\Http\Controllers\Api\V1\DashboardController;
use App\Http\Controllers\Api\V1\DeviceTokenController;
use App\Http\Controllers\Api\V1\InventoryController;
use App\Http\Controllers\Api\V1\InvoiceController;
use App\Http\Controllers\Api\V1\NotificationController;
use App\Http\Controllers\Api\V1\OrderController;
use App\Http\Controllers\Api\V1\OrderWorkflowController;
use App\Http\Controllers\Api\V1\PosController;
use App\Http\Controllers\Api\V1\ProductController;
use App\Http\Controllers\Api\V1\ReportController;
use App\Http\Controllers\Api\V1\RoleController;
use App\Http\Controllers\Api\V1\SettingController;
use App\Http\Controllers\Api\V1\UserController;
use App\Support\ApiResponse;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Route;

/*
| ALMAS REST API v1 — contract: docs/API.md
| Every sensitive rule is enforced here (permission middleware) and in the services.
*/

Route::prefix('v1')->group(function () {

    Route::get('health', function () {
        DB::select('SELECT 1');

        return ApiResponse::success(['status' => 'ok', 'time' => now()->toJSON()]);
    });

    Route::post('auth/login', [AuthController::class, 'login'])->middleware('throttle:login');

    // White-label branding shown before sign-in (store name only — nothing sensitive).
    Route::get('settings/public', [SettingController::class, 'publicInfo']);

    // Private delivery-proof files, reachable only through temporary signed URLs.
    Route::get('orders/{order}/files/{type}', [OrderController::class, 'proof'])
        ->whereIn('type', ['proof', 'signature'])
        ->middleware('signed')
        ->name('orders.proof');

    Route::middleware(['auth:sanctum', 'active'])->group(function () {

        // Auth
        Route::get('auth/me', [AuthController::class, 'me']);
        Route::post('auth/logout', [AuthController::class, 'logout']);
        Route::put('auth/password', [AuthController::class, 'changePassword']);
        Route::post('auth/device-tokens', [DeviceTokenController::class, 'store']);
        Route::delete('auth/device-tokens', [DeviceTokenController::class, 'destroy']);

        // Dashboards
        Route::get('dashboard/manager', [DashboardController::class, 'manager'])->middleware('permission:dashboard.manager');
        Route::get('dashboard/technician', [DashboardController::class, 'technician'])->middleware('permission:orders.create');
        Route::get('dashboard/delivery', [DashboardController::class, 'delivery'])->middleware('permission:orders.deliver');

        // Users
        Route::get('users/delivery-reps', [UserController::class, 'deliveryReps'])->middleware('permission:orders.assign_delivery');
        Route::middleware('permission:users.manage')->group(function () {
            Route::get('users', [UserController::class, 'index']);
            Route::post('users', [UserController::class, 'store']);
            Route::get('users/{user}', [UserController::class, 'show']);
            Route::put('users/{user}', [UserController::class, 'update']);
            Route::delete('users/{user}', [UserController::class, 'destroy']);
        });

        // Roles & permissions (super admin). Managers may list the roles they can assign to users.
        Route::get('roles', [RoleController::class, 'index'])->middleware('permission:roles.manage|users.manage');
        Route::middleware('permission:roles.manage')->group(function () {
            Route::post('roles', [RoleController::class, 'store']);
            Route::put('roles/{role}', [RoleController::class, 'update']);
            Route::delete('roles/{role}', [RoleController::class, 'destroy']);
            Route::get('permissions', [RoleController::class, 'permissions']);
        });

        // Categories
        Route::get('categories', [CategoryController::class, 'index'])->middleware('permission:categories.view');
        Route::get('categories/{category}', [CategoryController::class, 'show'])->middleware('permission:categories.view');
        Route::middleware('permission:categories.manage')->group(function () {
            Route::post('categories', [CategoryController::class, 'store']);
            Route::put('categories/{category}', [CategoryController::class, 'update']);
            Route::post('categories/{category}/image', [CategoryController::class, 'uploadImage']);
            Route::delete('categories/{category}', [CategoryController::class, 'destroy']);
        });

        // Products
        Route::get('products', [ProductController::class, 'index'])->middleware('permission:products.view');
        Route::get('products/lookup', [ProductController::class, 'lookup'])->middleware('permission:products.view');
        Route::get('products/{product}', [ProductController::class, 'show'])->middleware('permission:products.view');
        Route::middleware('permission:products.manage')->group(function () {
            Route::post('products', [ProductController::class, 'store']);
            Route::put('products/{product}', [ProductController::class, 'update']);
            Route::post('products/{product}/image', [ProductController::class, 'uploadImage']);
            Route::delete('products/{product}', [ProductController::class, 'destroy']);
        });

        // Inventory
        Route::get('inventory/transactions', [InventoryController::class, 'transactions'])->middleware('permission:inventory.view');
        Route::post('inventory/{product}/stock-in', [InventoryController::class, 'stockIn'])->middleware(['permission:inventory.manage', 'idempotent']);
        Route::post('inventory/{product}/adjust', [InventoryController::class, 'adjust'])->middleware(['permission:inventory.adjust', 'idempotent']);

        // Orders
        Route::get('orders', [OrderController::class, 'index']);
        Route::post('orders', [OrderController::class, 'store'])->middleware(['permission:orders.create', 'idempotent:required']);
        Route::get('orders/{order}', [OrderController::class, 'show']);
        // Permission is checked first, then the Idempotency-Key is claimed.
        Route::prefix('orders/{order}')->controller(OrderWorkflowController::class)->group(function () {
            Route::post('approve', 'approve')->middleware(['permission:orders.approve', 'idempotent']);
            Route::post('reject', 'reject')->middleware(['permission:orders.approve', 'idempotent']);
            Route::post('prepare', 'prepare')->middleware(['permission:orders.process', 'idempotent']);
            Route::post('ready', 'ready')->middleware(['permission:orders.process', 'idempotent']);
            Route::post('assign-delivery', 'assignDelivery')->middleware(['permission:orders.assign_delivery', 'idempotent']);
            Route::post('delivery-status', 'deliveryStatus')->middleware(['permission:orders.deliver', 'idempotent']);
            Route::post('confirm-delivery', 'confirmDelivery')->middleware(['permission:orders.deliver', 'idempotent']);
            Route::post('cancel', 'cancel')->middleware(['permission:orders.cancel', 'idempotent']);
            Route::post('invoice', 'createInvoice')->middleware(['permission:invoices.create', 'idempotent']);
        });

        // POS
        Route::post('pos/checkout', [PosController::class, 'checkout'])->middleware(['permission:pos.sell', 'idempotent:required']);

        // Invoices
        Route::middleware('permission:invoices.view')->group(function () {
            Route::get('invoices', [InvoiceController::class, 'index']);
            Route::get('invoices/{invoice}', [InvoiceController::class, 'show']);
            Route::post('invoices/{invoice}/printed', [InvoiceController::class, 'printed']);
            Route::get('invoices/{invoice}/history', [InvoiceController::class, 'history']);
        });
        Route::post('invoices/{invoice}/cancel', [InvoiceController::class, 'cancel'])->middleware(['permission:invoices.cancel', 'idempotent']);

        // Notifications (own only)
        Route::get('notifications', [NotificationController::class, 'index']);
        Route::get('notifications/unread-count', [NotificationController::class, 'unreadCount']);
        Route::post('notifications/read-all', [NotificationController::class, 'markAllRead']);
        Route::post('notifications/{id}/read', [NotificationController::class, 'markRead'])->whereNumber('id');

        // Reports
        Route::prefix('reports')->middleware('permission:reports.view')->controller(ReportController::class)->group(function () {
            Route::get('summary', 'summary');
            Route::get('sales', 'sales');
            Route::get('best-selling', 'bestSelling');
            Route::get('low-stock', 'lowStock');
            Route::get('inventory-movement', 'inventoryMovement');
            Route::get('technicians', 'technicians');
            Route::get('delivery', 'delivery');
            Route::get('{type}/export', 'export');
        });

        // Settings
        Route::get('settings', [SettingController::class, 'index']);
        Route::put('settings', [SettingController::class, 'update'])->middleware('permission:settings.manage');

        // Audit logs
        Route::get('audit-logs', [AuditLogController::class, 'index'])->middleware('permission:audit.view');
    });
});

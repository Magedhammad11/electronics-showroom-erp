<?php

namespace App\Enums;

/**
 * Every permission the backend checks. Default role grants live in defaultsFor().
 * The seeder syncs these into the `permissions` table.
 */
enum Permission: string
{
    case UsersManage = 'users.manage';
    case RolesManage = 'roles.manage';
    case SettingsManage = 'settings.manage';
    case AuditView = 'audit.view';
    case DashboardManager = 'dashboard.manager';

    case CategoriesView = 'categories.view';
    case CategoriesManage = 'categories.manage';
    case ProductsView = 'products.view';
    case ProductsManage = 'products.manage';

    case InventoryView = 'inventory.view';
    case InventoryManage = 'inventory.manage';
    case InventoryAdjust = 'inventory.adjust';

    case OrdersCreate = 'orders.create';
    case OrdersViewAll = 'orders.view_all';
    case OrdersApprove = 'orders.approve';
    case OrdersProcess = 'orders.process';
    case OrdersAssignDelivery = 'orders.assign_delivery';
    case OrdersCancel = 'orders.cancel';
    case OrdersDeliver = 'orders.deliver';

    case PosSell = 'pos.sell';
    case PosDiscount = 'pos.discount';

    case InvoicesView = 'invoices.view';
    case InvoicesCreate = 'invoices.create';
    case InvoicesCancel = 'invoices.cancel';

    case ReportsView = 'reports.view';

    public function group(): string
    {
        return explode('.', $this->value)[0];
    }

    /** @return list<Permission> */
    public static function defaultsFor(RoleName $role): array
    {
        return match ($role) {
            RoleName::SuperAdmin => self::cases(),
            RoleName::Manager => array_values(array_filter(
                self::cases(),
                fn (self $p) => ! in_array($p, [self::RolesManage, self::AuditView, self::OrdersCreate, self::OrdersDeliver], true),
            )),
            RoleName::Technician => [self::CategoriesView, self::ProductsView, self::OrdersCreate],
            RoleName::Delivery => [self::OrdersDeliver],
        };
    }
}

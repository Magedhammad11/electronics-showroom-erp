<?php

namespace App\Enums;

enum RoleName: string
{
    case SuperAdmin = 'super_admin';
    case Manager = 'manager';
    case Technician = 'technician';
    case Delivery = 'delivery';

    public function label(): string
    {
        return match ($this) {
            self::SuperAdmin => 'Super Admin',
            self::Manager => 'Manager',
            self::Technician => 'Technician',
            self::Delivery => 'Delivery Representative',
        };
    }
}

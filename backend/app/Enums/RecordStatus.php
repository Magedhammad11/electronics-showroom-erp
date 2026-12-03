<?php

namespace App\Enums;

/** Status of catalog records (categories, products). */
enum RecordStatus: string
{
    case Active = 'active';
    case Inactive = 'inactive';
}

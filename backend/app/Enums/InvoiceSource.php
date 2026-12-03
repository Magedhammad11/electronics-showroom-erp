<?php

namespace App\Enums;

enum InvoiceSource: string
{
    /** Direct showroom sale: stock is deducted when the invoice is created. */
    case Pos = 'pos';
    /** Invoice for a delivered technician order: stock was already deducted on delivery. */
    case Order = 'order';
}

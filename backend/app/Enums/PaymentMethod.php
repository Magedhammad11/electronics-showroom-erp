<?php

namespace App\Enums;

/**
 * Recorded payment method only. InstaPay is a label on the invoice:
 * there is no payment gateway, API call or bank transaction anywhere in the system.
 */
enum PaymentMethod: string
{
    case Cash = 'cash';
    case InstaPay = 'instapay';
}

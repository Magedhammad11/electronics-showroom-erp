<?php

namespace App\Enums;

enum OrderAction: string
{
    case Approve = 'approve';
    case Reject = 'reject';
    case Prepare = 'prepare';
    case Ready = 'ready';
    case AssignDelivery = 'assign_delivery';
    case MarkReceived = 'mark_received';
    case MarkOutForDelivery = 'mark_out_for_delivery';
    case MarkArrived = 'mark_arrived';
    case ConfirmDelivery = 'confirm_delivery';
    case Cancel = 'cancel';
    case CreateInvoice = 'create_invoice';
}

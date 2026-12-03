<?php

return [
    'ok' => 'OK',
    'created' => 'Created successfully',
    'updated' => 'Updated successfully',
    'deleted' => 'Deleted successfully',

    'auth' => [
        'invalid_credentials' => 'The login details are incorrect.',
        'inactive' => 'This account is disabled. Please contact the administrator.',
        'logged_in' => 'Signed in successfully',
        'logged_out' => 'Signed out successfully',
        'password_changed' => 'Password changed. Other devices were signed out.',
    ],

    'errors' => [
        'unauthenticated' => 'Please sign in to continue.',
        'forbidden' => 'You do not have permission to perform this action.',
        'not_found' => 'The requested record was not found.',
        'validation' => 'Some fields are invalid.',
        'too_many_requests' => 'Too many requests. Please try again shortly.',
        'server_error' => 'An unexpected error occurred. Please try again.',
        'http' => 'Request failed.',
    ],

    'idempotency' => [
        'required' => 'The Idempotency-Key header is required for this operation.',
        'invalid' => 'The Idempotency-Key header is invalid.',
        'in_progress' => 'The same request is still being processed.',
        'key_reused' => 'This Idempotency-Key was already used with different data.',
    ],

    'inventory' => [
        'insufficient_title' => 'Insufficient stock for one or more products.',
        'insufficient' => ':name: requested :requested, available :available.',
        'invalid_quantity' => 'Quantity must be at least 1.',
        'adjust_no_change' => 'The new quantity equals the current quantity.',
        'initial_stock' => 'Initial stock',
        'stock_added' => 'Stock added',
        'adjusted' => 'Stock adjusted',
    ],

    'orders' => [
        'created' => 'Order sent to the manager for approval.',
        'moved_to' => 'Order status: :status',
        'invalid_transition' => 'The order cannot move from ":from" to ":to".',
        'product_unavailable' => 'Product #:id is not available.',
        'already_reserved' => 'Stock is already reserved for this order.',
        'invalid_delivery_user' => 'The selected user is not an active delivery representative.',
        'delivery_proof_required' => 'A delivery photo or customer signature is required.',
        'stock_state_invalid' => 'The stock state of this order does not allow this operation.',
        'not_assigned_to_you' => 'This order is not assigned to you.',
    ],

    'status' => [
        'pending_approval' => 'Pending approval',
        'approved' => 'Approved',
        'rejected' => 'Rejected',
        'preparing' => 'Preparing',
        'ready_for_pickup' => 'Ready for pickup',
        'assigned' => 'Assigned',
        'received' => 'Received',
        'out_for_delivery' => 'Out for delivery',
        'arrived' => 'Arrived',
        'delivered' => 'Delivered',
        'cancelled' => 'Cancelled',
    ],

    'products' => [
        'has_reservations' => 'This product has reserved quantities and cannot be deleted.',
        'not_found_by_code' => 'No product matches this code.',
    ],

    'categories' => [
        'has_products' => 'This category contains products and cannot be deleted.',
    ],

    'users' => [
        'cannot_change_self' => 'You cannot deactivate, delete or change the role of your own account.',
        'cannot_manage_role' => 'You can only manage technicians and delivery representatives.',
    ],

    'roles' => [
        'super_admin_locked' => 'Super Admin permissions cannot be changed.',
        'system_role' => 'System roles cannot be deleted.',
        'in_use' => 'This role is assigned to users.',
    ],

    'pos' => [
        'completed' => 'Sale completed',
        'discount_not_allowed' => 'You are not allowed to apply discounts.',
        'discount_exceeds' => 'The discount cannot exceed the subtotal.',
    ],

    'invoices' => [
        'created' => 'Invoice created',
        'cancelled' => 'Invoice cancelled',
        'order_not_delivered' => 'An invoice can only be issued for a delivered order.',
        'order_already_invoiced' => 'This order already has an invoice.',
        'already_cancelled' => 'This invoice is already cancelled.',
    ],

    'notifications' => [
        'low_stock' => ['title' => 'Low stock', 'body' => ':name (:code) — only :available left.'],
        'order_created' => ['title' => 'New order', 'body' => 'New order :number from :technician for :customer.'],
        'order_approved' => ['title' => 'Order approved', 'body' => 'Order :number was approved.'],
        'order_rejected' => ['title' => 'Order rejected', 'body' => 'Order :number was rejected: :reason'],
        'order_preparing' => ['title' => 'Order preparing', 'body' => 'Order :number is being prepared.'],
        'order_ready_for_pickup' => ['title' => 'Order ready', 'body' => 'Order :number is ready for pickup at the showroom.'],
        'order_assigned' => ['title' => 'Delivery assigned', 'body' => 'Order :number was assigned to you for delivery to :customer.'],
        'order_received' => ['title' => 'Order picked up', 'body' => 'Order :number was picked up by :delivery.'],
        'order_out_for_delivery' => ['title' => 'Out for delivery', 'body' => 'Order :number is on its way with :delivery.'],
        'order_arrived' => ['title' => 'Arrived', 'body' => 'The representative arrived at the customer for order :number.'],
        'order_delivered' => ['title' => 'Order delivered', 'body' => 'Order :number was delivered to :customer.'],
        'order_cancelled' => ['title' => 'Order cancelled', 'body' => 'Order :number was cancelled: :reason'],
    ],
];

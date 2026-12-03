<?php

return [
    'ok' => 'تم',
    'created' => 'تم الإنشاء بنجاح',
    'updated' => 'تم التحديث بنجاح',
    'deleted' => 'تم الحذف بنجاح',

    'auth' => [
        'invalid_credentials' => 'بيانات الدخول غير صحيحة.',
        'inactive' => 'هذا الحساب معطّل. برجاء التواصل مع المسؤول.',
        'logged_in' => 'تم تسجيل الدخول بنجاح',
        'logged_out' => 'تم تسجيل الخروج بنجاح',
        'password_changed' => 'تم تغيير كلمة المرور وتسجيل الخروج من الأجهزة الأخرى.',
    ],

    'errors' => [
        'unauthenticated' => 'برجاء تسجيل الدخول للمتابعة.',
        'forbidden' => 'ليست لديك صلاحية لتنفيذ هذا الإجراء.',
        'not_found' => 'السجل المطلوب غير موجود.',
        'validation' => 'بعض الحقول غير صحيحة.',
        'too_many_requests' => 'عدد كبير من الطلبات. حاول مرة أخرى بعد قليل.',
        'server_error' => 'حدث خطأ غير متوقع. حاول مرة أخرى.',
        'http' => 'فشل الطلب.',
    ],

    'idempotency' => [
        'required' => 'هذه العملية تتطلب الهيدر Idempotency-Key.',
        'invalid' => 'قيمة Idempotency-Key غير صالحة.',
        'in_progress' => 'نفس الطلب ما زال قيد التنفيذ.',
        'key_reused' => 'تم استخدام Idempotency-Key مسبقاً مع بيانات مختلفة.',
    ],

    'inventory' => [
        'insufficient_title' => 'الكمية المتاحة غير كافية لمنتج أو أكثر.',
        'insufficient' => ':name: المطلوب :requested والمتاح :available.',
        'invalid_quantity' => 'يجب أن تكون الكمية 1 على الأقل.',
        'adjust_no_change' => 'الكمية الجديدة تساوي الكمية الحالية.',
        'initial_stock' => 'رصيد افتتاحي',
        'stock_added' => 'تمت إضافة الكمية',
        'adjusted' => 'تم تعديل المخزون',
    ],

    'orders' => [
        'created' => 'تم إرسال الطلب للمدير للموافقة.',
        'moved_to' => 'حالة الطلب: :status',
        'invalid_transition' => 'لا يمكن نقل الطلب من ":from" إلى ":to".',
        'product_unavailable' => 'المنتج رقم :id غير متاح.',
        'already_reserved' => 'تم حجز المخزون لهذا الطلب مسبقاً.',
        'invalid_delivery_user' => 'المستخدم المختار ليس مندوب توصيل نشطاً.',
        'delivery_proof_required' => 'يجب إرفاق صورة التسليم أو توقيع العميل.',
        'stock_state_invalid' => 'حالة المخزون لهذا الطلب لا تسمح بهذه العملية.',
        'not_assigned_to_you' => 'هذا الطلب غير مسند إليك.',
    ],

    'status' => [
        'pending_approval' => 'بانتظار الموافقة',
        'approved' => 'تمت الموافقة',
        'rejected' => 'مرفوض',
        'preparing' => 'قيد التجهيز',
        'ready_for_pickup' => 'جاهز للاستلام',
        'assigned' => 'تم الإسناد',
        'received' => 'تم الاستلام',
        'out_for_delivery' => 'قيد التوصيل',
        'arrived' => 'وصل للعميل',
        'delivered' => 'تم التسليم',
        'cancelled' => 'ملغي',
    ],

    'products' => [
        'has_reservations' => 'لا يمكن حذف المنتج لوجود كميات محجوزة منه.',
        'not_found_by_code' => 'لا يوجد منتج بهذا الكود.',
    ],

    'categories' => [
        'has_products' => 'لا يمكن حذف التصنيف لأنه يحتوي على منتجات.',
    ],

    'users' => [
        'cannot_change_self' => 'لا يمكنك تعطيل أو حذف حسابك أو تغيير دورك.',
        'cannot_manage_role' => 'يمكنك إدارة الفنيين والمندوبين فقط.',
    ],

    'roles' => [
        'super_admin_locked' => 'لا يمكن تعديل صلاحيات المسؤول العام.',
        'system_role' => 'لا يمكن حذف الأدوار الأساسية للنظام.',
        'in_use' => 'هذا الدور مسند لمستخدمين.',
    ],

    'pos' => [
        'completed' => 'تمت عملية البيع',
        'discount_not_allowed' => 'ليست لديك صلاحية إضافة خصم.',
        'discount_exceeds' => 'لا يمكن أن يتجاوز الخصم إجمالي الفاتورة.',
    ],

    'invoices' => [
        'created' => 'تم إنشاء الفاتورة',
        'cancelled' => 'تم إلغاء الفاتورة',
        'order_not_delivered' => 'لا يمكن إصدار فاتورة إلا لطلب تم تسليمه.',
        'order_already_invoiced' => 'تم إصدار فاتورة لهذا الطلب مسبقاً.',
        'already_cancelled' => 'هذه الفاتورة ملغاة بالفعل.',
    ],

    'notifications' => [
        'low_stock' => ['title' => 'مخزون منخفض', 'body' => ':name (:code) — المتبقي :available فقط.'],
        'order_created' => ['title' => 'طلب جديد', 'body' => 'طلب جديد :number من الفني :technician للعميل :customer.'],
        'order_approved' => ['title' => 'تمت الموافقة على الطلب', 'body' => 'تمت الموافقة على الطلب :number.'],
        'order_rejected' => ['title' => 'تم رفض الطلب', 'body' => 'تم رفض الطلب :number: :reason'],
        'order_preparing' => ['title' => 'الطلب قيد التجهيز', 'body' => 'بدأ تجهيز الطلب :number.'],
        'order_ready_for_pickup' => ['title' => 'الطلب جاهز', 'body' => 'الطلب :number جاهز للاستلام من المعرض.'],
        'order_assigned' => ['title' => 'تم إسناد توصيل', 'body' => 'تم إسناد الطلب :number إليك للتوصيل إلى :customer.'],
        'order_received' => ['title' => 'تم استلام الطلب', 'body' => 'استلم المندوب :delivery الطلب :number.'],
        'order_out_for_delivery' => ['title' => 'الطلب في الطريق', 'body' => 'الطلب :number في الطريق مع المندوب :delivery.'],
        'order_arrived' => ['title' => 'وصل المندوب', 'body' => 'وصل المندوب إلى العميل للطلب :number.'],
        'order_delivered' => ['title' => 'تم تسليم الطلب', 'body' => 'تم تسليم الطلب :number إلى :customer.'],
        'order_cancelled' => ['title' => 'تم إلغاء الطلب', 'body' => 'تم إلغاء الطلب :number: :reason'],
    ],
];

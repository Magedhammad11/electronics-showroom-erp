# ALMAS ERP – Architecture (Phase 1)

## 1. نظرة عامة

```
┌──────────────────────────── Flutter (مشروع واحد: app/) ────────────────────────────┐
│  Android  ·  iOS  ·  Web (كمبيوتر المعرض)                                            │
│  Riverpod (state) · GoRouter (role-based shells) · Dio (REST) · Pusher-protocol WS   │
└───────────────┬───────────────────────────────────────────────┬─────────────────────┘
                │ HTTPS  /api/v1 (Sanctum Bearer token)          │ WSS (Reverb, private channels)
┌───────────────▼───────────────────────────────────────────────▼─────────────────────┐
│ Nginx ─► PHP-FPM ─► Laravel (backend/)            Laravel Reverb (supervisor)         │
│   Controllers → FormRequests → Services → Models   Queue worker (supervisor)          │
│   Policies + permission middleware                  Scheduler (cron, every minute)    │
│   Events (ShouldBroadcast) · Jobs (FCM push)                                          │
└───────────────┬──────────────────────────────────────────────────────────────────────┘
                │
        MySQL 8 (InnoDB, row locks)        storage/app/public (صور، إثبات تسليم)
                                           ─► لاحقاً S3-compatible عبر FILESYSTEM_DISK
FCM / APNs ◄── Job SendPushNotification (للتوصيل فقط، ليس قاعدة بيانات)
```

## 2. مبادئ أساسية

1. **الـ Backend هو مصدر الحقيقة الوحيد.** كل قاعدة عمل (الصلاحيات، انتقالات الحالة، المخزون، الأسعار) تُنفذ في Laravel. Flutter يعرض الأزرار حسب `allowed_actions` القادمة من الـ API فقط، ولا يحسب أسعاراً نهائية ولا يقرر صلاحيات.
2. **الأسعار تُثبَّت وقت الطلب/البيع**: `order_items.unit_price` و `invoice_items.unit_price` نسخة من سعر المنتج لحظة الإنشاء، مع `product_name` و `product_code`.
3. **المخزون ثلاث خانات منفصلة** في جدول `inventories`: `available_quantity`, `reserved_quantity`, `sold_quantity` (أعمدة UNSIGNED ⇒ القاعدة نفسها ترفض أي قيمة سالبة).
4. **كل حركة مخزون = سطر في `inventory_transactions`** مع لقطة قبل/بعد للخانات الثلاث، والمستخدم، والطلب أو الفاتورة، والسبب.
5. **منع التكرار على ثلاث طبقات**:
   - Idempotency-Key middleware (إعادة نفس الاستجابة لنفس المحاولة).
   - قفل سجل الطلب `SELECT ... FOR UPDATE` + فحص الحالة داخل Transaction (State machine).
   - Unique index على `inventory_transactions (order_id, product_id, type)` و `(invoice_id, product_id, type)` ⇒ مستحيل على مستوى القاعدة حجز/تحرير/خصم نفس الطلب مرتين.
6. **منع الحجز المتزامن**: عند الموافقة تُقفل صفوف `inventories` للمنتجات المطلوبة مرتبة تصاعدياً بـ `product_id` (لتجنب Deadlock)، ثم يُتحقق من الكمية ويُحجز، كل ذلك في Transaction واحدة.

## 3. دورة حياة الطلب (State Machine)

```
pending_approval ──approve──► approved ──prepare──► preparing ──ready──► ready_for_pickup
      │  (reserve stock)                                                        │ assign_delivery
      ├──reject──► rejected                                                     ▼
      │                                         received ◄──mark_received── assigned (إعادة إسناد مسموحة)
      │                                            │ mark_out_for_delivery
      │                                            ▼
      │                                    out_for_delivery ──mark_arrived──► arrived ──confirm_delivery──► delivered
      │                                                                                 (reserved→sold)
      └── cancel (من أي حالة قبل delivered) ──► cancelled  (reserved→available إذا كان محجوزاً)
```

| الإجراء | من | إلى | الصلاحية | أثر المخزون |
|---|---|---|---|---|
| approve | pending_approval | approved | orders.approve | available −q، reserved +q |
| reject | pending_approval | rejected | orders.approve | — |
| prepare | approved | preparing | orders.process | — |
| ready | preparing | ready_for_pickup | orders.process | — |
| assign_delivery | ready_for_pickup, assigned | assigned | orders.assign_delivery | — |
| mark_received | assigned | received | orders.deliver (المسند) | — |
| mark_out_for_delivery | received | out_for_delivery | orders.deliver (المسند) | — |
| mark_arrived | out_for_delivery | arrived | orders.deliver (المسند) | — |
| confirm_delivery | arrived | delivered | orders.deliver (المسند) | reserved −q، sold +q |
| cancel | أي حالة غير نهائية | cancelled | orders.cancel | reserved −q، available +q (إن كان محجوزاً) |

التعريف الوحيد لهذه الجدول موجود في `app/Enums/OrderStatus.php` و `app/Services/OrderWorkflowService.php`.

## 4. هيكل Laravel (backend/)

```
app/
  Enums/            OrderStatus, InventoryTransactionType, PaymentMethod, UserStatus, RoleName, ...
  Exceptions/       BusinessException (+ InsufficientStock, InvalidTransition)
  Http/
    Controllers/Api/V1/   Controller لكل مورد (رفيع: يستدعي Service ويُرجع Resource)
    Requests/             FormRequest لكل عملية كتابة
    Resources/            API Resources (شكل JSON في docs/API.md)
    Middleware/           EnsurePermission, EnsureUserIsActive, SetLocale, Idempotency
  Models/           Eloquent models + علاقات + casts
  Policies/         OrderPolicy, InvoicePolicy, UserPolicy
  Services/         InventoryService, OrderWorkflowService, OrderService, PosService,
                    InvoiceService, NotificationService, AuditLogger, ReportService,
                    DashboardService, SettingsService, Push/FcmClient
  Events/           OrderCreated, OrderUpdated, InventoryUpdated, NotificationCreated (broadcast)
  Jobs/             SendPushNotification
  Support/          ApiResponse
database/migrations · seeders (Roles/Permissions + Super Admin من .env) · factories
routes/api.php (v1) · routes/channels.php
tests/Feature (لكل مرحلة) · tests/Unit · tests/Concurrency (MySQL فقط)
```

## 5. هيكل Flutter (app/lib)

```
core/ config/ constants/ network/ models/ services/ repositories/ providers/
router/ localization/ shared/
features/ authentication manager technician delivery products inventory orders
          invoices pos notifications reports
```
- `network/`: Dio + interceptors (Bearer token، Accept-Language، تحويل الأخطاء إلى `ApiException`)، `IdempotencyKey`.
- `services/realtime_service.dart`: عميل Pusher-protocol خفيف فوق `web_socket_channel` (يعمل على Web والموبايل).
- `router/`: GoRouter مع `redirect` حسب الدور: `/manager/...`, `/technician/...`, `/delivery/...`.
- Responsive: NavigationRail/Drawer على الشاشات العريضة، BottomNavigationBar على الموبايل.

## 6. البيئات

| | Local (Windows) | Production (VPS) |
|---|---|---|
| PHP | `.tools/php` 8.3 (محمول) | PHP 8.3-FPM |
| DB | MariaDB 10.4 (XAMPP) للاختبارات، SQLite in-memory لاختبارات الوحدة السريعة | MySQL 8 |
| Queue | `database` | `database` (أو Redis لاحقاً) + Supervisor |
| WebSocket | `php artisan reverb:start` | Reverb خلف Nginx (wss) + Supervisor |
| Files | `public` disk | `public` disk ⇒ S3 لاحقاً |

# ALMAS – REST API Contract (v1)

هذا الملف هو العقد الرسمي بين Laravel Backend وتطبيق Flutter. أي تغيير في الـ API يجب أن يُحدَّث هنا أولاً.

- Base URL: `https://<domain>/api/v1` (محلياً: `http://127.0.0.1:8000/api/v1`)
- Auth: `Authorization: Bearer <sanctum-token>` لكل المسارات عدا `POST /auth/login` و `GET /health`.
- Headers دائماً: `Accept: application/json`, `Accept-Language: ar|en` (رسائل الأخطاء تُرجع باللغة المطلوبة).
- Money: أرقام JSON (number) بدقة منزلتين عشريتين. Quantities: أعداد صحيحة.
- Dates: ISO-8601 بتوقيت UTC، مثال `2026-11-19T10:15:00.000000Z`.

## 1. شكل الاستجابة الموحّد

نجاح:
```json
{ "success": true, "message": "OK", "data": { ... } }
```
نجاح مع Pagination:
```json
{ "success": true, "message": "OK", "data": [ ... ],
  "meta": { "current_page": 1, "last_page": 4, "per_page": 20, "total": 73 } }
```
خطأ:
```json
{ "success": false, "message": "الكمية المتاحة غير كافية", "code": "INSUFFICIENT_STOCK",
  "errors": { "items.0.quantity": ["..."] } }
```

| HTTP | code | المعنى |
|------|------|--------|
| 401 | `UNAUTHENTICATED` | توكن غير صالح أو منتهي |
| 403 | `FORBIDDEN` | لا توجد صلاحية |
| 403 | `ACCOUNT_INACTIVE` | الحساب معطّل |
| 404 | `NOT_FOUND` | السجل غير موجود |
| 409 | `INVALID_TRANSITION` | انتقال حالة غير مسموح في دورة العمل |
| 409 | `INSUFFICIENT_STOCK` | الكمية غير كافية (`errors` يحتوي تفاصيل كل منتج) |
| 409 | `IDEMPOTENCY_IN_PROGRESS` | نفس الـ Idempotency-Key قيد التنفيذ |
| 422 | `VALIDATION_ERROR` | أخطاء إدخال (`errors` حسب الحقل) |
| 422 | `IDEMPOTENCY_KEY_REUSED` | نفس المفتاح استُخدم مع بيانات مختلفة |
| 428 | `IDEMPOTENCY_KEY_REQUIRED` | المسار يتطلب Idempotency-Key |
| 429 | `TOO_MANY_REQUESTS` | تجاوز حد الطلبات |
| 500 | `SERVER_ERROR` | خطأ داخلي |

أكواد أعمال إضافية (كلها بنفس الشكل): `INVALID_CREDENTIALS` (422، تسجيل دخول خاطئ)، `PRODUCT_UNAVAILABLE` (422)، `INVALID_DELIVERY_USER` (422)، `DELIVERY_PROOF_REQUIRED` (422)، `NO_CHANGE` (422، تعديل مخزون بنفس الكمية)، `CATEGORY_HAS_PRODUCTS` (409)، `PRODUCT_HAS_RESERVATIONS` (409)، `ORDER_NOT_DELIVERED` (409)، `ORDER_ALREADY_INVOICED` (409)، `INVOICE_ALREADY_CANCELLED` (409)، `SYSTEM_ROLE` / `ROLE_IN_USE` (409)، `STOCK_STATE_INVALID` (409).

Query params للقوائم: `page`, `per_page` (حد أقصى 100، الافتراضي 20)، `search`.

## 2. Idempotency

المسارات الحساسة تقبل الهيدر `Idempotency-Key: <uuid-v4>`.
- **إلزامي**: `POST /orders`, `POST /pos/checkout`.
- **اختياري ومُستحسن**: approve, reject, cancel, assign-delivery, delivery-status, confirm-delivery, `POST /orders/{id}/invoice`, `POST /invoices/{id}/cancel`, stock-in, adjust.

السلوك: نفس المفتاح + نفس البيانات ⇒ تُعاد نفس الاستجابة الأصلية (مع هيدر `Idempotent-Replayed: true`) دون تنفيذ العملية مرة ثانية. المفتاح صالح 24 ساعة. Flutter يولّد المفتاح مرة واحدة لكل محاولة إرسال، ويعيد استخدامه عند إعادة المحاولة بعد انقطاع الشبكة.

## 3. الكائنات (Resources)

### User
```json
{ "id": 3, "name": "أحمد علي", "email": "ahmed@almas.local", "phone": "01000000000",
  "status": "active", "role": { "id": 3, "name": "technician", "label": "Technician" },
  "permissions": ["products.view", "orders.create"], "created_at": "..." }
```
Roles الأساسية: `super_admin`, `manager`, `technician`, `delivery`.

### Category
```json
{ "id": 1, "name": "ثلاجات", "image_url": "https://.../storage/categories/x.jpg", "status": "active", "products_count": 12 }
```

### Product
```json
{ "id": 10, "category_id": 1, "category": { "id": 1, "name": "ثلاجات" },
  "name": "ثلاجة 18 قدم", "code": "FR-018", "sku": "SKU-FR-018", "barcode": "6221234567890",
  "qr_code": "ALMAS-P-FR-018", "description": "...",
  "selling_price": 25000.00, "purchase_price": 21000.00,
  "image_url": null, "minimum_stock": 3, "status": "active",
  "available_quantity": 7, "reserved_quantity": 2, "sold_quantity": 15, "is_low_stock": false,
  "created_at": "...", "updated_at": "..." }
```
- `purchase_price`, `reserved_quantity`, `sold_quantity` تظهر فقط لمن يملك `products.manage`.
- الفني يرى المنتجات النشطة فقط.

### Order
```json
{ "id": 55, "order_number": "ORD-20261119-000055", "status": "pending_approval",
  "customer_name": "محمد", "customer_phone": "01111111111",
  "governorate": "القاهرة", "city": "مدينة نصر", "area": "الحي السابع", "address": "شارع ...، عمارة 5",
  "latitude": 30.05, "longitude": 31.33, "work_description": "تركيب تكييف", "notes": "...",
  "total_amount": 30500.00, "items_count": 2,
  "technician": { "id": 3, "name": "...", "phone": "..." },
  "delivery":   { "id": 4, "name": "...", "phone": "..." },
  "approved_by": { "id": 2, "name": "..." }, "approved_at": null,
  "rejection_reason": null, "cancellation_reason": null, "cancelled_by": null, "cancelled_at": null,
  "assigned_at": null, "delivered_at": null, "recipient_name": null,
  "delivery_proof_url": null, "signature_url": null, "invoice_id": null,
  "items": [ { "id": 1, "product_id": 10, "product_name": "...", "product_code": "FR-018",
               "product_image_url": null, "quantity": 1, "unit_price": 25000.00, "total_price": 25000.00 } ],
  "history": [ { "from_status": null, "to_status": "pending_approval",
                 "user": { "id": 3, "name": "..." }, "notes": null, "created_at": "..." } ],
  "allowed_actions": ["approve", "reject", "cancel"],
  "created_at": "...", "updated_at": "..." }
```
في القوائم (`GET /orders`) تُحذف `items` و `history` و `allowed_actions`. الحقل `delivery_notes` يحمل ملاحظات المندوب عند التسليم. `delivery_proof_url` و `signature_url` روابط موقّعة مؤقتة (30 دقيقة) لملفات خاصة — تُفتح مباشرة بدون هيدر Authorization.

**Order statuses (بالترتيب):**
`pending_approval` → `approved` → `preparing` → `ready_for_pickup` → `assigned` → `received` → `out_for_delivery` → `arrived` → `delivered`
حالات نهائية أخرى: `rejected` (من pending_approval فقط)، `cancelled` (من أي حالة قبل delivered).

**allowed_actions** (يحسبها الـ Backend حسب الحالة وصلاحيات المستخدم الحالي — Flutter يعرض الأزرار بناءً عليها فقط):
`approve`, `reject`, `prepare`, `ready`, `assign_delivery`, `mark_received`, `mark_out_for_delivery`, `mark_arrived`, `confirm_delivery`, `cancel`, `create_invoice`.

### Invoice
```json
{ "id": 9, "invoice_number": "INV-2026-000009", "source": "pos", "order_id": null, "order_number": null,
  "customer_name": "عميل نقدي", "customer_phone": null,
  "subtotal": 1200.00, "discount": 100.00, "total": 1100.00,
  "payment_method": "cash", "status": "paid", "notes": null,
  "created_by": { "id": 2, "name": "..." },
  "cancelled_by": null, "cancelled_at": null, "cancel_reason": null, "print_count": 0,
  "items": [ { "id": 1, "product_id": 10, "product_name": "...", "product_code": "...",
               "quantity": 2, "unit_price": 600.00, "total_price": 1200.00 } ],
  "store": { "name": "ALMAS - الماس", "phone": "...", "address": "...", "tax_number": null },
  "created_at": "..." }
```
`payment_method`: `cash` أو `instapay` فقط (تسجيل نصي فقط — لا يوجد أي تكامل دفع).
`source`: `pos` (بيع مباشر، يخصم المخزون) أو `order` (فاتورة لطلب تم تسليمه، المخزون خُصم عند التسليم).

### InventoryTransaction
```json
{ "id": 1, "product": { "id": 10, "name": "...", "code": "..." }, "user": { "id": 2, "name": "..." },
  "order_id": 55, "order_number": "ORD-...", "invoice_id": null, "invoice_number": null,
  "type": "reserve", "quantity": 1,
  "available_before": 8, "available_after": 7, "reserved_before": 1, "reserved_after": 2,
  "sold_before": 15, "sold_after": 15, "notes": null, "created_at": "..." }
```
`type`: `stock_in`, `adjustment`, `reserve`, `release`, `deliver`, `sale`, `sale_reversal`.

### Notification
```json
{ "id": 1, "title": "طلب جديد", "body": "طلب جديد ORD-... من الفني أحمد", "type": "order.created",
  "related_id": 55, "data": { "order_id": "55", "status": "pending_approval" }, "read_at": null, "created_at": "..." }
```

## 4. Endpoints

### Health
| Method | Path | Auth |
|---|---|---|
| GET | `/health` | — |

### Auth
| Method | Path | Body | Notes |
|---|---|---|---|
| POST | `/auth/login` | `login` (email أو phone), `password`, `device_name` | يرجع `{ token, token_type: "Bearer", expires_at, user }`. Rate limit 5/دقيقة. خطأ: 422 `INVALID_CREDENTIALS` أو 403 `ACCOUNT_INACTIVE` |
| POST | `/auth/logout` | — | يلغي التوكن الحالي |
| GET | `/auth/me` | — | `User` |
| PUT | `/auth/password` | `current_password`, `password`, `password_confirmation` | |
| POST | `/auth/device-tokens` | `token`, `platform` (android/ios/web) | تسجيل FCM token |
| DELETE | `/auth/device-tokens` | `token` | |

### Dashboards
| Method | Path | Permission |
|---|---|---|
| GET | `/dashboard/manager` | `dashboard.manager` |
| GET | `/dashboard/technician` | `orders.create` |
| GET | `/dashboard/delivery` | `orders.deliver` |

`/dashboard/manager`:
```json
{ "products_count": 120, "total_available": 950, "total_reserved": 14, "total_sold": 430,
  "sales_total": 1250000.00, "sales_today": 32000.00, "invoices_today": 5,
  "orders_total": 210, "orders_by_status": { "pending_approval": 3, "approved": 1, "preparing": 2, "ready_for_pickup": 1,
     "assigned": 1, "received": 0, "out_for_delivery": 2, "arrived": 0, "delivered": 190, "rejected": 4, "cancelled": 6 },
  "low_stock_count": 4, "low_stock_products": [Product...], "recent_orders": [Order...] }
```
`/dashboard/technician` و `/dashboard/delivery`: `{ "orders_total", "orders_by_status", "recent_orders" }` (+ `delivered_today` للمندوب) — محصورة على طلبات المستخدم.

### Users
| Method | Path | Permission | Notes |
|---|---|---|---|
| GET | `/users` | `users.manage` | فلاتر: `role`, `status`, `search` |
| POST | `/users` | `users.manage` | `name, email, phone, password, role_id, status` |
| GET | `/users/{id}` | `users.manage` | |
| PUT | `/users/{id}` | `users.manage` | password اختياري |
| DELETE | `/users/{id}` | `users.manage` | Soft delete + إلغاء التوكنات |
| GET | `/users/delivery-reps` | `orders.assign_delivery` | المندوبين النشطين (للإسناد) |

المدير (manager) يستطيع إدارة مستخدمي دور `technician` و `delivery` فقط. Super Admin يدير الجميع.

### Roles & Permissions (`roles.manage` — Super Admin)
| Method | Path | Body |
|---|---|---|
| GET | `/roles` | — (كل دور مع `permissions`) |
| POST | `/roles` | `name, label, description, permissions: [names]` |
| PUT | `/roles/{id}` | `label, description, permissions: [names]` |
| DELETE | `/roles/{id}` | الأدوار الأساسية لا تُحذف |
| GET | `/permissions` | — |

### Categories
| Method | Path | Permission |
|---|---|---|
| GET | `/categories` | `categories.view` (`status`, `search`, `all=1` لإرجاع الكل بدون pagination — للقوائم المنسدلة) |
| POST | `/categories` | `categories.manage` — JSON `name, status` |
| GET | `/categories/{id}` | `categories.view` |
| PUT | `/categories/{id}` | `categories.manage` |
| POST | `/categories/{id}/image` | `categories.manage` — multipart `image` (jpg/png/webp ≤ 4MB) |
| DELETE | `/categories/{id}` | `categories.manage` — مرفوض (409 `CATEGORY_HAS_PRODUCTS`) إذا بها منتجات |

### Products
| Method | Path | Permission | Notes |
|---|---|---|---|
| GET | `/products` | `products.view` | `search` (name/code/sku/barcode), `category_id`, `status`, `low_stock=1`, `sort` (`name`,`-created_at`,`selling_price`) |
| GET | `/products/lookup?code=XXX` | `products.view` | بحث مطابق بالـ barcode أو qr_code أو sku أو code (للمسح بالكاميرا) |
| POST | `/products` | `products.manage` | `category_id, name, code, sku, barcode?, description?, purchase_price, selling_price, minimum_stock, status, initial_quantity?` — `qr_code` يُولّد تلقائياً |
| GET | `/products/{id}` | `products.view` | |
| PUT | `/products/{id}` | `products.manage` | لا يغيّر الكميات |
| POST | `/products/{id}/image` | `products.manage` | multipart `image` |
| DELETE | `/products/{id}` | `products.manage` | Soft delete (مرفوض إذا عليه كميات محجوزة: 409 `PRODUCT_HAS_RESERVATIONS`) |

### Inventory
| Method | Path | Permission | Body |
|---|---|---|---|
| GET | `/inventory/transactions` | `inventory.view` | فلاتر: `product_id, type, order_id, invoice_id, user_id, from, to` |
| POST | `/inventory/{product}/stock-in` | `inventory.manage` | `quantity (≥1), notes?` |
| POST | `/inventory/{product}/adjust` | `inventory.adjust` | `available_quantity (≥0)`, `reason` (إلزامي) |

قائمة المخزون = `GET /products` (تحتوي الكميات الثلاث).

### Orders
| Method | Path | Permission | Body |
|---|---|---|---|
| GET | `/orders` | مسجّل دخول | الفني: طلباته فقط. المندوب: المسندة إليه فقط. المدير: الكل. فلاتر: `status` (أو قائمة مفصولة بفواصل), `search` (رقم الطلب/العميل/الهاتف), `technician_id`, `delivery_id`, `from`, `to` |
| POST | `/orders` | `orders.create` | **Idempotency-Key إلزامي**. `customer_name, customer_phone, governorate, city, area, address, latitude?, longitude?, work_description?, notes?, items: [{product_id, quantity}]` — السعر يؤخذ من الـ Backend |
| GET | `/orders/{id}` | صاحب الطلب / المندوب المسند / `orders.view_all` | |
| POST | `/orders/{id}/approve` | `orders.approve` | يحجز المخزون داخل Transaction + Row Locks |
| POST | `/orders/{id}/reject` | `orders.approve` | `reason` إلزامي |
| POST | `/orders/{id}/prepare` | `orders.process` | approved → preparing |
| POST | `/orders/{id}/ready` | `orders.process` | preparing → ready_for_pickup |
| POST | `/orders/{id}/assign-delivery` | `orders.assign_delivery` | `delivery_id` — من ready_for_pickup (أو إعادة إسناد وهو assigned) |
| POST | `/orders/{id}/delivery-status` | `orders.deliver` + المندوب المسند | `status`: `received` \| `out_for_delivery` \| `arrived`، `notes?` — بالترتيب فقط |
| POST | `/orders/{id}/confirm-delivery` | `orders.deliver` + المندوب المسند | multipart: `recipient_name?`, `notes?`, `proof_image?`, `signature_image?` (إلزاميان إذا فعّل المدير `delivery_proof_required`). arrived → delivered + خصم نهائي |
| POST | `/orders/{id}/cancel` | `orders.cancel` | `reason` إلزامي — يحرر الحجز إن وُجد |
| POST | `/orders/{id}/invoice` | `invoices.create` | `payment_method` — للطلبات المُسلّمة فقط، فاتورة واحدة لكل طلب |

### POS
| Method | Path | Permission | Body |
|---|---|---|---|
| POST | `/pos/checkout` | `pos.sell` | **Idempotency-Key إلزامي**. `items: [{product_id, quantity}]`, `payment_method`, `customer_name?`, `customer_phone?`, `discount?` (يتطلب `pos.discount`، ≤ subtotal), `notes?` — يرجع `Invoice` (201) |

### Invoices
| Method | Path | Permission | Notes |
|---|---|---|---|
| GET | `/invoices` | `invoices.view` | `search` (رقم الفاتورة/العميل/الهاتف), `payment_method`, `status`, `source`, `from`, `to` |
| GET | `/invoices/{id}` | `invoices.view` | |
| POST | `/invoices/{id}/printed` | `invoices.view` | يزيد `print_count` ويُسجّل في Audit |
| POST | `/invoices/{id}/cancel` | `invoices.cancel` | `reason` إلزامي. فواتير POS تُرجع الكميات للمخزون |
| GET | `/invoices/{id}/history` | `invoices.view` | سجل التعديلات (Audit) |

### Notifications
| Method | Path |
|---|---|
| GET | `/notifications` (`unread=1`) |
| GET | `/notifications/unread-count` → `{ "count": 3 }` |
| POST | `/notifications/{id}/read` |
| POST | `/notifications/read-all` |

### Reports (`reports.view`) — كلها تقبل `from`, `to` (YYYY-MM-DD)
| Method | Path | data |
|---|---|---|
| GET | `/reports/summary` | `{ sales_total, cash_total, instapay_total, invoices_count, discount_total, orders_total, orders_delivered, orders_cancelled, orders_rejected, delivered_orders_value }` |
| GET | `/reports/sales?group_by=day\|month` | `[{ period, invoices_count, total, cash_total, instapay_total }]` |
| GET | `/reports/best-selling?limit=10` | `[{ product_id, product_name, product_code, quantity, revenue }]` (POS + طلبات مُسلّمة) |
| GET | `/reports/low-stock` | `[Product]` |
| GET | `/reports/inventory-movement?product_id=` | `[{ type, transactions_count, total_quantity }]` |
| GET | `/reports/technicians` | `[{ user_id, name, orders_total, delivered, rejected, cancelled, delivered_value }]` |
| GET | `/reports/delivery` | `[{ user_id, name, assigned_total, delivered, in_progress, avg_delivery_minutes }]` |
| GET | `/reports/{type}/export` | ملف CSV (UTF-8 BOM) لـ: `sales`, `best-selling`, `low-stock`, `inventory-movement`, `technicians`, `delivery` |

### Settings
| Method | Path | Permission |
|---|---|---|
| GET | `/settings` | مسجّل دخول (قراءة) |
| PUT | `/settings` | `settings.manage` — `store_name, store_phone, store_address, tax_number, delivery_proof_required (bool), low_stock_alerts (bool)` |

### Audit Logs
| GET | `/audit-logs` | `audit.view` — فلاتر `entity_type, entity_id, user_id, action, from, to` |

## 5. Real-time (Laravel Reverb – Pusher protocol)

- WebSocket: `wss://<ws-host>:<port>/app/<REVERB_APP_KEY>?protocol=7&client=dart&version=1.0`
- Auth للقنوات الخاصة: `POST /api/broadcasting/auth` (Bearer token) بالحقول `socket_id`, `channel_name` ⇒ `{ "auth": "key:signature" }`.

| Channel | من يشترك | Events |
|---|---|---|
| `private-user.{id}` | المستخدم نفسه | `notification.created` `{ notification }`، `order.updated` `{ order: {id, order_number, status, technician_id, delivery_id, updated_at} }` |
| `private-managers` | من يملك `orders.view_all` | `order.created`, `order.updated` (نفس الـ payload)، `inventory.updated` `{ product_id, available_quantity, reserved_quantity, sold_quantity }` |

النمط: Flutter يحمّل البيانات عبر REST، ثم عند وصول حدث يحدّث الشاشة (إعادة جلب السجل أو تعديله محلياً). Push Notifications (FCM) تُرسل بنفس عنوان/نص الإشعار عندما يكون التطبيق في الخلفية.

## 6. Permissions

| Permission | super_admin | manager | technician | delivery |
|---|:-:|:-:|:-:|:-:|
| users.manage | ✔ | ✔ (فنيين/مندوبين) | | |
| roles.manage, audit.view | ✔ | | | |
| settings.manage | ✔ | ✔ | | |
| dashboard.manager | ✔ | ✔ | | |
| categories.view, products.view | ✔ | ✔ | ✔ | |
| categories.manage, products.manage | ✔ | ✔ | | |
| inventory.view, inventory.manage, inventory.adjust | ✔ | ✔ | | |
| orders.create | ✔ | | ✔ | |
| orders.view_all, orders.approve, orders.process, orders.assign_delivery, orders.cancel | ✔ | ✔ | | |
| orders.deliver | ✔ | | | ✔ |
| pos.sell, pos.discount | ✔ | ✔ | | |
| invoices.view, invoices.create, invoices.cancel | ✔ | ✔ | | |
| reports.view | ✔ | ✔ | | |

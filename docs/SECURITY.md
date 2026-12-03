# ALMAS – Security (Phase 14)

| المتطلب | التنفيذ | التحقق |
|---|---|---|
| تشفير كلمات المرور | `password => hashed` cast (bcrypt، 12 rounds) | `AuthTest` |
| المصادقة | Laravel Sanctum Bearer tokens، صلاحية 30 يوماً (`SANCTUM_EXPIRATION`)، إلغاء التوكن عند الخروج، إلغاء كل التوكنات عند تغيير الدور/التعطيل/إعادة تعيين كلمة المرور | `AuthTest`, `PermissionsTest` |
| الحسابات المعطلة | Middleware `active` يرفض أي توكن لحساب معطّل ويحذفه | `test_inactive_user_cannot_login_and_existing_token_is_blocked` |
| الصلاحيات من الـ Backend | Middleware `permission:*` على كل مسار + `OrderPolicy` + فحص المندوب المسند داخل الـ Service. Flutter يعرض الأزرار من `allowed_actions` فقط | `PermissionsTest` (17 حالة ممنوعة لكل دور) |
| منع تعداد الحسابات | نفس الرسالة لمستخدم غير موجود ولكلمة مرور خاطئة | `test_wrong_password_and_unknown_user_get_the_same_error` |
| Rate limiting | تسجيل الدخول 5/دقيقة لكل (login+IP) و20/دقيقة لكل IP؛ الـ API ‏120/دقيقة لكل مستخدم؛ Nginx `limit_req` كطبقة إضافية | `test_login_is_rate_limited` |
| التحقق من المدخلات | FormRequest لكل عملية كتابة (أنواع، أطوال، regex للهواتف والأكواد، أنواع وأحجام الملفات) | كل اختبارات 422 |
| SQL Injection | Eloquent / Query Builder مع bindings فقط؛ لا يوجد SQL خام يحتوي مدخلات مستخدم (الـ raw الوحيد ثوابت + bindings) | مراجعة كود |
| حماية المخزون | Transactions + `SELECT … FOR UPDATE` بترتيب ثابت + أعمدة UNSIGNED + Unique indexes على حركات الطلب/الفاتورة + Idempotency-Key | `OrderWorkflowTest`, `ConcurrentStockTest` (عمليات متوازية حقيقية) |
| الأسعار | تُحسب من قاعدة البيانات دائماً؛ أي سعر يرسله العميل يُتجاهل | `test_technician_creates_order_with_server_side_prices…` |
| بيانات حساسة للفني | سعر الشراء والكميات المحجوزة/المباعة لا تُرسل إلا لمن يملك `products.manage` | `test_technician_sees_only_active_products_without_purchase_price` |
| حماية الملفات | صور المنتجات على public disk؛ إثبات التسليم والتوقيع على private disk ولا تُفتح إلا عبر Signed URL صالح 30 دقيقة | `test_delivery_proof_setting_and_private_signed_files` |
| CSV Injection | خلايا تبدأ بـ `= + - @` تُسبق بـ `'` عند التصدير | `test_reports_summary_sales_best_selling_and_csv_export` |
| تسجيل العمليات الحساسة | `audit_logs`: الدخول، تغيير الأسعار، تعديل المخزون، كل انتقال حالة طلب، الفواتير (إنشاء/طباعة/إلغاء)، المستخدمين، الأدوار، الإعدادات — مع IP و User-Agent | `test_settings_and_audit_logs` |
| WebSocket | كل القنوات Private؛ الاشتراك يتطلب توقيع من `/api/broadcasting/auth` بالتوكن؛ قناة `managers` تتطلب `orders.view_all` | `routes/channels.php` |
| أسرار السيرفر | لا توجد في Flutter: التطبيق يحمل فقط عنوان الـ API ومفتاح Reverb العام. `.env` و ملف FCM خارج git وخارج web root | مراجعة |
| الحزم | `composer audit` بدون ثغرات معروفة (2026-11-19) | `composer audit` |
| HTTPS | Nginx: TLS (Let's Encrypt)، HSTS، `X-Frame-Options`, `nosniff`؛ HTTP يُحوّل إلى HTTPS | `deploy/nginx/almas.conf` |
| النسخ الاحتياطي | `mysqldump --single-transaction` + أرشيف الملفات يومياً مع تدوير 14 يوماً | `deploy/backup/almas-backup.sh` |
| المدفوعات | لا يوجد أي تكامل دفع أو تحويل أو API بنكي. InstaPay مجرد قيمة نصية في الفاتورة | `PaymentMethod` enum + `test_only_cash_and_instapay_are_accepted` |

## قبل الإطلاق التجاري (توصيات)
- فحص اختراق خارجي (penetration test) على بيئة staging.
- تفعيل نسخ احتياطي خارج السيرفر (off-site) واختبار الاسترجاع شهرياً.
- مراقبة السجلات (`storage/logs`) وتنبيهات فشل الـ queue.

# ERP System · نظام إدارة معرض أجهزة كهربائية (White-label)

> **English summary.** A white-label management system for an electrical appliances showroom: products and stock
> (available / reserved / sold), technician orders sent from customer sites with manager approval, preparation and
> delivery tracking, point of sale and invoices, real-time notifications and reports.
>
> **Stack:** Laravel 13 REST API (PHP 8.3, MySQL, Sanctum, Reverb WebSockets, queues, scheduler, feature tests) ·
> Flutter app for Android, iOS and Web (Riverpod, GoRouter, Dio).
>
> © 2026 Maged Magdi Hammad. All rights reserved — published for viewing and evaluation only, see [LICENSE](LICENSE).

نظام عام بدون لوجو ثابت — اسم المعرض يُضبط من الإعدادات فيصلح لأي معرض. خطوات التشغيل بالعربي: [RUN-AR.md](RUN-AR.md).

نظام متكامل لإدارة معرض أجهزة كهربائية: المنتجات، المخزون (متاح / محجوز / مباع)، طلبات الفنيين من موقع العميل، موافقة المدير، التجهيز والتوصيل، نقطة البيع والفواتير، الإشعارات اللحظية، والتقارير.

```
backend/   Laravel 13 · PHP 8.3 · MySQL 8 · Sanctum · Reverb · Queue · Scheduler
app/       Flutter (Android · iOS · Web) · Riverpod · GoRouter · Dio
docs/      ARCHITECTURE · API (العقد) · SECURITY · DEPLOYMENT · FLUTTER
deploy/    إعدادات Nginx و Supervisor وسكربت النسخ الاحتياطي
```

| الملف | المحتوى |
|---|---|
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | البنية، دورة حياة الطلب، قواعد المخزون |
| [docs/API.md](docs/API.md) | كل الـ Endpoints والـ JSON والأخطاء والصلاحيات والـ WebSocket |
| [docs/SECURITY.md](docs/SECURITY.md) | ضوابط الأمان وما يغطيها من اختبارات |
| [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) | النشر على VPS + بناء APK / iOS / Web |
| [docs/FLUTTER.md](docs/FLUTTER.md) | تشغيل وبناء تطبيق Flutter وتفعيل Push |

## التشغيل محلياً

### المتطلبات
PHP 8.3+ (امتدادات: pdo_mysql, mbstring, intl, gd, zip, bcmath, fileinfo, openssl, sodium) · Composer 2 · MySQL 8 أو MariaDB 10.4+ · Flutter 3.50+.

> على هذا الجهاز: PHP 8.3 و Composer نسخ محمولة في `.tools/` (استخدم `.tools\bin\php.cmd` و `.tools\bin\composer.cmd`)، وقاعدة البيانات MariaDB من XAMPP.

### 1) Laravel
```bash
cd backend
composer install
cp .env.example .env
```
عدّل `.env` للتطوير: `APP_ENV=local`، `APP_DEBUG=true`، `APP_URL=http://127.0.0.1:8000`، `DB_CONNECTION=mariadb` (أو `mysql`)، `DB_DATABASE=almas`، `DB_USERNAME=root`، `CORS_ALLOWED_ORIGINS=*`، `REVERB_HOST=127.0.0.1`، `REVERB_PORT=8080`، `REVERB_SCHEME=http`.
```bash
php artisan key:generate
php artisan reverb:install --no-interaction
php artisan migrate
php artisan db:seed                      # أدوار + صلاحيات + Super Admin من SUPER_ADMIN_*
php artisan db:seed --class=DemoSeeder   # اختياري محلياً فقط: حساب لكل دور + منتجات تجريبية
php artisan storage:link
```
شغّل ثلاث عمليات (كل واحدة في Terminal):
```bash
php artisan serve --host=127.0.0.1 --port=8000
```
```bash
php artisan reverb:start --host=127.0.0.1 --port=8080
```
```bash
php artisan queue:work
```
حسابات DemoSeeder (كلمة المرور `Almas@2026` أو قيمة `DEMO_PASSWORD`): `admin@almas.local` · `manager@almas.local` · `tech@almas.local` · `delivery@almas.local`. **لا يعمل DemoSeeder في الإنتاج.**

### 2) Flutter
```bash
cd app
flutter pub get
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1 --dart-define=WS_HOST=127.0.0.1 --dart-define=WS_PORT=8080 --dart-define=WS_SCHEME=ws --dart-define=REVERB_APP_KEY=<REVERB_APP_KEY من backend/.env>
```
على محاكي Android استخدم `10.0.2.2` بدلاً من `127.0.0.1`. على هاتف حقيقي استخدم IP الكمبيوتر في الشبكة وشغّل `php artisan serve --host=0.0.0.0`.

## الاختبارات

```bash
cd backend
php artisan test                         # SQLite في الذاكرة (سريع) — اختبارات التزامن تُتخطى
```
الاختبارات الكاملة على MySQL/MariaDB بما فيها اختبارات التزامن الحقيقية (عمليات PHP متوازية):
```bash
mysql -u root -e "CREATE DATABASE IF NOT EXISTS almas_test CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci"
DB_CONNECTION=mariadb DB_DATABASE=almas_test php artisan test
```
(PowerShell: `$env:DB_CONNECTION='mariadb'; $env:DB_DATABASE='almas_test'; php artisan test`)

```bash
cd app
flutter analyze
flutter test
```

## قواعد العمل المطبقة في الـ Backend
1. المدير فقط يوافق/يرفض (`orders.approve`)، والرفض يتطلب سبباً يصل للفني.
2. الفني ينشئ طلبات فقط؛ لا يحجز ولا يخصم ولا يعدّل المخزون.
3. الموافقة تحجز كل البنود أو لا شيء، داخل Transaction مع قفل الصفوف — لا حجز يتجاوز المتاح.
4. التسليم: محجوز ← مباع مرة واحدة فقط؛ الإلغاء: محجوز ← متاح مرة واحدة فقط (State machine + علامات + Unique index).
5. المندوب يحدّث حالات التوصيل بالترتيب فقط، ولطلباته المسندة فقط، ولا يعدّل المنتجات أو الكميات.
6. كل حركة مخزون مسجلة بلقطة قبل/بعد والمستخدم والسبب.
7. Idempotency-Key إلزامي لإنشاء الطلب ولإتمام البيع، واختياري لباقي العمليات الحساسة.
8. البيع المباشر: التحقق والخصم والفاتورة في Transaction واحدة. InstaPay مجرد طريقة دفع مسجلة — لا يوجد أي تكامل دفع.

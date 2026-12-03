# تشغيل نظام إدارة المعرض (ERP System) على جهازك – خطوة بخطوة

> النظام **عام (White-label)**: مفيهوش لوجو ثابت. اسم المعرض اللي بيظهر في القائمة الجانبية وشاشة الدخول والفواتير بيتغير من **الإعدادات ← اسم المعرض** (بحساب المدير أو المسؤول العام)، فينفع لأي معرض.

النظام جزأين لازم الاتنين يشتغلوا مع بعض:
1. **السيرفر (Backend – Laravel)**: هو المخ وقاعدة البيانات، بيشتغل على `http://127.0.0.1:8000`
2. **التطبيق (Flutter)**: الواجهة اللي بتفتحها في المتصفح أو على الموبايل، بيشتغل على `http://127.0.0.1:5000`

---

## أولاً: البرامج المطلوبة (موجودة بالفعل على جهازك)

| البرنامج | مكانه على جهازك | فايدته |
|---|---|---|
| XAMPP | `C:\xampp` | بنستخدم منه **MySQL** بس (قاعدة البيانات) |
| PHP 8.3 + Composer | `E:\almas-tools` | لتشغيل Laravel (نسخة XAMPP قديمة 8.0 ومش هتنفع) |
| Flutter | `C:\src\flutter` | لبناء التطبيق |
| Chrome أو Edge | — | لفتح التطبيق |

> ⚠️ **مهم:** مجلد `E:\almas-tools` لازم يفضل اسمه إنجليزي. PHP على ويندوز مش بيقدر يقرا إعداداته من مجلد اسمه عربي، عشان كده حطيناه بره مجلد المشروع. **ما تنقلوش جوه "معرض الكهربا".**

---

## ثانياً: التشغيل اليومي (3 خطوات)

### الخطوة 1 – شغّل السيرفر
اضغط دبل كليك على الملف:
```
start-backend.bat
```
- لو MySQL مش شغال، الملف بيشغله لوحده من XAMPP.
- هيفتح **3 نوافذ سوداء**: (API) و (WebSocket) و (Queue). **سيبهم مفتوحين** طول ما أنت شغال، ولو قفلت أي واحدة النظام هيقف.

### الخطوة 2 – شغّل التطبيق
اضغط دبل كليك على:
```
start-app.bat
```
هيفتح المتصفح لوحده على `http://127.0.0.1:5000`.

> لو ظهرت رسالة "The web app is not built yet" شغّل `build-web.bat` مرة واحدة الأول (بياخد من دقيقة لـ 3 دقائق) وبعدها `start-app.bat`.

### الخطوة 3 – سجّل دخول
حسابات التجربة (كلمة المرور لكلهم: `Almas@2026`):

| الدور | البريد |
|---|---|
| المسؤول العام (Super Admin) | `admin@almas.local` |
| المدير | `manager@almas.local` |
| الفني | `tech@almas.local` |
| المندوب | `delivery@almas.local` |

جرّب دورة كاملة: افتح نافذتين في المتصفح (واحدة عادية وواحدة Incognito). سجّل دخول **فني** في واحدة و**مدير** في التانية. اعمل طلب من الفني، هتلاقيه ظهر عند المدير فوراً بدون Refresh. وافق عليه من المدير، والفني هيوصله إشعار لحظي.

**للإيقاف:** اقفل النوافذ السوداء.

### بعد أول دخول: حط اسم معرضك
سجّل دخول بالمدير ← **الإعدادات** ← اكتب **اسم المعرض** والتليفون والعنوان ← حفظ. الاسم هيظهر فوراً في القائمة الجانبية وشاشة الدخول وعلى كل فاتورة بتتطبع.

> لو الأيقونات ظاهرة **مربعات فاضية**: ده معناه إن المتصفح فاتح نسخة قديمة محفوظة عنده. اضغط **Ctrl + F5** مرة واحدة.

---

## ثالثاً: الإعداد لأول مرة (لو نقلت المشروع لجهاز جديد)

افتح **PowerShell** وامشي بالترتيب:

**1) شغّل MySQL** من XAMPP Control Panel (زرار Start جنب MySQL).

**2) اعمل قاعدة البيانات:**
```powershell
C:\xampp\mysql\bin\mysql.exe -u root -e "CREATE DATABASE IF NOT EXISTS almas CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci"
```

**3) نزّل مكتبات Laravel** (محتاج إنترنت):
```powershell
cd "E:\معرض الكهربا\backend"
E:\almas-tools\bin\composer.cmd install
```

**4) جهّز ملف الإعدادات:**
```powershell
copy .env.example .env
notepad .env
```
عدّل السطور دي في ملف `.env`:
```
APP_ENV=local
APP_DEBUG=true
APP_URL=http://127.0.0.1:8000
DB_CONNECTION=mariadb
DB_USERNAME=root
DB_PASSWORD=
CORS_ALLOWED_ORIGINS=*
REVERB_HOST=127.0.0.1
REVERB_PORT=8080
REVERB_SCHEME=http
```
وفي `REVERB_APP_ID` و `REVERB_APP_KEY` و `REVERB_APP_SECRET` اكتب أي أرقام وحروف إنجليزي عشوائية (مثلاً `123456` و `almaskey2026abc` و `almassecret2026xyz`).

**5) جهّز قاعدة البيانات:**
```powershell
E:\almas-tools\php\php.exe artisan key:generate
E:\almas-tools\php\php.exe artisan migrate
E:\almas-tools\php\php.exe artisan db:seed
E:\almas-tools\php\php.exe artisan db:seed --class=DemoSeeder
E:\almas-tools\php\php.exe artisan storage:link
```
- `db:seed` بيعمل الأدوار والصلاحيات.
- `DemoSeeder` بيعمل حسابات التجربة وكام منتج (للتجربة على جهازك بس، **ممنوع على السيرفر الحقيقي**).

**6) ابنِ التطبيق:** شغّل `build-web.bat`

**7)** كمل من "التشغيل اليومي" فوق.

> لو جهاز جديد خالص مفيهوش `E:\almas-tools`: نزّل PHP 8.3 (Non Thread Safe x64) من windows.php.net وفك الضغط في مجلد اسمه إنجليزي، وانسخ `php.ini-development` باسم `php.ini` وفعّل فيه: `extension_dir`، و `curl`، و `fileinfo`، و `gd`، و `intl`، و `mbstring`، و `openssl`، و `pdo_mysql`، و `pdo_sqlite`، و `sodium`، و `zip`. ونزّل `composer.phar` من getcomposer.org. بعدها عدّل مسار PHP في أول سطر من `start-backend.bat` و `start-app.bat`.

---

## رابعاً: وضع التطوير (لو هتعدّل في كود Flutter)

بدل `build-web.bat` و `start-app.bat`، شغّل التطبيق بالتحديث الفوري (Hot Reload):
```powershell
cd "E:\معرض الكهربا\app"
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1 --dart-define=WS_HOST=127.0.0.1 --dart-define=WS_PORT=8080 --dart-define=WS_SCHEME=ws --dart-define=REVERB_APP_KEY=<انسخ قيمة REVERB_APP_KEY من backend\.env>
```
(لو مفيش Chrome استخدم `-d edge`.) بعد أي تعديل اضغط `r` في نفس النافذة.

---

## خامساً: التشغيل على موبايل أندرويد (نفس شبكة الـ Wi-Fi)

1. اعرف IP جهازك: اكتب `ipconfig` في PowerShell وخد رقم **IPv4** (مثلاً `192.168.1.10`).
2. شغّل السيرفر بحيث يقبل اتصال من الشبكة. بدل نافذة الـ API، شغّل الأمر ده من مجلد backend:
   ```powershell
   E:\almas-tools\php\php.exe artisan serve --host=0.0.0.0 --port=8000
   ```
   وريڤرب بـ `--host=0.0.0.0` برضه. ولو جدار حماية ويندوز سألك، اسمح بالاتصال.
3. وصّل الموبايل بالكابل وفعّل USB Debugging، وبعدين شغّل:
   ```powershell
   cd "E:\معرض الكهربا\app"
   flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000/api/v1 --dart-define=WS_HOST=192.168.1.10 --dart-define=WS_PORT=8080 --dart-define=WS_SCHEME=ws --dart-define=REVERB_APP_KEY=<المفتاح>
   ```
> بناء أندرويد محتاج **Android Studio / Android SDK** متسطب. ولأن اسم المجلد عربي، لازم يكون السطر ده موجود في `app\android\gradle.properties`:
> `android.overridePathCheck=true`
>
> للتطبيق الحقيقي على السيرفر وبناء APK و iOS، شوف `docs\DEPLOYMENT.md`.

---

## سادساً: تشغيل الاختبارات (للتأكد إن كل حاجة سليمة)

```powershell
cd "E:\معرض الكهربا\backend"
E:\almas-tools\php\php.exe artisan test
```
اختبار كامل على MySQL بما فيه اختبارات التزامن:
```powershell
C:\xampp\mysql\bin\mysql.exe -u root -e "CREATE DATABASE IF NOT EXISTS almas_test CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci"
$env:DB_CONNECTION='mariadb'; $env:DB_DATABASE='almas_test'; E:\almas-tools\php\php.exe artisan test
```

---

## مشاكل شائعة وحلها

| المشكلة | الحل |
|---|---|
| التطبيق بيقول "لا يمكن الاتصال بالسيرفر" | تأكد إن `start-backend.bat` شغال ونوافذه مفتوحة. افتح `http://127.0.0.1:8000/api/v1/health` في المتصفح، المفروض يظهر `"success":true` |
| رسالة `SQLSTATE ... Connection refused` | MySQL مش شغال. شغّله من XAMPP Control Panel |
| `Address already in use` / المنفذ مستخدم | فيه نسخة قديمة شغالة. اقفل كل النوافذ السوداء وابدأ من جديد، أو اعمل Restart |
| الأيقونات مربعات فاضية | اضغط Ctrl + F5. ولو بنيت التطبيق بنفسك تأكد إنك استخدمت `build-web.bat` (فيه الإعداد اللازم للمجلد العربي) |
| الإشعارات مش بتوصل لحظياً | نافذة **WebSocket** أو **Queue** مقفولة، أو بنيت التطبيق بمفتاح قديم. شغّل `build-web.bat` تاني بعد أي تغيير في `REVERB_APP_KEY` |
| `Class ... not found` عند التشغيل | مجلد `backend\vendor` ناقص. شغّل `E:\almas-tools\bin\composer.cmd install` جوه backend |
| PHP بيقول extension مش موجود | PHP لازم يفضل في `E:\almas-tools` (مسار إنجليزي) |
| نسيت كلمة مرور حساب | سجّل دخول بالـ Super Admin ← المستخدمين ← تعديل ← كلمة مرور جديدة |

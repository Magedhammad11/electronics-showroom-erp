# ALMAS – النشر على VPS (Phase 15)

الهدف: Backend على `https://api.example.com`، WebSocket على `wss://ws.example.com`، نسخة الويب على `https://app.example.com`. استبدل `example.com` بالدومين الحقيقي.

## 0. المتطلبات

- VPS بنظام **Ubuntu 24.04 LTS** (حد أدنى 2 vCPU / 4GB RAM / 40GB SSD).
- سجلات DNS من نوع A تشير لعنوان السيرفر: `api`, `ws`, `app`.
- مستخدم sudo (لا تعمل بـ root مباشرة).

## 1. تثبيت الحزم

```bash
sudo apt update && sudo apt upgrade -y
sudo apt install -y nginx mysql-server supervisor git unzip curl ufw certbot python3-certbot-nginx \
  php8.3-fpm php8.3-cli php8.3-mysql php8.3-mbstring php8.3-xml php8.3-curl php8.3-zip \
  php8.3-bcmath php8.3-intl php8.3-gd php8.3-opcache
```

Composer:
```bash
php -r "copy('https://getcomposer.org/installer', 'composer-setup.php');"
php composer-setup.php --install-dir=/usr/local/bin --filename=composer
rm composer-setup.php
```

الجدار الناري (منفذ Reverb 8080 **غير** مفتوح للخارج، يمر عبر Nginx فقط):
```bash
sudo ufw allow OpenSSH
sudo ufw allow 'Nginx Full'
sudo ufw enable
```

## 2. قاعدة البيانات MySQL 8

```bash
sudo mysql_secure_installation
sudo mysql
```
```sql
CREATE DATABASE almas CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER 'almas'@'localhost' IDENTIFIED BY 'كلمة-مرور-قوية-طويلة';
GRANT ALL PRIVILEGES ON almas.* TO 'almas'@'localhost';
FLUSH PRIVILEGES;
```

## 3. رفع الكود وإعداد Laravel

```bash
sudo mkdir -p /var/www/almas && sudo chown $USER:www-data /var/www/almas
cd /var/www/almas
git clone <repo-url> .            # أو ارفع مجلد backend/ عبر scp/rsync
cd backend
composer install --no-dev --optimize-autoloader
cp .env.example .env
php artisan key:generate
php artisan reverb:install --no-interaction   # يولّد REVERB_APP_ID/KEY/SECRET إن لم تكن موجودة
nano .env   # DB_*, APP_URL, CORS_ALLOWED_ORIGINS, SUPER_ADMIN_*, FCM_* (انظر الجدول بالأسفل)
php artisan migrate --force
php artisan db:seed --force       # الأدوار + الصلاحيات + أول Super Admin فقط (بدون بيانات وهمية)
php artisan storage:link
php artisan config:cache && php artisan route:cache && php artisan event:cache
sudo chown -R www-data:www-data storage bootstrap/cache
sudo chmod -R 775 storage bootstrap/cache
```
بعد إنشاء الـ Super Admin **احذف** `SUPER_ADMIN_PASSWORD` من `.env` ثم `php artisan config:cache`.

| المتغير | القيمة في الإنتاج |
|---|---|
| `APP_ENV` / `APP_DEBUG` | `production` / `false` |
| `APP_URL` | `https://api.example.com` |
| `DB_CONNECTION` | `mysql` |
| `CORS_ALLOWED_ORIGINS` | `https://app.example.com` |
| `REVERB_HOST` / `REVERB_PORT` / `REVERB_SCHEME` | `127.0.0.1` / `8080` / `http` (النشر الداخلي من Laravel إلى Reverb) |
| `FCM_CREDENTIALS` | مسار ملف Service Account خارج مجلد المشروع، مثل `/etc/almas/fcm.json` (صلاحيات 640، مالك www-data) |
| `FCM_PROJECT_ID` | معرف مشروع Firebase |

## 4. Nginx + SSL

```bash
sudo cp /var/www/almas/deploy/nginx/almas.conf /etc/nginx/sites-available/almas.conf
sudo sed -i 's/example.com/yourdomain.com/g' /etc/nginx/sites-available/almas.conf
sudo ln -s /etc/nginx/sites-available/almas.conf /etc/nginx/sites-enabled/
sudo rm -f /etc/nginx/sites-enabled/default
# أصدر الشهادات أولاً (certbot يعدّل الإعداد مؤقتاً للتحقق):
sudo certbot certonly --nginx -d api.yourdomain.com -d app.yourdomain.com -d ws.yourdomain.com
sudo nginx -t && sudo systemctl reload nginx
```
التجديد التلقائي مفعّل افتراضياً (`systemctl list-timers | grep certbot`).

> عند استخدام شهادة واحدة لعدة نطاقات، عدّل مسارات `ssl_certificate` في الملف لتشير إلى `/etc/letsencrypt/live/api.yourdomain.com/`.

## 5. Queue Worker + Reverb (Supervisor)

```bash
sudo cp /var/www/almas/deploy/supervisor/almas.conf /etc/supervisor/conf.d/almas.conf
sudo supervisorctl reread && sudo supervisorctl update
sudo supervisorctl status
```
- `almas-queue`: يرسل أحداث WebSocket والإشعارات Push (FCM).
- `almas-reverb`: خادم WebSocket على `127.0.0.1:8080` خلف `wss://ws.yourdomain.com`.

## 6. Laravel Scheduler

```bash
sudo crontab -u www-data -e
```
```
* * * * * cd /var/www/almas/backend && php artisan schedule:run >> /dev/null 2>&1
```
المهام المجدولة: حذف مفاتيح Idempotency القديمة، حذف التوكنات المنتهية، تنظيف الـ jobs الفاشلة.

## 7. النسخ الاحتياطي (قاعدة البيانات + الملفات)

```bash
sudo install -m 750 /var/www/almas/deploy/backup/almas-backup.sh /usr/local/bin/almas-backup
sudo bash -c 'cat > /root/.my.cnf <<EOF
[mysqldump]
user=almas
password=كلمة-مرور-قاعدة-البيانات
EOF'
sudo chmod 600 /root/.my.cnf
sudo crontab -e
```
```
30 2 * * * /usr/local/bin/almas-backup >> /var/log/almas-backup.log 2>&1
```
يحتفظ بآخر 14 يوماً في `/var/backups/almas`. **انسخها خارج السيرفر** (rclone إلى S3/Google Drive أو سيرفر آخر).

الاسترجاع:
```bash
gunzip < /var/backups/almas/db/almas-YYYYMMDD-HHMMSS.sql.gz | mysql almas
tar -xzf /var/backups/almas/files/storage-YYYYMMDD-HHMMSS.tar.gz -C /var/www/almas/backend/storage/app
```

## 8. نشر تحديث جديد

```bash
cd /var/www/almas && git pull
cd backend
php artisan down
composer install --no-dev --optimize-autoloader
php artisan migrate --force
php artisan db:seed --class=RolesAndPermissionsSeeder --force   # يضيف الصلاحيات الجديدة فقط
php artisan config:cache && php artisan route:cache && php artisan event:cache
php artisan queue:restart && php artisan reverb:restart
php artisan up
```

## 9. بناء تطبيقات Flutter

كل النسخ تتصل بنفس الـ API. القيم تُمرر وقت البناء (لا توجد أي أسرار سيرفر داخل التطبيق — مفتاح Reverb العام فقط):

```bash
cd app
DEFINES="--dart-define=API_BASE_URL=https://api.yourdomain.com/api/v1 \
  --dart-define=WS_HOST=ws.yourdomain.com --dart-define=WS_PORT=443 --dart-define=WS_SCHEME=wss \
  --dart-define=REVERB_APP_KEY=<REVERB_APP_KEY>"
```

**Web** (كمبيوتر المعرض):
```bash
flutter build web --release $DEFINES
rsync -a --delete build/web/ user@server:/var/www/almas/web/
```

**Android (APK / Play Store AAB)** — يتطلب Android SDK ومفتاح توقيع:
```bash
keytool -genkey -v -keystore ~/almas-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias almas
# أنشئ app/android/key.properties (لا ترفعه إلى git) ثم:
flutter build apk --release $DEFINES --dart-define=FIREBASE_ENABLED=true
flutter build appbundle --release $DEFINES --dart-define=FIREBASE_ENABLED=true
```
الناتج: `build/app/outputs/flutter-apk/app-release.apk` و `build/app/outputs/bundle/release/app-release.aab`.

**iOS** — يتطلب جهاز Mac + Xcode + حساب Apple Developer:
```bash
cd ios && pod install && cd ..
flutter build ipa --release $DEFINES --dart-define=FIREBASE_ENABLED=true
```
ثم ارفع `build/ios/ipa/*.ipa` عبر Transporter أو Xcode Organizer إلى App Store Connect/TestFlight.

تفاصيل تفعيل Push (google-services.json / GoogleService-Info.plist / مفتاح APNs) في `docs/FLUTTER.md`.

## 10. فحص ما بعد النشر

```bash
curl -s https://api.yourdomain.com/api/v1/health      # {"success":true,...}
sudo supervisorctl status                              # almas-queue و almas-reverb = RUNNING
php artisan about --only=environment
```
ثم: تسجيل دخول Super Admin من نسخة الويب ← إنشاء مدير وفني ومندوب ← تصنيف ومنتج برصيد ← طلب من الفني ← موافقة المدير (يجب أن يظهر الإشعار لحظياً عند الفني).

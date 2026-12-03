# ALMAS – Flutter client (`app/`)

One Flutter codebase for **Android, iOS and Web** (web runs on the showroom PC).
Material 3 (`package:material_ui`, Flutter 3.50), Riverpod 3 (hand-written Notifiers, no codegen), GoRouter, Dio,
own Pusher-protocol (v7) client for Laravel Reverb, Arabic (default, RTL) + English, light/dark themes.

The contract is `docs/API.md`; the client renders order buttons **only** from `allowed_actions`, routes by
`user.role.name` / `user.permissions`, and never decides prices or business rules.

---

## 1. Requirements

- Flutter **3.50** / Dart **3.14** on PATH (`flutter doctor`).
- Android: Android Studio + SDK (min SDK = `flutter.minSdkVersion`).
- iOS: macOS + Xcode + CocoaPods.
- A running backend (`backend/`): `php artisan serve` (API) and `php artisan reverb:start` (WebSocket).

> **Non-ASCII project path.** The project lives under `E:\معرض الكهربا` (Arabic + space).
> - `android/gradle.properties` already sets `android.overridePathCheck=true` so Gradle accepts it.
> - Flutter's icon tree-shaker (`font-subset`) cannot write to non-ASCII paths on Windows, so **release builds
>   must pass `--no-tree-shake-icons`** (adds ~1.5 MB of Material icon font), e.g.
>   `flutter build web --release --no-tree-shake-icons ...`. Alternative: build from an ASCII path
>   (`subst X: "E:\معرض الكهربا"` then `cd X:\app`) to keep icon tree-shaking.

```bash
cd app
flutter pub get
flutter gen-l10n        # regenerates lib/localization/generated from the ARB files
```

## 2. Configuration (`--dart-define`)

| Define | Default | Meaning |
|---|---|---|
| `API_BASE_URL` | `http://127.0.0.1:8000/api/v1` | REST base URL |
| `WS_HOST` | `127.0.0.1` | Reverb host |
| `WS_PORT` | `8080` | Reverb port |
| `WS_SCHEME` | `ws` | `ws` or `wss` |
| `REVERB_APP_KEY` | `almas-local-key` | Reverb app key (`REVERB_APP_KEY` in backend `.env`) |
| `FIREBASE_ENABLED` | `false` | Enable FCM push (Android/iOS only, see §5) |

Derived values:
- WebSocket: `{WS_SCHEME}://{WS_HOST}:{WS_PORT}/app/{REVERB_APP_KEY}?protocol=7&client=dart&version=1.0`
- Private-channel auth: `{API origin}/api/broadcasting/auth` (e.g. `http://127.0.0.1:8000/api/broadcasting/auth`).

Tip: keep the defines in a file and pass `--dart-define-from-file=env/local.json`:

```json
{ "API_BASE_URL": "http://192.168.1.10:8000/api/v1", "WS_HOST": "192.168.1.10", "WS_PORT": "8080",
  "WS_SCHEME": "ws", "REVERB_APP_KEY": "almas-local-key", "FIREBASE_ENABLED": "false" }
```

## 3. Run locally

```bash
# Web (showroom PC) – Chrome
flutter run -d chrome --web-port 5000 \
  --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1 --dart-define=WS_HOST=127.0.0.1

# Android emulator (host machine is 10.0.2.2 from the emulator)
flutter run -d emulator-5554 \
  --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1 --dart-define=WS_HOST=10.0.2.2

# Physical phone on the same Wi-Fi (start Laravel with --host=0.0.0.0)
flutter run -d <device-id> \
  --dart-define=API_BASE_URL=http://192.168.1.10:8000/api/v1 --dart-define=WS_HOST=192.168.1.10

# iOS simulator (macOS)
flutter run -d "iPhone 16" --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

Notes:
- **Web/CORS**: the backend must allow the web origin and the headers `Authorization`, `Accept-Language`,
  `Idempotency-Key`, `Content-Type`, and expose `Content-Disposition` (CSV file names) and `Idempotent-Replayed`.
  Product/category images under `/storage` also need CORS for the CanvasKit renderer.
- **Plain http**: Android *debug* builds allow cleartext (`src/debug/AndroidManifest.xml`); release builds require
  `https`/`wss`. iOS allows local-network http (`NSAllowsLocalNetworking`); use https in production.
- USB barcode scanners work as keyboards: in **POS** the focused field accepts the code + Enter.
- The camera scanner (`mobile_scanner`) works on Android/iOS and on web (HTTPS or localhost only).

## 4. Build

All release commands below assume `--no-tree-shake-icons` is added while the project path is non-ASCII (§1).

```bash
# Android APK (sideload) and AAB (Play Store)
flutter build apk --release --no-tree-shake-icons --dart-define-from-file=env/prod.json
flutter build appbundle --release --no-tree-shake-icons --dart-define-from-file=env/prod.json
```
Configure release signing in `android/app/build.gradle.kts` (`signingConfigs { create("release") {...} }`
with a keystore) – the template still signs release builds with the debug key.

```bash
# iOS (on macOS)
cd ios && pod install && cd ..
flutter build ipa --release --dart-define-from-file=env/prod.json
# then upload build/ios/ipa/*.ipa with Transporter / Xcode Organizer
```
Set the bundle id / team in Xcode (`Runner` target → Signing & Capabilities).

```bash
# Web (showroom PC) – static files in build/web
flutter build web --release --no-tree-shake-icons \
  --dart-define=API_BASE_URL=https://erp.example.com/api/v1 \
  --dart-define=WS_HOST=erp.example.com --dart-define=WS_PORT=443 --dart-define=WS_SCHEME=wss \
  --dart-define=REVERB_APP_KEY=<prod-key>
```
Serve `build/web` with Nginx (`try_files $uri $uri/ /index.html;` so deep links like `/manager/orders/55` work).

## 5. Push notifications (FCM) – optional

Push is behind `PushNotificationService`. With `FIREBASE_ENABLED=false` (default) it is a no-op and the app
builds/runs without any Firebase project. FCM is used **only** for delivery of notifications (no Firestore/Auth/Storage).
When enabled (Android/iOS, never web) the app calls `Firebase.initializeApp()` **without options**, so the native
config files are used; on login it registers the token with `POST /auth/device-tokens` (`token`, `platform`), on
token refresh it re-registers, and on logout it calls `DELETE /auth/device-tokens` before revoking the API token.

**Android**
1. Firebase console → add Android app with id `com.almas.almas` → download `google-services.json` into `app/android/app/`.
2. `android/settings.gradle.kts` → in `plugins { }` add
   `id("com.google.gms.google-services") version "4.4.2" apply false`.
3. `android/app/build.gradle.kts` → in `plugins { }` add `id("com.google.gms.google-services")`.
4. Build with `--dart-define=FIREBASE_ENABLED=true`. (`POST_NOTIFICATIONS` is already declared for Android 13+.)

**iOS**
1. Firebase console → add iOS app with the bundle id from Xcode → download `GoogleService-Info.plist` and add it to
   `ios/Runner` in Xcode (target *Runner*, "Copy items if needed").
2. Xcode → Runner → Signing & Capabilities → add **Push Notifications** and **Background Modes → Remote notifications**
   (`UIBackgroundModes/remote-notification` is already in `Info.plist`).
3. Apple Developer → Keys → create an **APNs Auth Key (.p8)**; Firebase console → Project settings → Cloud Messaging →
   Apple app configuration → upload the key (Key ID + Team ID).
4. Build with `--dart-define=FIREBASE_ENABLED=true`.

**Backend**: configure the FCM service account (HTTP v1) as described in the backend docs.

## 6. Verification commands

```bash
flutter analyze          # no errors / warnings
flutter test             # unit + widget tests (fakes only in tests)
flutter build web --release --no-tree-shake-icons
```

## 7. Folder structure (`app/lib`)

```
main.dart / app.dart        bootstrap (SharedPreferences, ProviderScope), MaterialApp.router, themes, locales
config/                     AppConfig (dart-defines), theme/ (AppColors, AppTheme – navy/gold/ice-blue, Cairo)
constants/                  order statuses & actions, permissions, roles, inventory types, payment methods, keys
core/utils/                 tolerant JSON readers, intl formatters, debouncer, canonical JSON, url launcher
core/platform/              file_saver (web download / mobile save + share) via conditional imports
network/                    ApiClient (Dio), interceptors (Bearer, Accept, Accept-Language, 401), ApiException,
                            ApiResponse + pagination meta, IdempotencyKeyHolder / IdempotencyRegistry
models/                     hand-written models (User, Role, Category, Product, Order, Invoice, InventoryTransaction,
                            AppNotification, dashboards, reports, settings, audit log, realtime events, cart)
services/                   token storage (flutter_secure_storage), realtime/ (Pusher v7 client over
                            web_socket_channel + broadcasting authorizer), push/ (FCM abstraction), pdf/ (invoice + label)
repositories/               one per API area (auth, products, categories, inventory, orders, pos, invoices,
                            notifications, dashboards, reports, users, roles/settings/audit)
providers/                  Riverpod: core (Dio, repos), auth session, locale/theme, realtime stream,
                            unread notifications, carts, dashboards (live refresh), lookups
router/                     GoRouter (role shells), pure redirect guard (role + permission), nav items, paths
localization/               arb/app_ar.arb + app_en.arb, generated/, l10n.dart (status/action/type labels)
shared/                     layout (AppShell: side menu ≥ 900px, bottom navigation on phones), widgets
                            (paged list, dialogs, KPI cards, status chips, scanner, pickers), utils (image picking)
features/
  authentication/           splash, login, profile, change password
  manager/                  dashboard
  orders/                   list (tabs + search), detail (timeline, customer, actions from allowed_actions)
  products/                 products, form, detail (QR + barcode, label PDF), categories
  inventory/                stock overview, stock-in / adjust dialogs, transactions log
  pos/                      POS (search, USB scanner + camera, cart, discount if pos.discount, Cash/InstaPay label)
  invoices/                 list, detail, PDF print / reprint / share, cancel, history
  reports/                  summary + sales chart, best selling, low stock, movement, technicians, delivery, CSV
  users/                    users list/form, roles & permissions
  settings/                 store settings, audit logs
  technician/               home, catalog, cart, create order (Idempotency-Key), my orders
  delivery/                 home, assigned orders, confirm delivery (photo + signature, multipart)
  notifications/            list, mark read / all read (badge + live banners in AppShell)
```

Realtime: after login the app connects to Reverb, subscribes to `private-user.{id}` and, with `orders.view_all`,
`private-managers`; `notification.created`, `order.created`, `order.updated`, `inventory.updated` refresh the
affected screens (dashboards debounce, lists and detail pages re-fetch). Auto-reconnect uses exponential backoff
(1s → 30s) and re-subscribes every channel.

Idempotency: `POST /orders` and `POST /pos/checkout` always send `Idempotency-Key`; approve / reject / cancel /
assign-delivery / delivery-status / confirm-delivery / order invoice / invoice cancel / stock-in / adjust send it
too. The same key is reused when the user retries the same payload after a network error, timeout, 5xx or
`IDEMPOTENCY_IN_PROGRESS`; a new key is generated after success, after any other server rejection, or when the
payload changes.

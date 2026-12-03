import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../network/api_client.dart';
import '../network/idempotency.dart';
import '../network/interceptors.dart';
import '../services/push/firebase_push_notification_service.dart';
import '../services/push/push_notification_service.dart';
import '../services/token_storage.dart';
import 'auth_provider.dart';
import 'preferences_providers.dart';
import 'repository_providers.dart';

final appConfigProvider = Provider<AppConfig>((ref) => AppConfig.fromEnvironment());

/// Overridden in `main()` with the loaded instance.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider must be overridden'),
);

final tokenStorageProvider = Provider<TokenStorage>((ref) => SecureTokenStorage());

/// In-memory copy of the Bearer token read synchronously by the interceptor.
class SessionToken {
  String? value;
}

final sessionTokenProvider = Provider<SessionToken>((ref) => SessionToken());

final dioProvider = Provider<Dio>((ref) {
  final config = ref.watch(appConfigProvider);
  final session = ref.watch(sessionTokenProvider);
  final dio = Dio(
    BaseOptions(
      baseUrl: config.apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: kIsWeb ? null : const Duration(seconds: 60),
      headers: {'Accept': 'application/json'},
    ),
  );
  dio.interceptors.addAll([
    ApiHeadersInterceptor(
      tokenReader: () => session.value,
      localeReader: () => ref.read(localeProvider).languageCode,
    ),
    UnauthorizedInterceptor(
      () => ref.read(authControllerProvider.notifier).handleUnauthorized(),
    ),
  ]);
  ref.onDispose(dio.close);
  return dio;
});

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient(ref.watch(dioProvider)));

/// One idempotency holder per logical operation (see [IdempotencyRegistry]).
final idempotencyRegistryProvider = Provider<IdempotencyRegistry>((ref) => IdempotencyRegistry());

/// FCM only when FIREBASE_ENABLED=true and not on web; otherwise a no-op.
final pushServiceProvider = Provider<PushNotificationService>((ref) {
  final config = ref.watch(appConfigProvider);
  if (!config.firebaseEnabled || kIsWeb) return const NoopPushNotificationService();
  return FirebasePushNotificationService(
    registrar: ref.watch(authRepositoryProvider),
    storage: ref.watch(tokenStorageProvider),
  );
});

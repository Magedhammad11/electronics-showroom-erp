/// Push notifications abstraction (FCM is only a delivery channel).
///
/// [NoopPushNotificationService] is used unless the app is built with
/// `--dart-define=FIREBASE_ENABLED=true` on Android/iOS.
abstract class PushNotificationService {
  /// Initializes the provider SDK (no-op when disabled).
  Future<void> initialize();

  /// Obtains the device token and registers it with `POST /auth/device-tokens`.
  Future<void> registerForUser();

  /// Removes the device token with `DELETE /auth/device-tokens` (call before
  /// the API token is revoked).
  Future<void> unregister();
}

class NoopPushNotificationService implements PushNotificationService {
  const NoopPushNotificationService();

  @override
  Future<void> initialize() async {}

  @override
  Future<void> registerForUser() async {}

  @override
  Future<void> unregister() async {}
}

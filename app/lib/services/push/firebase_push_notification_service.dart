import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../token_storage.dart';
import 'push_notification_service.dart';

/// Registers / unregisters a device token with the backend.
abstract class DeviceTokenRegistrar {
  Future<void> registerDeviceToken(String token, String platform);
  Future<void> deleteDeviceToken(String token);
}

/// FCM implementation. Uses `Firebase.initializeApp()` WITHOUT options so the
/// native `google-services.json` / `GoogleService-Info.plist` are used.
class FirebasePushNotificationService implements PushNotificationService {
  FirebasePushNotificationService({required this.registrar, required this.storage});

  final DeviceTokenRegistrar registrar;
  final TokenStorage storage;

  bool _ready = false;
  StreamSubscription<String>? _refreshSub;

  String get _platform =>
      defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';

  @override
  Future<void> initialize() async {
    if (_ready) return;
    try {
      await Firebase.initializeApp();
      _ready = true;
    } catch (e) {
      debugPrint('Push disabled: Firebase init failed: $e');
    }
  }

  @override
  Future<void> registerForUser() async {
    if (!_ready) return;
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();
      // The backend sends through FCM HTTP v1 with classic registration
      // tokens, so the token API is used on purpose (the newer
      // register()/onRegistered API yields an installation id instead).
      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (token != null) await _register(token);
      await _refreshSub?.cancel();
      // ignore: deprecated_member_use
      _refreshSub = messaging.onTokenRefresh.listen(_register);
    } catch (e) {
      debugPrint('Push registration failed: $e');
    }
  }

  Future<void> _register(String token) async {
    await registrar.registerDeviceToken(token, _platform);
    await storage.writePushToken(token);
  }

  @override
  Future<void> unregister() async {
    await _refreshSub?.cancel();
    _refreshSub = null;
    if (!_ready) return;
    try {
      final token = await storage.readPushToken();
      if (token != null) await registrar.deleteDeviceToken(token);
      await storage.writePushToken(null);
      // ignore: deprecated_member_use
      await FirebaseMessaging.instance.deleteToken();
    } catch (e) {
      debugPrint('Push unregister failed: $e');
    }
  }
}

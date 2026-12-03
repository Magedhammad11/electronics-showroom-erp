import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user.dart';
import '../network/api_exception.dart';
import 'core_providers.dart';
import 'repository_providers.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthState {
  const AuthState({required this.status, this.user, this.restoreError});

  const AuthState.unknown() : this(status: AuthStatus.unknown);
  const AuthState.unauthenticated() : this(status: AuthStatus.unauthenticated);
  const AuthState.authenticated(User user) : this(status: AuthStatus.authenticated, user: user);

  final AuthStatus status;
  final User? user;

  /// Set when restoring the session failed for a non-auth reason (offline).
  final ApiException? restoreError;

  bool get isAuthenticated => status == AuthStatus.authenticated && user != null;
}

/// Session lifecycle: restore (splash) → login → logout / 401.
class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    scheduleMicrotask(restore);
    return const AuthState.unknown();
  }

  /// Restores the stored token and validates it with `GET /auth/me`.
  Future<void> restore() async {
    final storage = ref.read(tokenStorageProvider);
    final token = await storage.readToken();
    if (token == null || token.isEmpty) {
      state = const AuthState.unauthenticated();
      return;
    }
    ref.read(sessionTokenProvider).value = token;
    if (state.restoreError != null) state = const AuthState.unknown();
    try {
      final user = await ref.read(authRepositoryProvider).me();
      state = AuthState.authenticated(user);
      unawaited(_registerPush());
    } on ApiException catch (e) {
      if (e.isUnauthenticated || e.code == ApiErrorCode.accountInactive) {
        await _clearSession();
        state = const AuthState.unauthenticated();
      } else {
        state = AuthState(status: AuthStatus.unknown, restoreError: e);
      }
    }
  }

  Future<void> login({required String login, required String password}) async {
    final result = await ref.read(authRepositoryProvider).login(
      login: login.trim(),
      password: password,
      deviceName: _deviceName(),
    );
    await ref.read(tokenStorageProvider).writeToken(result.token);
    ref.read(sessionTokenProvider).value = result.token;
    state = AuthState.authenticated(result.user);
    unawaited(_registerPush());
  }

  Future<void> refreshUser() async {
    final user = await ref.read(authRepositoryProvider).me();
    state = AuthState.authenticated(user);
  }

  Future<void> changePassword({
    required String currentPassword,
    required String password,
    required String confirmation,
  }) => ref.read(authRepositoryProvider).changePassword(
    currentPassword: currentPassword,
    password: password,
    passwordConfirmation: confirmation,
  );

  Future<void> logout() async {
    try {
      await ref.read(pushServiceProvider).unregister();
      await ref.read(authRepositoryProvider).logout();
    } catch (_) {
      // Logging out locally must always succeed.
    }
    await _clearSession();
    state = const AuthState.unauthenticated();
  }

  /// Called by the Dio interceptor on HTTP 401.
  void handleUnauthorized() {
    if (state.status == AuthStatus.unauthenticated) return;
    unawaited(_clearSession());
    state = const AuthState.unauthenticated();
  }

  Future<void> _registerPush() async {
    final push = ref.read(pushServiceProvider);
    await push.initialize();
    await push.registerForUser();
  }

  Future<void> _clearSession() async {
    ref.read(sessionTokenProvider).value = null;
    ref.read(idempotencyRegistryProvider).clear();
    await ref.read(tokenStorageProvider).clearToken();
  }

  static String _deviceName() {
    if (kIsWeb) return 'almas-web';
    return 'almas-${defaultTargetPlatform.name}';
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(AuthController.new);

/// The logged-in user (or null).
final currentUserProvider = Provider<User?>(
  (ref) => ref.watch(authControllerProvider.select((s) => s.user)),
);

/// Permission check helper for widgets.
final permissionsProvider = Provider<Set<String>>(
  (ref) => ref.watch(currentUserProvider)?.permissions.toSet() ?? const <String>{},
);

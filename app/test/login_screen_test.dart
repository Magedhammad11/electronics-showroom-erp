import 'package:almas/features/authentication/login_screen.dart';
import 'package:almas/localization/l10n.dart';
import 'package:almas/models/user.dart';
import 'package:almas/network/api_exception.dart';
import 'package:almas/providers/auth_provider.dart';
import 'package:almas/providers/core_providers.dart';
import 'package:almas/providers/preferences_providers.dart';
import 'package:almas/providers/repository_providers.dart';
import 'package:almas/repositories/auth_repository.dart';
import 'package:almas/services/push/push_notification_service.dart';
import 'package:almas/services/token_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';

/// Mocked repository (no network).
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.error});

  final ApiException? error;
  final calls = <(String, String, String)>[];

  @override
  Future<LoginResult> login({required String login, required String password, required String deviceName}) async {
    calls.add((login, password, deviceName));
    if (error != null) throw error!;
    return LoginResult(token: 'token-abc', user: User.fromJson(userJson()));
  }

  @override
  Future<User> me() async => throw const ApiException(code: ApiErrorCode.unauthenticated, message: '', statusCode: 401);

  @override
  Future<void> logout() async {}

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) async {}

  @override
  Future<void> registerDeviceToken(String token, String platform) async {}

  @override
  Future<void> deleteDeviceToken(String token) async {}
}

Future<ProviderContainer> _pumpLogin(WidgetTester tester, FakeAuthRepository repo, MemoryTokenStorage storage) async {
  SharedPreferences.setMockInitialValues({'almas.locale': 'en'});
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      tokenStorageProvider.overrideWithValue(storage),
      authRepositoryProvider.overrideWithValue(repo),
      pushServiceProvider.overrideWithValue(const NoopPushNotificationService()),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: const Locale('en'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
        home: const LoginScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {
  testWidgets('validates required fields', (tester) async {
    final repo = FakeAuthRepository();
    await _pumpLogin(tester, repo, MemoryTokenStorage());
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();
    expect(find.text('Required'), findsNWidgets(2));
    expect(repo.calls, isEmpty);
  });

  testWidgets('logs in with email/phone + password and stores the token', (tester) async {
    final repo = FakeAuthRepository();
    final storage = MemoryTokenStorage();
    final container = await _pumpLogin(tester, repo, storage);
    expect(container.read(authControllerProvider).status, AuthStatus.unauthenticated);

    await tester.enterText(find.byKey(const Key('login_field')), ' 01000000000 ');
    await tester.enterText(find.byKey(const Key('password_field')), 'secret123');
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();

    expect(repo.calls.single.$1, '01000000000');
    expect(repo.calls.single.$2, 'secret123');
    expect(repo.calls.single.$3, startsWith('almas-'));
    expect(await storage.readToken(), 'token-abc');
    expect(container.read(sessionTokenProvider).value, 'token-abc');
    final auth = container.read(authControllerProvider);
    expect(auth.status, AuthStatus.authenticated);
    expect(auth.user!.roleName, 'technician');
  });

  testWidgets('shows the server error message', (tester) async {
    final repo = FakeAuthRepository(
      error: const ApiException(code: ApiErrorCode.validation, message: 'Invalid credentials', statusCode: 422),
    );
    await _pumpLogin(tester, repo, MemoryTokenStorage());
    await tester.enterText(find.byKey(const Key('login_field')), 'ahmed@almas.local');
    await tester.enterText(find.byKey(const Key('password_field')), 'wrong');
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login_error')), findsOneWidget);
    expect(find.text('Invalid credentials'), findsOneWidget);
  });

  testWidgets('language toggle switches to Arabic and persists it', (tester) async {
    final container = await _pumpLogin(tester, FakeAuthRepository(), MemoryTokenStorage());
    await tester.tap(find.byKey(const Key('toggle_language')));
    await tester.pumpAndSettle();
    expect(container.read(localeProvider).languageCode, 'ar');
    expect(container.read(sharedPreferencesProvider).getString('almas.locale'), 'ar');
  });
}

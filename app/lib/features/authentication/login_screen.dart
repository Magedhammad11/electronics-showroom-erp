import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/theme/app_colors.dart';
import '../../localization/l10n.dart';
import '../../network/api_exception.dart';
import '../../providers/auth_provider.dart';
import '../../router/route_guard.dart';
import '../../shared/widgets/brand_logo.dart';
import 'widgets/preference_toggles.dart';

/// Login with email or phone + password.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _login = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  ApiException? _error;

  @override
  void dispose() {
    _login.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).login(
        login: _login.text,
        password: _password.text,
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } catch (_) {
      if (mounted) {
        setState(() => _error = const ApiException(code: ApiErrorCode.unknown, message: ''));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final auth = ref.watch(authControllerProvider);
    final noAccess = auth.isAuthenticated && homeFor(auth.user!) == null;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: theme.brightness == Brightness.dark
                ? const [AppColors.navyDark, Color(0xFF050D18)]
                : const [AppColors.navy, AppColors.navyLight],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              const PositionedDirectional(top: 8, end: 8, child: PreferenceToggles(onDark: true)),
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Card(
                      elevation: 8,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                        child: Form(
                          key: _form,
                          child: AutofillGroup(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Center(child: BrandLogo(size: 64, vertical: true)),
                                const SizedBox(height: 20),
                                Text(
                                  l.loginTitle,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  l.loginSubtitle,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.outline),
                                ),
                                const SizedBox(height: 24),
                                TextFormField(
                                  key: const Key('login_field'),
                                  controller: _login,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.username, AutofillHints.email],
                                  decoration: InputDecoration(
                                    labelText: l.loginField,
                                    prefixIcon: const Icon(Icons.person_outline),
                                    errorText: _error?.fieldError('login'),
                                  ),
                                  validator: (v) => (v == null || v.trim().isEmpty) ? l.fieldRequired : null,
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  key: const Key('password_field'),
                                  controller: _password,
                                  obscureText: _obscure,
                                  textInputAction: TextInputAction.done,
                                  autofillHints: const [AutofillHints.password],
                                  onFieldSubmitted: (_) => _submit(),
                                  decoration: InputDecoration(
                                    labelText: l.password,
                                    prefixIcon: const Icon(Icons.lock_outline),
                                    errorText: _error?.fieldError('password'),
                                    suffixIcon: IconButton(
                                      tooltip: _obscure ? l.showPassword : l.hidePassword,
                                      icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                      onPressed: () => setState(() => _obscure = !_obscure),
                                    ),
                                  ),
                                  validator: (v) => (v == null || v.isEmpty) ? l.fieldRequired : null,
                                ),
                                if (_error != null || noAccess) ...[
                                  const SizedBox(height: 14),
                                  Container(
                                    key: const Key('login_error'),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.errorContainer,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      noAccess ? l.noAccessArea : l.errorMessage(_error),
                                      style: TextStyle(color: theme.colorScheme.onErrorContainer),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 22),
                                FilledButton(
                                  key: const Key('login_submit'),
                                  onPressed: _busy ? null : _submit,
                                  child: _busy
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(strokeWidth: 2.5),
                                        )
                                      : Text(l.login),
                                ),
                                if (noAccess)
                                  TextButton(
                                    onPressed: () => ref.read(authControllerProvider.notifier).logout(),
                                    child: Text(l.logout),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

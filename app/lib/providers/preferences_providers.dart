import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

import '../constants/app_constants.dart';
import 'core_providers.dart';

const supportedLocales = <Locale>[Locale('ar'), Locale('en')];

/// App language (Arabic default), persisted in shared_preferences.
class LocaleController extends Notifier<Locale> {
  @override
  Locale build() {
    final code = ref.watch(sharedPreferencesProvider).getString(StorageKeys.locale);
    return code == 'en' ? const Locale('en') : const Locale('ar');
  }

  Future<void> setLocale(Locale locale) async {
    state = Locale(locale.languageCode);
    await ref.read(sharedPreferencesProvider).setString(StorageKeys.locale, locale.languageCode);
  }

  Future<void> toggle() =>
      setLocale(state.languageCode == 'ar' ? const Locale('en') : const Locale('ar'));
}

final localeProvider = NotifierProvider<LocaleController, Locale>(LocaleController.new);

/// Light / dark / system theme, persisted.
class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final raw = ref.watch(sharedPreferencesProvider).getString(StorageKeys.themeMode);
    return switch (raw) {
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => ThemeMode.light,
    };
  }

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    await ref.read(sharedPreferencesProvider).setString(StorageKeys.themeMode, mode.name);
  }

  Future<void> toggle() => setMode(state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
}

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

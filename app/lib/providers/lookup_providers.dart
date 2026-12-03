import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/app_constants.dart';
import '../models/app_settings.dart';
import '../models/category.dart';
import 'auth_provider.dart';
import 'repository_providers.dart';

/// Active categories for filters/dropdowns.
final categoriesLookupProvider = FutureProvider.autoDispose<List<Category>>((ref) {
  ref.watch(currentUserProvider.select((u) => u?.id));
  return ref.watch(categoryRepositoryProvider).all(status: RecordStatus.active);
});

/// All categories (including inactive) for the product form.
final allCategoriesProvider = FutureProvider.autoDispose<List<Category>>(
  (ref) => ref.watch(categoryRepositoryProvider).all(),
);

/// Showroom name for the white-label header (`GET /settings/public`, works
/// before login). Empty string when unavailable → widgets show the app title.
final storeNameProvider = FutureProvider<String>((ref) async {
  try {
    return await ref.watch(settingsRepositoryProvider).publicStoreName();
  } catch (_) {
    return '';
  }
});

/// `GET /settings` (readable by every logged-in user).
final appSettingsProvider = FutureProvider.autoDispose<AppSettings>(
  (ref) => ref.watch(settingsRepositoryProvider).get(),
);

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/realtime_event.dart';
import 'auth_provider.dart';
import 'realtime_providers.dart';
import 'repository_providers.dart';

/// Unread notifications badge (`GET /notifications/unread-count`), bumped
/// live by `notification.created`.
class UnreadCountNotifier extends AsyncNotifier<int> {
  @override
  Future<int> build() async {
    final userId = ref.watch(currentUserProvider.select((u) => u?.id));
    if (userId == null) return 0;
    ref.listen<AsyncValue<RealtimeEvent>>(realtimeEventsProvider, (previous, next) {
      final event = next.value;
      if (event != null && event.isNotification && !identical(previous?.value, event)) {
        state = AsyncData((state.value ?? 0) + 1);
      }
    });
    return ref.read(notificationRepositoryProvider).unreadCount();
  }

  Future<void> reload() async {
    try {
      final count = await ref.read(notificationRepositoryProvider).unreadCount();
      state = AsyncData(count);
    } catch (_) {}
  }

  Future<void> markRead(int id) async {
    await ref.read(notificationRepositoryProvider).markRead(id);
    final current = state.value ?? 0;
    state = AsyncData(current > 0 ? current - 1 : 0);
  }

  Future<void> markAllRead() async {
    await ref.read(notificationRepositoryProvider).markAllRead();
    state = const AsyncData(0);
  }
}

final unreadCountProvider = AsyncNotifierProvider<UnreadCountNotifier, int>(
  UnreadCountNotifier.new,
);

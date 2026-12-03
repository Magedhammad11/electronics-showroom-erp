import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/dashboard.dart';
import '../models/realtime_event.dart';
import 'realtime_providers.dart';
import 'repository_providers.dart';

/// Base for dashboards that silently refresh (debounced) on realtime events.
abstract class _LiveDashboard<T> extends AsyncNotifier<T> {
  Timer? _debounce;

  Future<T> fetch();

  bool shouldRefresh(RealtimeEvent event);

  @override
  Future<T> build() async {
    ref.listen<AsyncValue<RealtimeEvent>>(realtimeEventsProvider, (previous, next) {
      final event = next.value;
      if (event == null || identical(previous?.value, event) || !shouldRefresh(event)) return;
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 700), refreshSilently);
    });
    ref.onDispose(() => _debounce?.cancel());
    return fetch();
  }

  /// Re-fetches keeping the current data on screen.
  Future<void> refreshSilently() async {
    try {
      final data = await fetch();
      if (ref.mounted) state = AsyncData(data);
    } catch (_) {
      // Keep showing the last data; the user can pull to refresh.
    }
  }
}

class ManagerDashboardNotifier extends _LiveDashboard<ManagerDashboard> {
  @override
  Future<ManagerDashboard> fetch() => ref.read(dashboardRepositoryProvider).manager();

  @override
  bool shouldRefresh(RealtimeEvent event) => event.isOrderEvent || event.isInventory;
}

class TechnicianDashboardNotifier extends _LiveDashboard<RoleDashboard> {
  @override
  Future<RoleDashboard> fetch() => ref.read(dashboardRepositoryProvider).technician();

  @override
  bool shouldRefresh(RealtimeEvent event) => event.isOrderEvent;
}

class DeliveryDashboardNotifier extends _LiveDashboard<RoleDashboard> {
  @override
  Future<RoleDashboard> fetch() => ref.read(dashboardRepositoryProvider).delivery();

  @override
  bool shouldRefresh(RealtimeEvent event) => event.isOrderEvent;
}

final managerDashboardProvider =
    AsyncNotifierProvider.autoDispose<ManagerDashboardNotifier, ManagerDashboard>(ManagerDashboardNotifier.new);

final technicianDashboardProvider =
    AsyncNotifierProvider.autoDispose<TechnicianDashboardNotifier, RoleDashboard>(TechnicianDashboardNotifier.new);

final deliveryDashboardProvider =
    AsyncNotifierProvider.autoDispose<DeliveryDashboardNotifier, RoleDashboard>(DeliveryDashboardNotifier.new);

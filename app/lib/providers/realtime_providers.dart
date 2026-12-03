import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/realtime_event.dart';
import '../services/realtime/channel_authorizer.dart';
import '../services/realtime/pusher_client.dart';
import '../services/realtime/realtime_service.dart';
import 'auth_provider.dart';
import 'core_providers.dart';

/// Connects to Reverb for the logged-in user and disconnects on logout.
final realtimeServiceProvider = Provider<RealtimeService>((ref) {
  final config = ref.watch(appConfigProvider);
  final authorizer = BroadcastingAuthorizer(
    dio: ref.watch(dioProvider),
    authUrl: config.broadcastingAuthUrl,
  );
  final service = RealtimeService(uri: config.webSocketUri, authorizer: authorizer.call);
  ref.onDispose(service.dispose);
  ref.listen<AuthState>(authControllerProvider, (previous, next) {
    final user = next.user;
    if (next.isAuthenticated && user != null) {
      service.start(user);
    } else {
      service.stop();
    }
  }, fireImmediately: true);
  return service;
});

/// Live stream of application events (`notification.created`, `order.*`,
/// `inventory.updated`).
final realtimeEventsProvider = StreamProvider<RealtimeEvent>(
  (ref) => ref.watch(realtimeServiceProvider).events,
);

/// Current connection state first (the socket may have connected before this
/// provider was first read), then every change from the broadcast stream.
final realtimeConnectionProvider = StreamProvider<RealtimeConnectionState>((ref) async* {
  final service = ref.watch(realtimeServiceProvider);
  yield service.state;
  yield* service.states;
});

/// `ref.listenRealtime((event) => ...)` inside `build`.
extension RealtimeListen on WidgetRef {
  void listenRealtime(void Function(RealtimeEvent event) onEvent) {
    listen<AsyncValue<RealtimeEvent>>(realtimeEventsProvider, (previous, next) {
      final event = next.value;
      if (event != null && !identical(previous?.value, event)) onEvent(event);
    });
  }
}

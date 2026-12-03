import 'dart:async';

import '../../constants/permissions.dart';
import '../../models/realtime_event.dart';
import '../../models/user.dart';
import 'pusher_client.dart';
import 'realtime_socket.dart';

/// Channel names from docs/API.md §5.
abstract final class RealtimeChannels {
  static String userChannel(int id) => 'private-user.$id';
  static const managers = 'private-managers';

  /// Channels a user must join: always their own; managers channel when the
  /// user has `orders.view_all`.
  static List<String> forUser(User account) => [
    userChannel(account.id),
    if (account.can(Permissions.ordersViewAll)) managers,
  ];
}

/// Owns the [PusherClient] for the logged-in user and re-exposes events as
/// [RealtimeEvent]s.
class RealtimeService {
  RealtimeService({
    required this.uri,
    required this.authorizer,
    this.socketFactory,
  });

  final Uri uri;
  final ChannelAuthorizer authorizer;
  final RealtimeSocketFactory? socketFactory;

  final _events = StreamController<RealtimeEvent>.broadcast();
  final _states = StreamController<RealtimeConnectionState>.broadcast();
  PusherClient? _client;
  StreamSubscription<Object?>? _eventSub;
  StreamSubscription<Object?>? _stateSub;
  int? _userId;

  Stream<RealtimeEvent> get events => _events.stream;
  Stream<RealtimeConnectionState> get states => _states.stream;
  RealtimeConnectionState get state =>
      _client?.state ?? RealtimeConnectionState.disconnected;

  /// Connects for [user] (no-op if already connected for the same user).
  void start(User user) {
    if (_userId == user.id && _client != null) return;
    stop();
    _userId = user.id;
    final client = PusherClient(
      uri: uri,
      authorizer: authorizer,
      socketFactory: socketFactory,
    );
    _client = client;
    _eventSub = client.events.listen((e) {
      if (_events.isClosed) return;
      _events.add(RealtimeEvent(channel: e.channel, event: e.event, data: e.data));
    });
    _stateSub = client.states.listen((s) {
      if (!_states.isClosed) _states.add(s);
    });
    for (final channel in RealtimeChannels.forUser(user)) {
      client.subscribe(channel);
    }
    client.connect();
  }

  void stop() {
    _userId = null;
    _eventSub?.cancel();
    _stateSub?.cancel();
    _eventSub = null;
    _stateSub = null;
    final client = _client;
    _client = null;
    if (client != null) unawaited(client.dispose());
    if (!_states.isClosed) _states.add(RealtimeConnectionState.disconnected);
  }

  Future<void> dispose() async {
    stop();
    await _events.close();
    await _states.close();
  }
}

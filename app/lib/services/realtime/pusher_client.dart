import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/utils/json_utils.dart';
import 'pusher_message.dart';
import 'realtime_socket.dart';

/// Returns the `auth` string (`key:signature`) for a private channel.
typedef ChannelAuthorizer = Future<String> Function(String socketId, String channelName);

enum RealtimeConnectionState { disconnected, connecting, connected, reconnecting }

/// Small Pusher-protocol (v7) client for Laravel Reverb.
///
/// - waits for `pusher:connection_established` to obtain the `socket_id`,
/// - authorizes private channels through [authorizer] then sends
///   `pusher:subscribe` with `auth`,
/// - answers `pusher:ping` with `pusher:pong` and pings on inactivity,
/// - reconnects with exponential backoff and re-subscribes every channel.
class PusherClient {
  PusherClient({
    required this.uri,
    required this.authorizer,
    RealtimeSocketFactory? socketFactory,
    Duration Function(int attempt)? backoff,
    this.pongTimeout = const Duration(seconds: 30),
  }) : _socketFactory = socketFactory ?? WebSocketChannelSocket.new,
       _backoff = backoff ?? defaultBackoff;

  final Uri uri;
  final ChannelAuthorizer authorizer;
  final Duration pongTimeout;
  final RealtimeSocketFactory _socketFactory;
  final Duration Function(int attempt) _backoff;

  final _events = StreamController<PusherChannelEvent>.broadcast();
  final _states = StreamController<RealtimeConnectionState>.broadcast();

  final Set<String> _channels = <String>{};
  final Set<String> _subscribed = <String>{};

  RealtimeSocket? _socket;
  StreamSubscription<Object?>? _subscription;
  Timer? _reconnectTimer;
  Timer? _activityTimer;
  Timer? _pongTimer;
  Duration _activityTimeout = const Duration(seconds: 120);
  bool _closedByUser = true;
  bool _disposed = false;
  int _attempt = 0;

  String? _socketId;
  RealtimeConnectionState _state = RealtimeConnectionState.disconnected;

  String? get socketId => _socketId;
  RealtimeConnectionState get state => _state;
  Set<String> get channels => Set.unmodifiable(_channels);
  Set<String> get subscribedChannels => Set.unmodifiable(_subscribed);
  int get reconnectAttempts => _attempt;

  Stream<PusherChannelEvent> get events => _events.stream;
  Stream<RealtimeConnectionState> get states => _states.stream;

  /// 1s, 2s, 4s, 8s ... capped at 30s.
  static Duration defaultBackoff(int attempt) {
    final seconds = math.min(30, math.pow(2, math.max(0, attempt - 1)).toInt());
    return Duration(seconds: seconds);
  }

  void connect() {
    if (_disposed) return;
    _closedByUser = false;
    _reconnectTimer?.cancel();
    _open();
  }

  void subscribe(String channel) {
    _channels.add(channel);
    if (_state == RealtimeConnectionState.connected && _socketId != null) {
      unawaited(_sendSubscribe(channel));
    }
  }

  void unsubscribe(String channel) {
    _channels.remove(channel);
    final wasSubscribed = _subscribed.remove(channel);
    if (wasSubscribed && _state == RealtimeConnectionState.connected) {
      _send(PusherEvents.unsubscribe, {'channel': channel});
    }
  }

  Future<void> disconnect() async {
    _closedByUser = true;
    _cancelTimers();
    await _closeSocket();
    _socketId = null;
    _subscribed.clear();
    _setState(RealtimeConnectionState.disconnected);
  }

  Future<void> dispose() async {
    await disconnect();
    _disposed = true;
    await _events.close();
    await _states.close();
  }

  // ---------------------------------------------------------------------------

  void _open() {
    _setState(
      _attempt == 0 ? RealtimeConnectionState.connecting : RealtimeConnectionState.reconnecting,
    );
    try {
      final socket = _socketFactory(uri);
      _socket = socket;
      _subscription = socket.stream.listen(
        _onRaw,
        onError: (Object _) => _onClosed(socket),
        onDone: () => _onClosed(socket),
        cancelOnError: true,
      );
      socket.ready.catchError((Object _) => _onClosed(socket));
    } catch (_) {
      _socket = null;
      _subscription = null;
      _scheduleReconnect(null);
    }
  }

  void _onRaw(Object? raw) {
    _resetActivityTimer();
    final message = PusherMessage.tryParse(raw);
    if (message != null) unawaited(handleMessage(message));
  }

  /// Handles one decoded frame (public for tests).
  @visibleForTesting
  Future<void> handleMessage(PusherMessage message) async {
    switch (message.event) {
      case PusherEvents.connectionEstablished:
        final data = message.dataMap;
        _socketId = asStringOrNull(data['socket_id']);
        final timeout = asIntOrNull(data['activity_timeout']);
        if (timeout != null && timeout > 0) {
          _activityTimeout = Duration(seconds: timeout);
        }
        _attempt = 0;
        _subscribed.clear();
        _setState(RealtimeConnectionState.connected);
        _resetActivityTimer();
        for (final channel in _channels.toList()) {
          await _sendSubscribe(channel);
        }
      case PusherEvents.ping:
        _send(PusherEvents.pong, const <String, dynamic>{});
      case PusherEvents.pong:
        _pongTimer?.cancel();
      case PusherEvents.subscriptionSucceeded:
        if (message.channel != null) _subscribed.add(message.channel!);
      case PusherEvents.subscriptionError:
        if (message.channel != null) _subscribed.remove(message.channel!);
      case PusherEvents.error:
        _handleProtocolError(message.dataMap);
      default:
        final channel = message.channel;
        if (channel == null || message.event.startsWith('pusher')) return;
        _events.add(
          PusherChannelEvent(
            channel: channel,
            event: PusherMessage.normalizeEventName(message.event),
            data: message.dataMap,
          ),
        );
    }
  }

  void _handleProtocolError(Json data) {
    final code = asIntOrNull(data['code']);
    if (code == null) return; // e.g. failed subscription; keep connection.
    if (code >= 4000 && code < 4100) {
      // Unrecoverable (bad app key, SSL required...): do not reconnect.
      _closedByUser = true;
      unawaited(_closeSocket());
      _setState(RealtimeConnectionState.disconnected);
    } else if (code >= 4200 && code < 4300) {
      _restart(Duration.zero);
    } else {
      _restart(null);
    }
  }

  Future<void> _sendSubscribe(String channel) async {
    final socketId = _socketId;
    if (socketId == null) return;
    final payload = <String, dynamic>{'channel': channel};
    if (channel.startsWith('private-') || channel.startsWith('presence-')) {
      try {
        payload['auth'] = await authorizer(socketId, channel);
      } catch (e) {
        debugPrint('Realtime: authorization failed for $channel: $e');
        return;
      }
      // Connection may have changed while authorizing.
      if (socketId != _socketId || !_channels.contains(channel)) return;
    }
    _send(PusherEvents.subscribe, payload);
  }

  void _send(String event, Object data) {
    try {
      _socket?.send(PusherMessage.encode(event, data));
    } catch (_) {}
  }

  void _resetActivityTimer() {
    _activityTimer?.cancel();
    if (_state != RealtimeConnectionState.connected) return;
    _activityTimer = Timer(_activityTimeout, () {
      _send(PusherEvents.ping, const <String, dynamic>{});
      _pongTimer?.cancel();
      _pongTimer = Timer(pongTimeout, () => _restart(Duration.zero));
    });
  }

  void _restart(Duration? delay) {
    unawaited(_closeSocket());
    _scheduleReconnect(delay);
  }

  void _onClosed(RealtimeSocket socket) {
    // Ignore callbacks from a socket we already replaced/closed on purpose.
    if (!identical(_socket, socket)) return;
    _subscription = null;
    _socket = null;
    _socketId = null;
    _subscribed.clear();
    _activityTimer?.cancel();
    _pongTimer?.cancel();
    if (!_closedByUser && !_disposed) _scheduleReconnect(null);
  }

  void _scheduleReconnect(Duration? delay) {
    if (_closedByUser || _disposed) return;
    _reconnectTimer?.cancel();
    _attempt++;
    _setState(RealtimeConnectionState.reconnecting);
    _reconnectTimer = Timer(delay ?? _backoff(_attempt), () {
      if (!_closedByUser && !_disposed) _open();
    });
  }

  Future<void> _closeSocket() async {
    final sub = _subscription;
    final socket = _socket;
    _subscription = null;
    _socket = null;
    await sub?.cancel();
    await socket?.close();
  }

  void _cancelTimers() {
    _reconnectTimer?.cancel();
    _activityTimer?.cancel();
    _pongTimer?.cancel();
  }

  void _setState(RealtimeConnectionState next) {
    if (_state == next) return;
    _state = next;
    if (!_states.isClosed) _states.add(next);
  }
}

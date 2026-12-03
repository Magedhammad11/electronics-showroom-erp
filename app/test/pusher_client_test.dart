import 'dart:async';
import 'dart:convert';

import 'package:almas/config/app_config.dart';
import 'package:almas/services/realtime/pusher_client.dart';
import 'package:almas/services/realtime/pusher_message.dart';
import 'package:almas/services/realtime/realtime_socket.dart';
import 'package:flutter_test/flutter_test.dart';

/// Fake socket: the test pushes server frames; client frames are recorded.
class FakeSocket implements RealtimeSocket {
  final _incoming = StreamController<Object?>();
  final sent = <Map<String, dynamic>>[];
  bool closed = false;

  @override
  Stream<Object?> get stream => _incoming.stream;

  @override
  Future<void> get ready => Future.value();

  @override
  void send(String frame) => sent.add(jsonDecode(frame) as Map<String, dynamic>);

  @override
  Future<void> close() async {
    closed = true;
    if (!_incoming.isClosed) await _incoming.close();
  }

  void serverSend(String event, Object? data, {String? channel}) => _incoming.add(
    jsonEncode({'event': event, 'channel': ?channel, 'data': data is String ? data : jsonEncode(data)}),
  );

  Future<void> serverClose() => _incoming.close();

  Iterable<Map<String, dynamic>> framesOf(String event) => sent.where((f) => f['event'] == event);
}

Future<void> pump() => Future<void>.delayed(const Duration(milliseconds: 5));

void main() {
  late List<FakeSocket> sockets;
  late List<(String, String)> authCalls;
  late PusherClient client;

  setUp(() {
    sockets = [];
    authCalls = [];
    client = PusherClient(
      uri: Uri.parse('ws://127.0.0.1:8080/app/almas-local-key?protocol=7&client=dart&version=1.0'),
      authorizer: (socketId, channel) async {
        authCalls.add((socketId, channel));
        return 'almas-local-key:signature-for-$channel';
      },
      socketFactory: (uri) {
        final s = FakeSocket();
        sockets.add(s);
        return s;
      },
      backoff: (_) => Duration.zero,
    );
  });

  tearDown(() => client.dispose());

  test('AppConfig builds the Reverb URL and broadcasting auth endpoint', () {
    final c = AppConfig.fromEnvironment();
    expect(c.webSocketUri.toString(), 'ws://127.0.0.1:8080/app/almas-local-key?protocol=7&client=dart&version=1.0');
    expect(c.broadcastingAuthUrl, 'http://127.0.0.1:8000/api/broadcasting/auth');
  });

  group('PusherMessage', () {
    test('decodes data sent as JSON string', () {
      final m = PusherMessage.tryParse(
        '{"event":"pusher:connection_established","data":"{\\"socket_id\\":\\"123.456\\",\\"activity_timeout\\":30}"}',
      )!;
      expect(m.event, 'pusher:connection_established');
      expect(m.dataMap['socket_id'], '123.456');
    });

    test('accepts object data and rejects malformed frames', () {
      expect(PusherMessage.tryParse('{"event":"x","data":{"a":1}}')!.dataMap['a'], 1);
      expect(PusherMessage.tryParse('not json'), isNull);
      expect(PusherMessage.tryParse('{"data":1}'), isNull);
    });

    test('normalizes Laravel event names', () {
      expect(PusherMessage.normalizeEventName('.order.updated'), 'order.updated');
      expect(PusherMessage.normalizeEventName(r'App\Events\NotificationCreated'), 'notification.created');
      expect(PusherMessage.normalizeEventName('inventory.updated'), 'inventory.updated');
    });
  });

  test('handshake: socket_id → authorize private channel → pusher:subscribe with auth', () async {
    client.subscribe('private-user.3');
    client.connect();
    await pump();
    expect(client.state, RealtimeConnectionState.connecting);
    expect(sockets.single.sent, isEmpty, reason: 'must wait for connection_established');

    sockets.single.serverSend('pusher:connection_established', {'socket_id': '123.456', 'activity_timeout': 30});
    await pump();

    expect(client.socketId, '123.456');
    expect(client.state, RealtimeConnectionState.connected);
    expect(authCalls, [('123.456', 'private-user.3')]);
    final sub = sockets.single.framesOf('pusher:subscribe').single;
    expect(sub['data'], {'channel': 'private-user.3', 'auth': 'almas-local-key:signature-for-private-user.3'});

    sockets.single.serverSend('pusher_internal:subscription_succeeded', '{}', channel: 'private-user.3');
    await pump();
    expect(client.subscribedChannels, contains('private-user.3'));
  });

  test('subscribing after connect authorizes immediately', () async {
    client.connect();
    await pump();
    sockets.single.serverSend('pusher:connection_established', {'socket_id': '1.2'});
    await pump();
    client.subscribe('private-managers');
    await pump();
    expect(authCalls, [('1.2', 'private-managers')]);
    expect(sockets.single.framesOf('pusher:subscribe'), hasLength(1));
  });

  test('answers pusher:ping with pusher:pong', () async {
    client.connect();
    await pump();
    sockets.single.serverSend('pusher:connection_established', {'socket_id': '1.2'});
    sockets.single.serverSend('pusher:ping', '{}');
    await pump();
    expect(sockets.single.framesOf('pusher:pong'), hasLength(1));
  });

  test('emits application events with decoded data', () async {
    final events = <PusherChannelEvent>[];
    client.events.listen(events.add);
    client.subscribe('private-user.3');
    client.connect();
    await pump();
    sockets.single.serverSend('pusher:connection_established', {'socket_id': '1.2'});
    sockets.single.serverSend(
      'order.updated',
      {
        'order': {'id': 55, 'order_number': 'ORD-1', 'status': 'approved', 'technician_id': 3, 'delivery_id': null},
      },
      channel: 'private-user.3',
    );
    sockets.single.serverSend(
      r'App\Events\NotificationCreated',
      {
        'notification': {'id': 1, 'title': 't', 'body': 'b', 'type': 'order.created', 'related_id': 55},
      },
      channel: 'private-user.3',
    );
    await pump();
    expect(events.map((e) => e.event), ['order.updated', 'notification.created']);
    expect((events.first.data['order'] as Map)['status'], 'approved');
    expect(events.first.channel, 'private-user.3');
  });

  test('reconnects with backoff and re-subscribes every channel', () async {
    client.subscribe('private-user.3');
    client.subscribe('private-managers');
    client.connect();
    await pump();
    sockets.first.serverSend('pusher:connection_established', {'socket_id': '1.1'});
    await pump();
    expect(sockets.first.framesOf('pusher:subscribe'), hasLength(2));

    await sockets.first.serverClose();
    await pump();
    expect(sockets, hasLength(2), reason: 'a new socket is opened after the drop');
    expect(client.state, RealtimeConnectionState.reconnecting);

    sockets.last.serverSend('pusher:connection_established', {'socket_id': '2.2'});
    await pump();
    expect(client.state, RealtimeConnectionState.connected);
    expect(client.socketId, '2.2');
    final channels = sockets.last.framesOf('pusher:subscribe').map((f) => (f['data'] as Map)['channel']);
    expect(channels, unorderedEquals(['private-user.3', 'private-managers']));
    expect(authCalls.where((c) => c.$1 == '2.2'), hasLength(2));
  });

  test('pusher:error 4000-4099 stops reconnecting', () async {
    client.connect();
    await pump();
    sockets.single.serverSend('pusher:error', {'message': 'Application does not exist', 'code': 4001});
    await pump();
    expect(client.state, RealtimeConnectionState.disconnected);
    await pump();
    expect(sockets, hasLength(1));
  });

  test('disconnect closes the socket and does not reconnect', () async {
    client.connect();
    await pump();
    await client.disconnect();
    await pump();
    expect(sockets.single.closed, isTrue);
    expect(sockets, hasLength(1));
    expect(client.state, RealtimeConnectionState.disconnected);
  });

  test('default backoff grows exponentially and is capped', () {
    expect(PusherClient.defaultBackoff(1), const Duration(seconds: 1));
    expect(PusherClient.defaultBackoff(2), const Duration(seconds: 2));
    expect(PusherClient.defaultBackoff(4), const Duration(seconds: 8));
    expect(PusherClient.defaultBackoff(20), const Duration(seconds: 30));
  });
}

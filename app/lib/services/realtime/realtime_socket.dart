import 'dart:async';

import 'package:web_socket_channel/web_socket_channel.dart';

/// Minimal socket abstraction so the Pusher client can be tested with a fake.
abstract class RealtimeSocket {
  Stream<Object?> get stream;
  Future<void> get ready;
  void send(String frame);
  Future<void> close();
}

typedef RealtimeSocketFactory = RealtimeSocket Function(Uri uri);

/// Real implementation over `web_socket_channel` (web + mobile).
class WebSocketChannelSocket implements RealtimeSocket {
  WebSocketChannelSocket(Uri uri) : _channel = WebSocketChannel.connect(uri);

  final WebSocketChannel _channel;

  @override
  Stream<Object?> get stream => _channel.stream;

  @override
  Future<void> get ready => _channel.ready;

  @override
  void send(String frame) => _channel.sink.add(frame);

  @override
  Future<void> close() async {
    try {
      await _channel.sink.close();
    } catch (_) {}
  }
}

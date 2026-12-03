import 'dart:convert';

import '../../core/utils/json_utils.dart';

/// A frame of the Pusher protocol (v7).
///
/// Server frames carry `data` as a JSON *string*; it is decoded here.
class PusherMessage {
  const PusherMessage({required this.event, this.channel, this.data});

  final String event;
  final String? channel;

  /// Decoded payload (Map, List, String, num... or null).
  final Object? data;

  Json get dataMap => asMap(data);

  /// Parses a raw frame; returns `null` for malformed input.
  static PusherMessage? tryParse(Object? raw) {
    try {
      final text = raw is String ? raw : utf8.decode(raw as List<int>);
      final decoded = jsonDecode(text);
      if (decoded is! Map) return null;
      final map = asMap(decoded);
      final event = asStringOrNull(map['event']);
      if (event == null || event.isEmpty) return null;
      return PusherMessage(
        event: event,
        channel: asStringOrNull(map['channel']),
        data: decodeData(map['data']),
      );
    } catch (_) {
      return null;
    }
  }

  /// `data` may be a JSON string (server) or an object (some servers/tests).
  static Object? decodeData(Object? data) {
    if (data is String) {
      final trimmed = data.trim();
      if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
        try {
          return jsonDecode(trimmed);
        } catch (_) {
          return data;
        }
      }
    }
    return data;
  }

  /// Client → server frame.
  static String encode(String event, Object? data, {String? channel}) =>
      jsonEncode({
        'event': event,
        'data': data ?? const <String, dynamic>{},
        'channel': ?channel,
      });

  /// Normalizes Laravel event names:
  /// `.order.updated` → `order.updated`, `App\Events\OrderUpdated` → `order.updated`.
  static String normalizeEventName(String event) {
    var name = event.startsWith('.') ? event.substring(1) : event;
    if (name.contains(r'\')) {
      final short = name.split(r'\').last;
      name = short
          .replaceAllMapped(RegExp(r'(?<=[a-z0-9])([A-Z])'), (m) => '.${m[1]}')
          .toLowerCase();
    }
    return name;
  }
}

/// An application event received on a subscribed channel.
class PusherChannelEvent {
  const PusherChannelEvent({required this.channel, required this.event, required this.data});

  final String channel;
  final String event;
  final Json data;
}

abstract final class PusherEvents {
  static const connectionEstablished = 'pusher:connection_established';
  static const error = 'pusher:error';
  static const ping = 'pusher:ping';
  static const pong = 'pusher:pong';
  static const subscribe = 'pusher:subscribe';
  static const unsubscribe = 'pusher:unsubscribe';
  static const subscriptionSucceeded = 'pusher_internal:subscription_succeeded';
  static const subscriptionError = 'pusher:subscription_error';
}

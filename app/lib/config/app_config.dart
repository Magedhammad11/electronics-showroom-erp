/// Build-time configuration passed with `--dart-define`.
///
/// Example:
/// ```
/// flutter run -d chrome \
///   --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1 \
///   --dart-define=WS_HOST=127.0.0.1 --dart-define=WS_PORT=8080 \
///   --dart-define=WS_SCHEME=ws --dart-define=REVERB_APP_KEY=almas-local-key
/// ```
class AppConfig {
  const AppConfig({
    required this.apiBaseUrl,
    required this.wsHost,
    required this.wsPort,
    required this.wsScheme,
    required this.reverbAppKey,
    required this.firebaseEnabled,
  });

  /// Values coming from `--dart-define` (with local-development defaults).
  factory AppConfig.fromEnvironment() => const AppConfig(
    apiBaseUrl: String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'http://127.0.0.1:8000/api/v1',
    ),
    wsHost: String.fromEnvironment('WS_HOST', defaultValue: '127.0.0.1'),
    wsPort: int.fromEnvironment('WS_PORT', defaultValue: 8080),
    wsScheme: String.fromEnvironment('WS_SCHEME', defaultValue: 'ws'),
    reverbAppKey: String.fromEnvironment(
      'REVERB_APP_KEY',
      defaultValue: 'almas-local-key',
    ),
    firebaseEnabled: bool.fromEnvironment(
      'FIREBASE_ENABLED',
      defaultValue: false,
    ),
  );

  final String apiBaseUrl;
  final String wsHost;
  final int wsPort;
  final String wsScheme;
  final String reverbAppKey;
  final bool firebaseEnabled;

  /// `scheme://host:port` of the API (without `/api/v1`).
  String get apiOrigin {
    final uri = Uri.parse(apiBaseUrl);
    return uri.hasPort
        ? '${uri.scheme}://${uri.host}:${uri.port}'
        : '${uri.scheme}://${uri.host}';
  }

  /// Laravel broadcasting auth endpoint used for private channels.
  String get broadcastingAuthUrl => '$apiOrigin/api/broadcasting/auth';

  /// Reverb (Pusher protocol v7) WebSocket URL.
  Uri get webSocketUri => Uri(
    scheme: wsScheme == 'wss' ? 'wss' : 'ws',
    host: wsHost,
    port: wsPort,
    path: '/app/$reverbAppKey',
    queryParameters: const {
      'protocol': '7',
      'client': 'dart',
      'version': '1.0',
    },
  );
}

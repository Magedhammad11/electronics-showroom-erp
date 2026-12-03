import 'package:url_launcher/url_launcher.dart';

/// Tap-to-call and open-map helpers.
abstract final class Launcher {
  static Future<bool> call(String phone) async {
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) return false;
    return launchUrl(Uri(scheme: 'tel', path: cleaned));
  }

  static Future<bool> openMap(double lat, double lng) {
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': '$lat,$lng',
    });
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;

/// Requests device GPS via the HTML5 Geolocation API.
/// Returns { latitude, longitude, accuracy } or null if denied/unavailable.
Future<Map<String, double>?> getDeviceLocation() async {
  try {
    final pos = await html.window.navigator.geolocation.getCurrentPosition(
      enableHighAccuracy: true,
      timeout: const Duration(seconds: 10),
    );
    return {
      'latitude': pos.coords!.latitude!.toDouble(),
      'longitude': pos.coords!.longitude!.toDouble(),
      'accuracy': pos.coords!.accuracy!.toDouble(),
    };
  } catch (_) {
    return null;
  }
}

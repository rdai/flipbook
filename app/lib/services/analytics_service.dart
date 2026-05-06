import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;
import 'geolocation_stub.dart'
    if (dart.library.html) 'geolocation_web.dart';
import '../config/analytics_config.dart';

class AnalyticsService {
  static final AnalyticsService _instance = AnalyticsService._internal();
  factory AnalyticsService() => _instance;
  AnalyticsService._internal();

  static const _kDeviceId = 'analytics_device_id';
  static const _kGeoData = 'analytics_geo_data';
  static const _kGeoCacheTime = 'analytics_geo_cache_time';
  static const _kEventBatch = 'analytics_event_batch';
  static const _geoTtlMs = 24 * 60 * 60 * 1000; // 24 hours
  static const _flushThreshold = 5;
  static const _maxBatchSize = 50;
  static const _table = 'flipbook_events';

  String? _deviceId;
  String? _currentLang;
  Map<String, dynamic>? _geoCache;
  final List<Map<String, dynamic>> _batch = [];
  Timer? _flushTimer;
  Timer? _geoRefreshTimer;
  bool _initialized = false;
  bool _supabaseReady = false;

  bool get isConfigured =>
      kSupabaseUrl != 'YOUR_SUPABASE_URL' &&
      kSupabaseAnonKey != 'YOUR_SUPABASE_ANON_KEY';

  // Exposed for the debug screen
  Map<String, dynamic>? get geoCache => _geoCache;
  int get batchSize => _batch.length;
  bool get supabaseReady => _supabaseReady;
  String? get deviceId => _deviceId;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    if (isConfigured) {
      try {
        await Supabase.initialize(url: kSupabaseUrl, anonKey: kSupabaseAnonKey);
        _supabaseReady = true;
      } catch (_) {}
    }

    final prefs = await SharedPreferences.getInstance();

    // Device ID — generate once, persist forever
    _deviceId = prefs.getString(_kDeviceId);
    if (_deviceId == null) {
      _deviceId = _generateUuidV4();
      await prefs.setString(_kDeviceId, _deviceId!);
    }

    // Mirror current language so every event includes it
    _currentLang = prefs.getString('selected_language') ?? 'en';

    // Restore persisted event batch
    final batchJson = prefs.getString(_kEventBatch);
    if (batchJson != null) {
      try {
        final list = jsonDecode(batchJson) as List;
        _batch.addAll(list.cast<Map<String, dynamic>>());
      } catch (_) {}
    }

    // Load geo cache if still fresh
    final geoJson = prefs.getString(_kGeoData);
    final cacheTime = prefs.getInt(_kGeoCacheTime) ?? 0;
    if (geoJson != null &&
        DateTime.now().millisecondsSinceEpoch - cacheTime < _geoTtlMs) {
      try {
        _geoCache = jsonDecode(geoJson) as Map<String, dynamic>;
      } catch (_) {}
    }

    // Periodic flush every 5 minutes
    _flushTimer = Timer.periodic(const Duration(minutes: 5), (_) => flush());

    // Refresh geo every 6 hours
    _geoRefreshTimer =
        Timer.periodic(const Duration(hours: 6), (_) => _refreshGeo());

    // Flush any events left over from the previous session
    if (_batch.isNotEmpty) flush();

    // Kick off a background geo fetch — don't await
    _refreshGeo();
  }

  // ── Geo ──────────────────────────────────────────────────────────────────

  Future<void> _refreshGeo() async {
    final prefs = await SharedPreferences.getInstance();
    final cacheTime = prefs.getInt(_kGeoCacheTime) ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (_geoCache != null && now - cacheTime < _geoTtlMs) return;

    try {
      final gpsResult = await getDeviceLocation();
      if (gpsResult != null) {
        final lat = gpsResult['latitude']!;
        final lon = gpsResult['longitude']!;
        final accuracy = gpsResult['accuracy'];
        final geocoded = await _reverseGeocode(lat, lon);
        _geoCache = {
          'latitude': lat,
          'longitude': lon,
          if (accuracy != null) 'accuracy_meters': accuracy,
          'location_source': 'gps',
          ...geocoded,
        };
      } else {
        final ipData = await _ipGeolocate();
        if (ipData != null) _geoCache = ipData;
      }

      if (_geoCache != null) {
        await prefs.setString(_kGeoData, jsonEncode(_geoCache));
        await prefs.setInt(_kGeoCacheTime, now);
      }
    } catch (_) {}
  }

  Future<Map<String, dynamic>> _reverseGeocode(double lat, double lon) async {
    for (final zoom in [10, 8, 5]) {
      try {
        final uri = Uri.parse(
          'https://nominatim.openstreetmap.org/reverse'
          '?format=json&lat=$lat&lon=$lon&zoom=$zoom&addressdetails=1&accept-language=en',
        );
        final res = await http.get(uri, headers: {
          'User-Agent': 'flipbook-pwa/1.0 (story.surehope.net)',
          'Accept-Language': 'en',
        });
        if (res.statusCode == 200) {
          final data = jsonDecode(res.body) as Map<String, dynamic>;
          final addr = (data['address'] as Map<String, dynamic>?) ?? {};
          final city = addr['city'] ??
              addr['town'] ??
              addr['village'] ??
              addr['county'] ??
              '';
          if (city != '' || zoom == 5) {
            return {
              'country': addr['country'] ?? '',
              'country_code':
                  (addr['country_code'] as String? ?? '').toUpperCase(),
              'region': addr['state'] ?? addr['region'] ?? '',
              'city': city,
              'timezone': '',
            };
          }
        }
      } catch (_) {}
    }
    return {};
  }

  Future<Map<String, dynamic>?> _ipGeolocate() async {
    try {
      final res = await http.get(Uri.parse('https://ipapi.co/json/'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        return {
          'latitude': (data['latitude'] as num?)?.toDouble() ?? 0.0,
          'longitude': (data['longitude'] as num?)?.toDouble() ?? 0.0,
          'location_source': 'ip',
          'country': data['country_name'] ?? '',
          'country_code': data['country_code'] ?? '',
          'region': data['region'] ?? '',
          'city': data['city'] ?? '',
          'timezone': data['timezone'] ?? '',
        };
      }
    } catch (_) {}
    return null;
  }

  /// Call this whenever the app language changes so all subsequent events
  /// automatically include the correct language.
  void setLang(String lang) => _currentLang = lang;

  // ── Tracking ──────────────────────────────────────────────────────────────

  void track(
    String eventType, {
    String? storyId,
    int? slideIndex,
    String? lang,
    Map<String, dynamic>? extra,
  }) {
    final effectiveLang = lang ?? _currentLang;
    final event = <String, dynamic>{
      'device_id': _deviceId ?? 'unknown',
      'event_type': eventType,
      if (storyId != null) 'story_id': storyId,
      if (slideIndex != null) 'slide_index': slideIndex,
      if (effectiveLang != null) 'lang': effectiveLang,
      if (extra != null) 'extra': extra,
      'created_at': DateTime.now().toUtc().toIso8601String(),
      ..._geoFields(),
    };

    if (_batch.length >= _maxBatchSize) _batch.removeAt(0);
    _batch.add(event);
    _persistBatch();

    if (_batch.length >= _flushThreshold) flush();
  }

  Map<String, dynamic> _geoFields() {
    final geo = _geoCache;
    if (geo == null) return {};
    return {
      if (geo['latitude'] != null) 'latitude': geo['latitude'],
      if (geo['longitude'] != null) 'longitude': geo['longitude'],
      if (geo['accuracy_meters'] != null)
        'accuracy_meters': geo['accuracy_meters'],
      if (geo['location_source'] != null)
        'location_source': geo['location_source'],
      if ((geo['country'] as String? ?? '').isNotEmpty)
        'country': geo['country'],
      if ((geo['country_code'] as String? ?? '').isNotEmpty)
        'country_code': geo['country_code'],
      if ((geo['region'] as String? ?? '').isNotEmpty) 'region': geo['region'],
      if ((geo['city'] as String? ?? '').isNotEmpty) 'city': geo['city'],
      if ((geo['timezone'] as String? ?? '').isNotEmpty)
        'timezone': geo['timezone'],
    };
  }

  // ── Flush ─────────────────────────────────────────────────────────────────

  Future<void> flush() async {
    if (_batch.isEmpty || !_supabaseReady) return;
    final toFlush = List<Map<String, dynamic>>.from(_batch);
    _batch.clear();
    await _persistBatch();

    try {
      await Supabase.instance.client.from(_table).insert(toFlush);
    } catch (_) {
      // Restore on failure, respecting max size
      _batch.insertAll(0, toFlush);
      if (_batch.length > _maxBatchSize) {
        _batch.removeRange(0, _batch.length - _maxBatchSize);
      }
      await _persistBatch();
    }
  }

  Future<void> forceFlush() => flush();

  Future<void> _persistBatch() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kEventBatch, jsonEncode(_batch));
    } catch (_) {}
  }

  // ── Debug: force a fresh GPS lookup (for debug screen) ───────────────────

  Future<Map<String, dynamic>?> testGpsLookup() async {
    try {
      final gpsResult = await getDeviceLocation();
      if (gpsResult == null) return null;
      final lat = gpsResult['latitude']!;
      final lon = gpsResult['longitude']!;
      final geocoded = await _reverseGeocode(lat, lon);
      return {
        'latitude': lat,
        'longitude': lon,
        'accuracy_meters': gpsResult['accuracy'],
        'location_source': 'gps',
        ...geocoded,
      };
    } catch (_) {
      return null;
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  String _generateUuidV4() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40; // version 4
    bytes[8] = (bytes[8] & 0x3f) | 0x80; // variant
    final hex =
        bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}'
        '-${hex.substring(12, 16)}-${hex.substring(16, 20)}'
        '-${hex.substring(20, 32)}';
  }
}

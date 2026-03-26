import 'package:flutter/material.dart';
import '../services/analytics_service.dart';

class DebugScreen extends StatefulWidget {
  const DebugScreen({super.key});

  @override
  State<DebugScreen> createState() => _DebugScreenState();
}

class _DebugScreenState extends State<DebugScreen> {
  final _analytics = AnalyticsService();
  bool _testingGps = false;
  Map<String, dynamic>? _gpsTestResult;
  String? _gpsTestError;

  Future<void> _runGpsTest() async {
    setState(() {
      _testingGps = true;
      _gpsTestResult = null;
      _gpsTestError = null;
    });
    final result = await _analytics.testGpsLookup();
    setState(() {
      _testingGps = false;
      if (result != null) {
        _gpsTestResult = result;
      } else {
        _gpsTestError = 'GPS denied or unavailable';
      }
    });
  }

  Future<void> _forceFlush() async {
    await _analytics.forceFlush();
    setState(() {});
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Flush attempted'), duration: Duration(seconds: 2)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final geo = _analytics.geoCache;
    final source = geo?['location_source'] as String?;
    final accuracy = geo?['accuracy_meters'] as double?;

    return Scaffold(
      appBar: AppBar(title: const Text('Analytics Debug')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _section('Supabase', [
            _row('Configured', _analytics.isConfigured ? 'Yes' : 'No — set credentials in analytics_config.dart'),
            _row('Connected', _analytics.supabaseReady ? 'Yes' : 'No'),
            _row('Device ID', _analytics.deviceId ?? 'Not set'),
          ]),
          const SizedBox(height: 16),
          _section('Event Batch', [
            _row('Queued events', '${_analytics.batchSize}'),
            _row('Flush threshold', '5 events / 5 min'),
            ListTile(
              dense: true,
              title: const Text('Force flush now'),
              trailing: OutlinedButton(
                onPressed: _forceFlush,
                child: const Text('Flush'),
              ),
            ),
          ]),
          const SizedBox(height: 16),
          _section('Geo Cache', [
            if (geo == null) ...[
              const ListTile(
                dense: true,
                title: Text('No cached location yet'),
                subtitle: Text('Still fetching or permission denied'),
              ),
            ] else ...[
              _row('Source', source ?? 'unknown', valueColor: source == 'gps' ? Colors.green : Colors.orange),
              if (accuracy != null)
                _row(
                  'GPS Accuracy',
                  '${accuracy.toStringAsFixed(0)} m',
                  valueColor: accuracy < 50
                      ? Colors.green
                      : accuracy < 200
                          ? Colors.orange
                          : Colors.red,
                ),
              _row('Country', '${geo['country'] ?? ''} (${geo['country_code'] ?? ''})'),
              _row('Region', geo['region'] as String? ?? '—'),
              _row('City', geo['city'] as String? ?? '—'),
              _row('Timezone', geo['timezone'] as String? ?? '—'),
              _row('Lat / Lon',
                  '${(geo['latitude'] as double?)?.toStringAsFixed(4) ?? '?'}, '
                  '${(geo['longitude'] as double?)?.toStringAsFixed(4) ?? '?'}'),
            ],
          ]),
          const SizedBox(height: 16),
          _section('GPS Test', [
            ListTile(
              dense: true,
              title: const Text('Trigger a fresh GPS lookup + reverse geocode'),
              trailing: _testingGps
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : OutlinedButton(
                      onPressed: _runGpsTest,
                      child: const Text('Test GPS'),
                    ),
            ),
            if (_gpsTestError != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Text(_gpsTestError!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
            if (_gpsTestResult != null) ...[
              _row('Source', _gpsTestResult!['location_source'] as String? ?? '', valueColor: Colors.green),
              _row('Lat / Lon',
                  '${(_gpsTestResult!['latitude'] as double?)?.toStringAsFixed(5)}, '
                  '${(_gpsTestResult!['longitude'] as double?)?.toStringAsFixed(5)}'),
              if (_gpsTestResult!['accuracy_meters'] != null)
                _row('Accuracy', '${(_gpsTestResult!['accuracy_meters'] as double).toStringAsFixed(0)} m'),
              _row('City', _gpsTestResult!['city'] as String? ?? '—'),
              _row('Region', _gpsTestResult!['region'] as String? ?? '—'),
              _row('Country', _gpsTestResult!['country'] as String? ?? '—'),
            ],
          ]),
        ],
      ),
    );
  }

  Widget _section(String title, List<Widget> children) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(title,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          ),
          ...children,
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label,
                style: const TextStyle(color: Colors.black54, fontSize: 13)),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                  fontSize: 13,
                  color: valueColor,
                  fontWeight:
                      valueColor != null ? FontWeight.bold : FontWeight.normal),
            ),
          ),
        ],
      ),
    );
  }
}

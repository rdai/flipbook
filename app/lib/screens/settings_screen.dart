import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import '../providers/story_provider.dart';
import '../services/cache_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int? _downloadDone;   // null = idle, -1 = complete
  int _downloadTotal = 0;

  bool get _isDownloading => _downloadDone != null && _downloadDone != -1;
  bool get _isComplete => _downloadDone == -1;

  Future<void> _downloadAll() async {
    final stories = context.read<StoryProvider>().stories;
    final lang = context.read<LanguageProvider>().lang;
    setState(() {
      _downloadDone = 0;
      _downloadTotal = stories.length;
    });
    await CacheService.cacheAll(
      stories,
      lang,
      onProgress: (done, total) {
        if (mounted) setState(() => _downloadDone = done);
      },
    );
    if (mounted) setState(() => _downloadDone = -1);
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = context.watch<LanguageProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: Text('Language', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          ...supportedLanguages.entries.map((entry) => RadioListTile<String>(
                title: Text(entry.value),
                value: entry.key,
                groupValue: langProvider.lang,
                onChanged: (v) {
                  if (v != null) langProvider.setLang(v);
                  // Reset download state when language changes
                  setState(() => _downloadDone = null);
                },
              )),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: Text('Playback', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          SwitchListTile(
            title: const Text('Auto-play audio'),
            subtitle: const Text('Automatically play audio when a slide opens'),
            value: langProvider.autoPlay,
            onChanged: langProvider.setAutoPlay,
          ),
          SwitchListTile(
            title: const Text('Show subtitles'),
            subtitle: const Text('Display subtitles on each slide'),
            value: langProvider.showSubtitles,
            onChanged: langProvider.setShowSubtitles,
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: Text('Offline', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          ListTile(
            leading: Icon(
              _isComplete ? Icons.download_done : Icons.download_for_offline_outlined,
              color: _isComplete ? Colors.green : null,
            ),
            title: const Text('Download all stories'),
            subtitle: Text(
              _isComplete
                  ? 'All stories cached for offline use'
                  : _isDownloading
                      ? 'Downloading... $_downloadDone / $_downloadTotal'
                      : 'Cache all stories and audio in the current language',
            ),
            trailing: _isDownloading
                ? SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      value: _downloadTotal > 0 ? _downloadDone! / _downloadTotal : null,
                      strokeWidth: 2.5,
                    ),
                  )
                : _isComplete
                    ? const Icon(Icons.check_circle, color: Colors.green)
                    : TextButton(
                        onPressed: _downloadAll,
                        child: const Text('Download'),
                      ),
            onTap: _isDownloading || _isComplete ? null : _downloadAll,
          ),
          const Divider(height: 32),
          ListTile(
            leading: const Icon(Icons.bug_report_outlined),
            title: const Text('Analytics Debug'),
            subtitle: const Text('View geo and event tracking status'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.pushNamed(context, '/debug'),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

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

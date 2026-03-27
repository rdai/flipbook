import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import '../providers/story_provider.dart';
import '../widgets/story_card.dart';
import '../services/analytics_service.dart';
import '../services/cache_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // null = not started, 0..n = in progress, -1 = complete
  int? _downloadDone;
  int _downloadTotal = 0;
  String? _downloadedLang;

  bool get _isDownloading => _downloadDone != null && _downloadDone != -1;
  bool get _isComplete => _downloadDone == -1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowOnboarding());
  }

  void _maybeShowOnboarding() {
    final langProvider = context.read<LanguageProvider>();
    if (!langProvider.hasSeenOnboarding) {
      _showLanguageOnboarding(langProvider);
    }
  }

  void _showLanguageOnboarding(LanguageProvider langProvider) {
    String selected = 'en';

    final options = [
      ('en', 'English'),
      ('zh', 'Chinese (中文)'),
      ('th', 'Thai (ภาษาไทย)'),
    ];

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Choose your language'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: options.map((opt) {
              final (code, label) = opt;
              return RadioListTile<String>(
                title: Text(label),
                value: code,
                groupValue: selected,
                onChanged: (v) {
                  if (v != null) setDialogState(() => selected = v);
                },
              );
            }).toList(),
          ),
          actions: [
            FilledButton(
              onPressed: () {
                langProvider.completeOnboarding(selected);
                Navigator.of(ctx).pop();
              },
              child: const Text('Continue'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _downloadAll(List stories, String lang) async {
    setState(() {
      _downloadDone = 0;
      _downloadTotal = stories.length;
      _downloadedLang = lang;
    });
    await CacheService.cacheAll(
      stories.cast(),
      lang,
      onProgress: (done, total) {
        if (mounted) setState(() => _downloadDone = done);
      },
    );
    if (mounted) setState(() => _downloadDone = -1);
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>().lang;
    final storyProvider = context.watch<StoryProvider>();

    // Reset if language changed since last download
    if (_isComplete && _downloadedLang != lang) {
      _downloadDone = null;
      _downloadedLang = null;
    }

    Widget? downloadAction;
    if (_isDownloading) {
      downloadAction = Padding(
        padding: const EdgeInsets.all(14),
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            value: _downloadTotal > 0 ? _downloadDone! / _downloadTotal : null,
            strokeWidth: 2.5,
            color: Colors.white,
          ),
        ),
      );
    } else if (!_isComplete) {
      downloadAction = IconButton(
        icon: const Icon(Icons.download_for_offline_outlined),
        tooltip: 'Download all for offline',
        onPressed: storyProvider.stories.isEmpty
            ? null
            : () => _downloadAll(storyProvider.stories, lang),
      );
    }
    // _isComplete → button hidden

    return Scaffold(
      appBar: AppBar(
        title: const Text('Flipbook'),
        actions: [
          if (downloadAction != null) downloadAction,
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.pushNamed(context, '/settings'),
          ),
        ],
      ),
      body: storyProvider.loading
          ? const Center(child: CircularProgressIndicator())
          : storyProvider.stories.isEmpty
              ? const Center(child: Text('No stories found.'))
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.72,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: storyProvider.stories.length,
                  itemBuilder: (context, i) {
                    final story = storyProvider.stories[i];
                    return StoryCard(
                      story: story,
                      lang: lang,
                      onTap: () {
                        AnalyticsService().track(
                          'story_opened',
                          storyId: story.id,
                          lang: lang,
                          extra: {'source': 'home'},
                        );
                        Navigator.pushNamed(
                          context,
                          '/viewer',
                          arguments: story.id,
                        );
                      },
                    );
                  },
                ),
    );
  }
}

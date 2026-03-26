import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import '../providers/story_provider.dart';
import '../widgets/story_card.dart';
import '../services/analytics_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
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

    // English first, then rest alphabetical by English name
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

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>().lang;
    final storyProvider = context.watch<StoryProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Flipbook'),
        actions: [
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

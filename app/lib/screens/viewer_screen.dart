import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/story.dart';
import '../providers/language_provider.dart';
import '../providers/story_provider.dart';
import '../services/analytics_service.dart';
import '../services/cache_service.dart';
import '../utils/share.dart';
import '../widgets/slide_view.dart';

class ViewerScreen extends StatefulWidget {
  const ViewerScreen({super.key});

  @override
  State<ViewerScreen> createState() => _ViewerScreenState();
}

class _ViewerScreenState extends State<ViewerScreen> {
  late PageController _pageController;
  int _currentPage = 0;
  final _currentPageSignal = ValueNotifier<int>(-1);
  String? _storyId;
  Story? _story;
  bool _hasLoggedOpen = false;
  bool _hasCached = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _currentPageSignal.value = 0;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Set once — ModalRoute arguments are available here but not in initState
    if (_storyId == null) {
      _storyId = ModalRoute.of(context)?.settings.arguments as String?;
    }
    // Log story_opened for deep links (home navigation logs it before pushing)
    if (_storyId != null && !_hasLoggedOpen) {
      final routeName = ModalRoute.of(context)?.settings.name ?? '';
      if (routeName != '/viewer') {
        // Deep link: e.g. /story_1
        _hasLoggedOpen = true;
        AnalyticsService().track(
          'story_opened',
          storyId: _storyId,
          lang: context.read<LanguageProvider>().lang,
          extra: {'source': 'deep_link'},
        );
      } else {
        _hasLoggedOpen = true; // home already logged it
      }
    }

    // Background-cache all assets for this story in the current language.
    if (_storyId != null && !_hasCached) {
      _hasCached = true;
      final story = context.read<StoryProvider>().findById(_storyId!);
      final lang = context.read<LanguageProvider>().lang;
      if (story != null) CacheService.cacheStory(story, lang);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _currentPageSignal.dispose();
    super.dispose();
  }

  void _onPageChanged(int page) {
    setState(() => _currentPage = page);
    _currentPageSignal.value = page;

    // Track story_completed when reaching the last slide
    final story = _story;
    if (story != null && page == story.slides.length - 1) {
      AnalyticsService().track(
        'story_completed',
        storyId: story.id,
        lang: context.read<LanguageProvider>().lang,
        extra: {'slides_count': story.slides.length},
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final storyId = ModalRoute.of(context)!.settings.arguments as String?;
    if (storyId == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Story not found.')));
    }
    final lang = context.watch<LanguageProvider>().lang;
    final story = context.read<StoryProvider>().findById(storyId);
    _story = story; // keep ref for _onPageChanged

    if (story == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Story not found.')),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            PageView.builder(
              controller: _pageController,
              itemCount: story.slides.length,
              onPageChanged: _onPageChanged,
              itemBuilder: (context, i) => SlideView(
                slide: story.slides[i],
                lang: lang,
                currentPageSignal: _currentPageSignal,
                storyId: story.id,
                slideIndex: i,
              ),
            ),
            // Top gradient for bar visibility
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 80,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black54, Colors.transparent],
                  ),
                ),
              ),
            ),
            // Back button
            Positioned(
              top: 8,
              left: 8,
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            // Slide counter + share
            Positioned(
              top: 8,
              right: 8,
              child: Row(
                children: [
                  Text(
                    '${_currentPage + 1} / ${story.slides.length}',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.share, color: Colors.white, size: 20),
                    onPressed: () => shareStory(context, story.id, lang: lang),
                  ),
                ],
              ),
            ),
            // Dot indicators
            Positioned(
              bottom: 12,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(story.slides.length, (i) {
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: _currentPage == i ? 12 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: _currentPage == i
                          ? Colors.white
                          : Colors.white38,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

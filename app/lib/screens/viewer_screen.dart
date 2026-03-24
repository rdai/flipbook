import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import '../providers/story_provider.dart';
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
  // Each slide's player is managed inside AudioPlayerWidget, but we need a
  // global stop signal on page change. We use a ValueNotifier as a simple bus.
  final _stopSignal = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _stopSignal.dispose();
    super.dispose();
  }

  void _onPageChanged(int page) {
    setState(() => _currentPage = page);
    // Stop any playing audio by incrementing the signal
    _stopSignal.value++;
  }

  @override
  Widget build(BuildContext context) {
    final storyId = ModalRoute.of(context)!.settings.arguments as String;
    final lang = context.watch<LanguageProvider>().lang;
    final story = context.read<StoryProvider>().findById(storyId);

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
                stopSignal: _stopSignal,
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
                    onPressed: () => shareStory(context, story.id),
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


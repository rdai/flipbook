import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/slide.dart';
import '../providers/language_provider.dart';
import '../services/analytics_service.dart';
import 'audio_player_widget.dart';

// Subtitles longer than this switch from image overlay to split-screen layout.
const _kOverlayMaxChars = 120;

class SlideView extends StatelessWidget {
  final Slide slide;
  final String lang;
  final ValueNotifier<int>? stopSignal;
  final String? storyId;
  final int? slideIndex;

  const SlideView({
    super.key,
    required this.slide,
    required this.lang,
    this.stopSignal,
    this.storyId,
    this.slideIndex,
  });

  @override
  Widget build(BuildContext context) {
    final subtitle = slide.subtitleFor(lang);
    final audioPath = slide.audioPathFor(lang);
    final autoPlay = context.watch<LanguageProvider>().autoPlay;
    final showSubtitles = context.watch<LanguageProvider>().showSubtitles;

    final hasLongSubtitle =
        showSubtitles && subtitle.length > _kOverlayMaxChars;

    if (hasLongSubtitle) {
      return _SplitLayout(
        slide: slide,
        subtitle: subtitle,
        audioPath: audioPath,
        autoPlay: autoPlay,
        stopSignal: stopSignal,
        storyId: storyId,
        slideIndex: slideIndex,
        lang: lang,
      );
    }

    // Short subtitle or no subtitle — image fills screen with overlay.
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.network(
          slide.imagePath,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            color: Colors.black,
            child: const Icon(Icons.image_not_supported,
                size: 64, color: Colors.white54),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Colors.black87, Colors.transparent],
                stops: [0.0, 1.0],
              ),
            ),
            padding: const EdgeInsets.fromLTRB(20, 40, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (audioPath != null)
                  AudioPlayerWidget(
                    assetPath: audioPath,
                    autoPlay: autoPlay,
                    stopSignal: stopSignal,
                    onPlay: storyId != null
                        ? () => AnalyticsService().track(
                              'audio_played',
                              storyId: storyId,
                              slideIndex: slideIndex,
                              lang: lang,
                            )
                        : null,
                  ),
                if (showSubtitles && subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      height: 1.4,
                      shadows: [Shadow(blurRadius: 4, color: Colors.black)],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SplitLayout extends StatelessWidget {
  final Slide slide;
  final String subtitle;
  final String? audioPath;
  final bool autoPlay;
  final ValueNotifier<int>? stopSignal;
  final String? storyId;
  final int? slideIndex;
  final String lang;

  const _SplitLayout({
    required this.slide,
    required this.subtitle,
    required this.audioPath,
    required this.autoPlay,
    required this.stopSignal,
    required this.storyId,
    required this.slideIndex,
    required this.lang,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Image — top 60%
        Expanded(
          flex: 3,
          child: ClipRect(
            child: Image.network(
              slide.imagePath,
              fit: BoxFit.cover,
              width: double.infinity,
              errorBuilder: (_, __, ___) => Container(
                color: Colors.black,
                child: const Icon(Icons.image_not_supported,
                    size: 64, color: Colors.white54),
              ),
            ),
          ),
        ),
        // Text panel — bottom 40%
        Expanded(
          flex: 2,
          child: Container(
            color: Colors.black,
            width: double.infinity,
            child: Column(
              children: [
                if (audioPath != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                    child: AudioPlayerWidget(
                      assetPath: audioPath!,
                      autoPlay: autoPlay,
                      stopSignal: stopSignal,
                      onPlay: storyId != null
                          ? () => AnalyticsService().track(
                                'audio_played',
                                storyId: storyId,
                                slideIndex: slideIndex,
                                lang: lang,
                              )
                          : null,
                    ),
                  ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      audioPath != null ? 4 : 16,
                      20,
                      24,
                    ),
                    child: Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        height: 1.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/slide.dart';
import '../providers/language_provider.dart';
import '../services/analytics_service.dart';
import 'audio_player_widget.dart';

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

    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          slide.imagePath,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            color: Colors.black,
            child: const Icon(Icons.image_not_supported,
                size: 64, color: Colors.white54),
          ),
        ),
        // Gradient overlay at bottom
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

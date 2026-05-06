import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/slide.dart';
import '../providers/language_provider.dart';
import '../services/analytics_service.dart';
import 'audio_player_widget.dart';

class SlideView extends StatelessWidget {
  final Slide slide;
  final String lang;
  final ValueNotifier<int> currentPageSignal;
  final int slideIndex;
  final String? storyId;

  const SlideView({
    super.key,
    required this.slide,
    required this.lang,
    required this.currentPageSignal,
    required this.slideIndex,
    this.storyId,
  });

  @override
  Widget build(BuildContext context) {
    final subtitle = slide.subtitleFor(lang);
    final audioPath = slide.audioPathFor(lang);
    final autoPlay = context.watch<LanguageProvider>().autoPlay;
    final showSubtitles = context.watch<LanguageProvider>().showSubtitles;

    Widget? audio;
    if (audioPath != null) {
      audio = AudioPlayerWidget(
        assetPath: audioPath,
        autoPlay: autoPlay,
        currentPageSignal: currentPageSignal,
        slideIndex: slideIndex,
        onPlay: storyId != null
            ? () => AnalyticsService().track(
                  'audio_played',
                  storyId: storyId,
                  slideIndex: slideIndex,
                  lang: lang,
                )
            : null,
      );
    }

    final image = Image.network(
      slide.imagePath,
      fit: BoxFit.contain,
      width: double.infinity,
      errorBuilder: (_, __, ___) => Container(
        color: Colors.black,
        child: const Icon(Icons.image_not_supported,
            size: 64, color: Colors.white54),
      ),
    );

    if (showSubtitles) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: ClipRect(child: image)),
          ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: 56,
              maxHeight: MediaQuery.of(context).size.height * 0.30,
            ),
            child: Container(
              color: Colors.black,
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                physics: const ClampingScrollPhysics(),
                children: [
                  if (audio != null) audio,
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        height: 1.5,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    // Subtitles off — full-screen image, audio overlaid at bottom
    return Stack(
      fit: StackFit.expand,
      children: [
        image,
        if (audio != null)
          Positioned(
            bottom: 24,
            left: 0,
            right: 0,
            child: Center(child: audio),
          ),
      ],
    );
  }
}

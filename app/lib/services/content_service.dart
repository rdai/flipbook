import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/slide.dart';
import '../models/story.dart';

const _supportedLangs = ['en', 'zh', 'th'];

class ContentService {
  static Future<List<Story>> loadStories() async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final allKeys = manifest.listAssets();

    // Discover story IDs from meta.json entries
    final metaKeys = allKeys.where((k) => k.endsWith('/meta.json'));
    final storyIds = metaKeys.map((k) {
      // assets/stories/story_1/meta.json -> story_1
      final parts = k.split('/');
      return parts[parts.length - 2];
    }).toList()
      ..sort((a, b) {
        final numA = int.tryParse(a.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
        final numB = int.tryParse(b.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
        return numA.compareTo(numB);
      });

    final stories = <Story>[];
    for (final id in storyIds) {
      final story = await _loadStory(id, allKeys);
      if (story != null) stories.add(story);
    }
    return stories;
  }

  static Future<Story?> _loadStory(
      String id, Iterable<String> allKeys) async {
    final metaPath = 'assets/stories/$id/meta.json';
    try {
      final raw = await rootBundle.loadString(metaPath);
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final slideCount = json['slideCount'] as int;
      final titles = Map<String, String>.from(json['titles'] as Map);

      final slides = <Slide>[];
      for (var i = 1; i <= slideCount; i++) {
        final slide = await _loadSlide(id, i, allKeys);
        slides.add(slide);
      }

      return Story(id: id, titles: titles, slides: slides);
    } catch (_) {
      return null;
    }
  }

  static Future<Slide> _loadSlide(
      String storyId, int index, Iterable<String> allKeys) async {
    final base = 'assets/stories/$storyId';

    String? imagePath;
    for (final ext in ['png', 'jpg']) {
      final path = '$base/$index.$ext';
      if (allKeys.contains(path)) {
        imagePath = path;
        break;
      }
    }

    final subtitles = <String, String>{};
    for (final lang in _supportedLangs) {
      final path = '$base/$index.$lang.txt';
      if (allKeys.contains(path)) {
        try {
          subtitles[lang] = (await rootBundle.loadString(path)).trim();
        } catch (_) {}
      }
    }

    final audioPaths = <String, String>{};
    for (final lang in _supportedLangs) {
      final path = '$base/$index.$lang.mp3';
      if (allKeys.contains(path)) {
        audioPaths[lang] = path;
      }
    }

    return Slide(
      index: index,
      imagePath: imagePath ?? '$base/$index.png',
      subtitles: subtitles,
      audioPaths: audioPaths,
    );
  }
}

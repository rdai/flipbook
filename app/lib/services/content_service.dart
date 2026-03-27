import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/slide.dart';
import '../models/story.dart';

const _supportedLangs = ['en', 'zh', 'th'];

class ContentService {
  // Resolves to /stories/ relative to the current page origin.
  static Uri get _base => Uri.base.resolve('stories/');

  static Future<List<Story>> loadStories() async {
    final List<String> ids;
    try {
      final res = await http.get(_base.resolve('index.json'));
      if (res.statusCode != 200) return [];
      ids = (jsonDecode(res.body) as List).cast<String>();
    } catch (_) {
      return [];
    }

    // Load all stories concurrently.
    final results = await Future.wait(ids.map(_loadStory));
    return results.whereType<Story>().toList();
  }

  static Future<Story?> _loadStory(String id) async {
    try {
      final res = await http.get(_base.resolve('$id/meta.json'));
      if (res.statusCode != 200) return null;

      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final slideCount = json['slideCount'] as int;
      final titles = Map<String, String>.from(json['titles'] as Map);

      // Load all slides concurrently.
      final slides = await Future.wait(
        List.generate(slideCount, (i) => _loadSlide(id, i + 1)),
      );

      return Story(id: id, titles: titles, slides: slides);
    } catch (_) {
      return null;
    }
  }

  static Future<Slide> _loadSlide(String storyId, int index) async {
    final dir = _base.resolve('$storyId/');

    // Fetch subtitle text and check audio existence concurrently for all langs.
    final subtitleFutures = <String, Future<http.Response>>{
      for (final lang in _supportedLangs)
        lang: http.get(dir.resolve('$index.$lang.txt')),
    };
    final audioFutures = <String, Future<http.Response>>{
      for (final lang in _supportedLangs)
        lang: http.head(dir.resolve('$index.$lang.mp3')),
    };

    // Await all concurrently.
    final subtitleResponses = {
      for (final e in subtitleFutures.entries) e.key: await e.value,
    };
    final audioResponses = {
      for (final e in audioFutures.entries) e.key: await e.value,
    };

    final subtitles = <String, String>{};
    for (final lang in _supportedLangs) {
      final res = subtitleResponses[lang];
      if (res != null && res.statusCode == 200) {
        subtitles[lang] = res.body.trim();
      }
    }

    final audioPaths = <String, String>{};
    for (final lang in _supportedLangs) {
      final res = audioResponses[lang];
      if (res != null && res.statusCode == 200) {
        audioPaths[lang] = dir.resolve('$index.$lang.mp3').toString();
      }
    }

    // Image: prefer .jpg (our standard), fall back to .png.
    final jpgUrl = dir.resolve('$index.jpg').toString();
    final pngRes = await http.head(dir.resolve('$index.png'));
    final imagePath = pngRes.statusCode == 200
        ? dir.resolve('$index.png').toString()
        : jpgUrl;

    return Slide(
      index: index,
      imagePath: imagePath,
      subtitles: subtitles,
      audioPaths: audioPaths,
    );
  }
}

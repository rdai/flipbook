import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/slide.dart';
import '../models/story.dart';

const _supportedLangs = ['en', 'zh', 'th'];

class ContentService {
  // Allow overriding the stories base URL via --dart-define=STORIES_BASE=...
  // This is needed for `flutter run` dev mode, which can't serve /stories/.
  // Production and serve.py builds leave this empty and use the page origin.
  static const _storiesBaseOverride =
      String.fromEnvironment('STORIES_BASE', defaultValue: '');

  static String get _storiesBase {
    if (_storiesBaseOverride.isNotEmpty) return _storiesBaseOverride;
    final b = Uri.base;
    return '${b.scheme}://${b.host}${b.hasPort ? ':${b.port}' : ''}/stories/';
  }

  static Future<List<Story>> loadStories() async {
    final base = _storiesBase;
    debugPrint('ContentService: loading from $base');
    final List<String> ids;
    try {
      final res = await http.get(Uri.parse('${base}index.json'));
      debugPrint('ContentService: index.json status=${res.statusCode}');
      if (res.statusCode != 200) return [];
      ids = (jsonDecode(res.body) as List).cast<String>();
      debugPrint('ContentService: found stories $ids');
    } catch (e) {
      debugPrint('ContentService: failed to load index.json — $e');
      return [];
    }

    final results = await Future.wait(ids.map((id) => _loadStory(id, base)));
    return results.whereType<Story>().toList();
  }

  static Future<Story?> _loadStory(String id, String base) async {
    try {
      final res = await http.get(Uri.parse('$base$id/meta.json'));
      if (res.statusCode != 200) {
        debugPrint('ContentService: meta.json missing for $id (${res.statusCode})');
        return null;
      }

      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final slideCount = json['slideCount'] as int;
      final titles = Map<String, String>.from(json['titles'] as Map);

      final slides = await Future.wait(
        List.generate(slideCount, (i) => _loadSlide(id, i + 1, base)),
      );

      return Story(id: id, titles: titles, slides: slides);
    } catch (e) {
      debugPrint('ContentService: failed to load story $id — $e');
      return null;
    }
  }

  static Future<Slide> _loadSlide(String storyId, int index, String base) async {
    final dir = '$base$storyId/';

    // Fetch subtitles (small text files) — all langs concurrently.
    final subtitleFutures = {
      for (final lang in _supportedLangs)
        lang: _tryGet('$dir$lang/$index.txt'),
    };
    // Check audio existence — all langs concurrently.
    final audioFutures = {
      for (final lang in _supportedLangs)
        lang: _tryHead('$dir$lang/$index.mp3'),
    };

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
        subtitles[lang] = utf8.decode(res.bodyBytes).trim();
      }
    }

    final audioPaths = <String, String>{};
    for (final lang in _supportedLangs) {
      final ok = audioResponses[lang];
      if (ok == true) audioPaths[lang] = '$dir$lang/$index.mp3';
    }

    // Prefer .jpg (our standard after optimization). Only HEAD-check for .png
    // if .jpg isn't the obvious choice — avoids an extra request per slide.
    final imagePath = '$dir$index.jpg';

    return Slide(
      index: index,
      imagePath: imagePath,
      subtitles: subtitles,
      audioPaths: audioPaths,
    );
  }

  static Future<http.Response?> _tryGet(String url) async {
    try {
      final res = await http.get(Uri.parse(url));
      if (res.statusCode != 200) return null;
      // Caddy returns index.html (text/html) for missing paths — reject it.
      final ct = res.headers['content-type'] ?? '';
      if (ct.contains('text/html')) return null;
      return res;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> _tryHead(String url) async {
    try {
      final res = await http.head(Uri.parse(url));
      if (res.statusCode != 200) return false;
      final ct = res.headers['content-type'] ?? '';
      return !ct.contains('text/html');
    } catch (_) {
      return false;
    }
  }
}

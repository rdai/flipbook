import 'package:http/http.dart' as http;
import '../models/story.dart';

class CacheService {
  /// Pre-fetches all assets for [story] in [lang] so the service worker
  /// caches them for offline use. Safe to call fire-and-forget.
  static Future<void> cacheStory(Story story, String lang) async {
    final futures = <Future>[];
    for (final slide in story.slides) {
      futures.add(_fetch(slide.imagePath));
      final audio = slide.audioPathFor(lang);
      if (audio != null) futures.add(_fetch(audio));
    }
    await Future.wait(futures);
  }

  /// Pre-fetches all stories in [lang]. Calls [onProgress] after each story.
  static Future<void> cacheAll(
    List<Story> stories,
    String lang, {
    void Function(int done, int total)? onProgress,
  }) async {
    for (var i = 0; i < stories.length; i++) {
      await cacheStory(stories[i], lang);
      onProgress?.call(i + 1, stories.length);
    }
  }

  static Future<void> _fetch(String url) async {
    try {
      await http.get(Uri.parse(url));
    } catch (_) {}
  }
}

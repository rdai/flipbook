import 'package:flutter/foundation.dart';
import '../models/story.dart';
import '../services/content_service.dart';

class StoryProvider extends ChangeNotifier {
  List<Story> _stories = [];
  bool _loading = false;

  List<Story> get stories => _stories;
  bool get loading => _loading;

  Future<void> load() async {
    _loading = true;
    notifyListeners();
    _stories = await ContentService.loadStories();
    _loading = false;
    notifyListeners();
  }

  Story? findById(String id) {
    try {
      return _stories.firstWhere((s) => s.id == id);
    } catch (_) {
      return null;
    }
  }
}

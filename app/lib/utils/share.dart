import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/analytics_service.dart';

const kBaseUrl = 'http://story.surehope.net';

void shareStory(BuildContext context, String storyId, {String? lang}) {
  final url = '$kBaseUrl/$storyId';
  Clipboard.setData(ClipboardData(text: url));
  AnalyticsService().track('story_shared', storyId: storyId, lang: lang);
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('Link copied: $url'),
      duration: const Duration(seconds: 2),
    ),
  );
}

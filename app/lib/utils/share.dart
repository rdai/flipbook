import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const kBaseUrl = 'http://story.surehope.net';

void shareStory(BuildContext context, String storyId) {
  final url = '$kBaseUrl/$storyId';
  Clipboard.setData(ClipboardData(text: url));
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('Link copied: $url'),
      duration: const Duration(seconds: 2),
    ),
  );
}

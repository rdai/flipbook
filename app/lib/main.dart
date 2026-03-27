import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'providers/language_provider.dart';
import 'providers/story_provider.dart';
import 'services/analytics_service.dart';

void main() async {
  usePathUrlStrategy();
  WidgetsFlutterBinding.ensureInitialized();

  await AnalyticsService().init();

  AnalyticsService().track('app_opened');
  AnalyticsService().flush();

  final langProvider = LanguageProvider();
  await langProvider.load();

  final storyProvider = StoryProvider();
  await storyProvider.load();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: langProvider),
        ChangeNotifierProvider.value(value: storyProvider),
      ],
      child: const FlipbookApp(),
    ),
  );
}

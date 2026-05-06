import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/viewer_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/debug_screen.dart';

class _MouseAndTouchScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
      };
}

class FlipbookApp extends StatelessWidget {
  const FlipbookApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flipbook',
      debugShowCheckedModeBanner: false,
      scrollBehavior: _MouseAndTouchScrollBehavior(),
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1a1a2e),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      initialRoute: '/',
      routes: {
        '/': (_) => const HomeScreen(),
        '/settings': (_) => const SettingsScreen(),
        '/debug': (_) => const DebugScreen(),
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/viewer' && settings.arguments is String) {
          return MaterialPageRoute(
            settings: settings,
            builder: (_) => const ViewerScreen(),
          );
        }
        // Deep link: /story_1
        final uri = Uri.tryParse(settings.name ?? '');
        if (uri != null && uri.pathSegments.length == 1) {
          final storyId = uri.pathSegments[0];
          if (storyId.startsWith('story_')) {
            return MaterialPageRoute(
              settings: RouteSettings(name: settings.name, arguments: storyId),
              builder: (_) => const ViewerScreen(),
            );
          }
        }
        return null;
      },
    );
  }
}

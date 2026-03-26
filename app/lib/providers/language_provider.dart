import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/analytics_service.dart';

const _kLangKey = 'selected_language';
const _kAutoPlayKey = 'auto_play_audio';
const _kShowSubtitlesKey = 'show_subtitles';
const _kOnboardingKey = 'has_seen_onboarding';

const supportedLanguages = {
  'en': 'English',
  'zh': '中文',
  'th': 'ภาษาไทย',
};

class LanguageProvider extends ChangeNotifier {
  String _lang = 'en';
  bool _autoPlay = false;
  bool _showSubtitles = true;
  bool _hasSeenOnboarding = false;

  String get lang => _lang;
  bool get autoPlay => _autoPlay;
  bool get showSubtitles => _showSubtitles;
  bool get hasSeenOnboarding => _hasSeenOnboarding;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _lang = prefs.getString(_kLangKey) ?? 'en';
    _autoPlay = prefs.getBool(_kAutoPlayKey) ?? false;
    _showSubtitles = prefs.getBool(_kShowSubtitlesKey) ?? true;
    _hasSeenOnboarding = prefs.getBool(_kOnboardingKey) ?? false;
    notifyListeners();
  }

  Future<void> setLang(String lang) async {
    if (!supportedLanguages.containsKey(lang)) return;
    _lang = lang;
    notifyListeners();
    AnalyticsService().setLang(lang);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLangKey, lang);
  }

  Future<void> setAutoPlay(bool value) async {
    _autoPlay = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAutoPlayKey, value);
  }

  Future<void> setShowSubtitles(bool value) async {
    _showSubtitles = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kShowSubtitlesKey, value);
  }

  Future<void> completeOnboarding(String lang) async {
    _lang = lang;
    _hasSeenOnboarding = true;
    notifyListeners();
    AnalyticsService().setLang(lang);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLangKey, lang);
    await prefs.setBool(_kOnboardingKey, true);
  }
}

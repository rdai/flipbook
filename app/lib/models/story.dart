import 'slide.dart';

class Story {
  final String id;
  final Map<String, String> titles; // lang -> title
  final List<Slide> slides;

  const Story({
    required this.id,
    required this.titles,
    required this.slides,
  });

  String titleFor(String lang) => titles[lang] ?? titles['en'] ?? id;

  String get coverImagePath => slides.isNotEmpty ? slides.first.imagePath : '';
}

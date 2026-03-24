class Slide {
  final int index;
  final String imagePath;
  final Map<String, String> subtitles; // lang -> text
  final Map<String, String> audioPaths; // lang -> asset path

  const Slide({
    required this.index,
    required this.imagePath,
    required this.subtitles,
    required this.audioPaths,
  });

  String subtitleFor(String lang) =>
      subtitles[lang] ?? subtitles['en'] ?? '';

  String? audioPathFor(String lang) =>
      audioPaths[lang] ?? audioPaths['en'];
}

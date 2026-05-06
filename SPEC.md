# Flipbook — Gospel Stories App

## Overview
A multilingual flipbook app for sharing Christian gospel stories. Users swipe through picture-based stories, each with optional subtitles and audio in their chosen language. Built with Flutter targeting PWA first, with Android/iOS later.

---

## Core Features

### 1. Story Library
- App contains a curated list of gospel stories
- Each story has a title and a set of ordered picture slides
- Stories are browsable from a home/library screen

### 2. Flipbook Viewer
- Swipe left/right through slides within a story
- Each slide contains:
  - A full-screen or large image
  - Optional subtitle text (language-aware)
  - Optional audio clip (language-aware)
  - Play/pause button for audio (hidden if no audio for that slide)
- Progress indicator (e.g. dots or slide count)
- Back button to return to story library

### 3. Language Settings
- User selects a language in Settings (e.g. English, Chinese, Thai)
- Selection persists across sessions
- All subtitle text and audio files are served in the selected language
- Fallback to English if content not available in selected language

### 4. Audio Playback
- Per-slide audio clips
- Simple play/pause control
- Auto-stop when swiping to next slide
- No background audio required

---

## Content Structure

```
stories/
  story_1/
    meta.json     # title (per language), slide count
    1.jpg         # slide images, one per slide
    2.jpg
    ...
    en/           # one subfolder per language code
      1.txt       # subtitle for slide 1
      1.mp3       # audio for slide 1
      2.txt
      2.mp3
      ...
    zh/
      1.txt
      1.mp3
      ...
  story_2/
    ...
```

Language subfolders and files are optional — a story or slide with no content for a given language simply shows no subtitle and no audio for that language.

### meta.json example
```json
{
  "id": "story_1",
  "titles": {
    "en": "The Lost Sheep",
    "zh": "失落的羊",
    "th": "แกะที่หายไป"
  },
  "slideCount": 8
}
```

---

## Supported Languages
- English (en) — default/fallback
- Chinese Simplified (zh)
- Thai (th)

Language codes are arbitrary strings — they don't have to be real BCP-47 codes. For example, `zh2` can represent an easier Chinese variant displayed as "中文（易读）" in the UI.

### Adding a language or variant

Two files need to change:

1. **`app/lib/providers/language_provider.dart`** — add an entry to `supportedLanguages`:
   ```dart
   const supportedLanguages = {
     'en': 'English',
     'zh': '中文',
     'zh2': '中文（易读）',   // ← new entry; key = folder name, value = display label
   };
   ```

2. **`app/lib/services/content_service.dart`** — add the code to `_supportedLangs`:
   ```dart
   const _supportedLangs = ['en', 'zh', 'zh2', 'th'];
   ```

Then add content files under `app/assets/stories/story_N/zh2/`. Files are optional per slide — missing ones are silently skipped.

---

## Screens

1. **Home / Story Library** — grid or list of stories with cover image and title
2. **Flipbook Viewer** — full-screen swipeable slides with subtitle + audio
3. **Settings** — language selector (simple dropdown or radio list)

---

## Platform Targets
- Phase 1: PWA (Flutter Web)
- Phase 2: Android APK
- Phase 3: iOS (requires Mac build machine)

---

## Non-Goals (for now)
- User accounts or login
- Offline caching (can add later via service worker)
- Video content
- Story downloads
- Analytics

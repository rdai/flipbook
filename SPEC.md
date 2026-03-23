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
    meta.json          # title (per language), slide count
    slides/
      1/
        image.jpg
        subtitle.en.txt
        subtitle.zh.txt
        subtitle.th.txt
        audio.en.mp3
        audio.zh.mp3
        audio.th.mp3
      2/
        ...
  story_2/
    ...
```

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

## Supported Languages (Phase 1)
- English (en) — default/fallback
- Chinese Simplified (zh)
- Thai (th)

More languages can be added without code changes — just add content files.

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

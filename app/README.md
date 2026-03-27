# Flipbook

Multilingual gospel story PWA built with Flutter web.
Live at **https://story.surehope.net**

## What it is

A swipe-through flipbook of illustrated Bible stories with narration audio and subtitles, supporting English, Chinese (ZH), and Thai (TH). Designed to be shared as a link and work offline as an installable PWA.

## Stories

12 stories under `assets/stories/story_N/`. Each story folder contains:
- `meta.json` — title translations and slide count
- `1.jpg`, `2.jpg`, … — slide images (800×1000 JPEG, optimized with `scripts/optimize_images.js`)
- `1.en.mp3`, `1.zh.mp3`, … — narration audio per language
- `1.en.txt`, `1.zh.txt`, … — subtitle text per language

Story 11 and 12 are placeholder stories demonstrating the subtitle and audio features.

## Analytics

Events are tracked to a Supabase table (`flipbook_events`) using an anonymous device ID. No PII is collected. Events: `app_opened`, `story_opened`, `story_completed`, `audio_played`, `story_shared`. Geolocation is attached via GPS permission (web) with IP fallback. A batch of events is flushed to Supabase after 5 events accumulate or on a 5-minute timer, whichever comes first. Events leftover from the previous session are flushed at startup.

A debug screen is available at Settings → Analytics Debug.

Server-side reverse geocoding runs via cron (`scripts/reverse_geocode.js`) every 6 hours. Analytics queries are in `scripts/reports.sql`.

## Local dev

```bash
cd app
../flutter/bin/flutter run -d chrome
# or build + serve:
../flutter/bin/flutter build web
python3 ../serve.py   # http://localhost:8080
```

## Deploy

```bash
./deploy.sh
```

Builds Flutter web, rsyncs to Amazon Lightsail (`/var/www/html/flipbook`), and deploys scripts to `/home/ubuntu/flipbook-scripts/`. Served by Caddy.

## Image optimization

When adding new story images, run:

```bash
cd scripts
node optimize_images.js
```

Converts PNG → JPEG at 800×1000 max, 85% quality. Reduces file size ~93%.

## External services

| Service | Purpose |
|---|---|
| Supabase (`fbhtkwoipkicfavmdtlz`) | Analytics event storage |
| ipapi.co | IP geolocation fallback |
| OpenStreetMap Nominatim | Reverse geocoding |

# MuKiks — Ad-Free Offline Music Player

[![CI](https://github.com/MagbanuaKarl/mu_kiks/actions/workflows/ci.yml/badge.svg)](https://github.com/MagbanuaKarl/mu_kiks/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)

A clean, **100% free, offline, and ad-free** Flutter music player built for Android. MuKiks indexes your local audio library non-destructively via Android's native `MediaStore` API — it never moves, modifies, or uploads your files.

---

## Features

- **Non-Destructive MediaStore Indexing** — Reads MP3, FLAC, M4A, AAC, OGG, OPUS, and WAV tracks with real duration, artist, album, folder, and embedded album artwork.
- **Smart Library Filters** — Hide short audio clips (configurable minimum duration, default 30s) and exclude noisy folders (WhatsApp Audio, Voice Notes, Ringtones, Call Recordings, etc.).
- **Multi-View Browsing** — Browse by **Songs**, **Albums**, **Artists**, **Folders**, **Playlists**, **Favorites**, and **Recently Played**, with instant search and sorting (Date Added, Name, Most Played).
- **Full Background Playback** — Powered by `just_audio`, `audio_service`, and `audio_session` with Android lock-screen/notification controls, headphone-unplug auto-pause, and call/alarm audio focus handling.
- **Now Playing & Queue Control** — Album art with swipe-to-skip gestures, interactive draggable/removable playing queue, playback speed (`0.75x`–`2.0x`), shuffle/repeat modes, and a **Sleep Timer** (preset minutes or end of current track).
- **Session Restoration** — Automatically restores your last played track, position, shuffle, repeat, and playback speed on reopen.
- **Customizable Appearance** — Dark, AMOLED Black, and Light themes with selectable accent colors.

---

## Architecture

```mermaid
flowchart LR
    MS["Android MediaStore (Kotlin MethodChannel)"] --> Scanner["MusicScanner (Read-Only)"]
    Scanner --> SongProv["SongProvider (Filters, Favorites, Recents, Stats)"]
    SongProv --> UI["Flutter UI (Home, Now Playing, Settings, Playlists)"]
    UI --> PlayerProv["PlayerProvider (State, Queue, Sleep Timer, ValueNotifiers)"]
    PlayerProv --> Handler["AudioPlayerHandler (audio_service + just_audio + audio_session)"]
    Prefs["SharedPreferences / Local JSON"] <--> SongProv
    Prefs <--> PlayerProv
```

---

## Getting Started

### Prerequisites
- Flutter SDK (3.24+ / Dart 3.5+)
- Android SDK & Java 17

### Run Locally
```bash
flutter pub get
flutter run
```

### Test & Analyze
```bash
flutter analyze --no-fatal-infos
flutter test
```

### Build Release APK
```bash
flutter build apk --release
```
The built APK is output to `build/app/outputs/flutter-apk/app-release.apk`.

To sign with your own release keystore, create `android/key.properties` (git-ignored) with `storeFile`, `storePassword`, `keyAlias`, and `keyPassword`.

---

## Permissions

MuKiks uses minimal, Play-Store-compliant permissions:
- `READ_MEDIA_AUDIO` (Android 13+) / `READ_EXTERNAL_STORAGE` (Android 12 and below) — Read-only access to index and play local audio.
- `FOREGROUND_SERVICE` / `FOREGROUND_SERVICE_MEDIA_PLAYBACK` / `POST_NOTIFICATIONS` — Background playback and media notification controls.
- `WAKE_LOCK` — Prevents playback interruption when the screen turns off.

---

## License

MIT — see [LICENSE](LICENSE).

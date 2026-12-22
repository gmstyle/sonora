<p align="center">
  <img src="assets/logo_full.svg" alt="Sonora" width="200">
</p>

<p align="center">
  🎵 An unofficial cross-platform music streaming app for YouTube Music, built with Flutter.
</p>

<p align="center">
  <a href="https://github.com/gmstyle/sonora/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/gmstyle/sonora?style=flat-square"></a>
  <a href="LICENSE"><img alt="License: GPL-3.0-only" src="https://img.shields.io/badge/license-GPL--3.0--only-blue?style=flat-square"></a>
  <img alt="Platforms: Android and Linux" src="https://img.shields.io/badge/platform-Android%20%7C%20Linux-blue?style=flat-square">
  <a href="https://github.com/gmstyle/sonora/releases"><img alt="Total downloads" src="https://img.shields.io/github/downloads/gmstyle/sonora/total?style=flat-square&label=downloads"></a>
</p>

<p align="center">
  <a href="#download">⬇️ Download</a>
</p>

Sonora uses **YouTube Music** as its data source and runs on **Android** (phone and tablet), **Android TV** (sideload) and **Linux desktop**, with one adaptive UI per form factor.

## 📸 Screenshots

| 🖥️ Desktop | 📱 Tablet |
|------------|-----------|
| ![Home on a wide desktop layout](screens/home-wide.png) | ![Home on a tablet layout](screens/home-tablet.png) |
| ![Player on a wide desktop layout](screens/player-wide.png) | ![Player on a tablet layout](screens/player-tablet.png) |

<details>
<summary>📲 Mobile screenshots</summary>

| Home | Player |
|------|--------|
| ![Home on a mobile layout](screens/home-mobile.png) | ![Player on a mobile layout](screens/player-mobile.png) |

</details>

<details>
<summary>📺 Android TV screenshots</summary>

| Home | Now Playing |
|------|-------------|
| ![Home on Android TV](screens/tv-home.png) | ![Now Playing on Android TV](screens/tv-player.png) |

</details>

## ✨ Features

### ▶️ Playback

- Songs, albums, artists, playlists, music videos, podcasts and episodes from YouTube Music
- Music videos play as audio; background playback with a media notification
- Resilient audio streaming, disk caching, and seeking
- Crossfade, 5-band equalizer (Android; Linux uses the system EQ), sleep timer
- Synced lyrics with optional translation
- Unplayable lead tracks are skipped automatically when an album or playlist starts
- Related songs in the player, Chromecast and DLNA casting
- Android Auto: Home, Library, Mixes, Explore, Charts & Moods, podcasts

### 📚 Library & offline

- Unified **Library** hub on phone, tablet, and desktop combining **Local**, **YT Music**, and **Downloads** behind a single source switcher (with quick-source sub-items in the wide sidebar)
- Local library with all categories at one level: favorites, artists, playlists, albums, subscribed podcasts, history, and smart mixes
- Listening history with selective single/batch removal and Undo, temporal grouping, pagination, time-range clear, and full-history search
- YouTube and Spotify playlist import, with manual re-sync for linked playlists
- Dedicated top-level **Stats** screen with listening time, top artists/songs/podcasts/episodes, hourly/weekly charts, and Sonora Wrapped
- Offline downloads and explicit offline mode, with a connectivity banner when the network drops

### 🔐 YouTube account & YT Music library

- **Optional sign-in**: use Sonora anonymously out of the box, or sign in with your YouTube Music account for personalized Home shelves and Quick Picks (sessions are stored encrypted on-device)
- **YouTube Music library & remote sync**: browse your YouTube Music playlists, liked songs, albums, followed artists, and podcasts inside the unified **Library** hub on phone, tablet, and desktop (or in the dedicated **YT Music** sidebar tab on Android TV), create/rename/delete playlists, and sync likes, subscriptions, library saves, and playlist track edits directly from detail screens, context menus, and the player
- **Unified Profile & Settings**: access account details, sign-in, device linking, and Settings from the single profile avatar across phone, tablet, and desktop
- **Android**: sign in directly inside the app via WebView
- **Linux**: sign in directly in a native YouTube window (WebKitGTK), or link the account from a signed-in Android phone with a QR code
- **Android TV**: link your account from a signed-in Android phone over local Wi-Fi by scanning an encrypted QR code (verified with a 6-digit confirmation code)

### 🧭 Explore

- Charts, Moods & Genres, New Releases
- Artist pages with the full album, single and video lists
- Podcast, episode, user and channel pages
- Search across songs, videos, podcasts and users

### ✨ Sonora Ask

- Top-level Ask Hub across phone, tablet, and desktop (hidden on Android TV) with parametric mix/playlist builders, contextual follow-up chips, live progress, Stop/Retry, and Markdown chat
- Interactive native catalog cards (tracks, artists, albums, playlists, podcasts, episodes) that keep full navigation and context menus right inside the chat
- Taste-aware discovery and privacy controls across your library and YouTube Music, plus contextual shortcuts from Search, songs, artists, and local playlists
- Safe Write confirmation cards: review or trim individual tracks from any generated mix or playlist proposal before saving it to your library
- Pulse Drops: proactive discovery cards based on listening trends, with optional local notifications
- Assisted Spotify playlist import disambiguation for ambiguous tracks, track insights, lyrics translation, and optional personal API key (BYOK) in Settings

### 🖥️ Desktop & extras

- Adaptive layouts (phone, tablet, wide) with right-click context menus on desktop, plus a standalone 10-foot Android TV UI with D-pad navigation
- Sonora Pulse themes: light, dark, AMOLED
- Localized Linux tray controls (DBusMenu) and MPRIS; auto-update from GitHub Releases with in-app release notes
- Headless CLI, backup/restore, P2P library sync over Wi-Fi, Sonora Wrapped, English and Italian

## 📱 Supported Platforms

| Platform | Requirement |
|----------|-------------|
| 🤖 Android | Android 11+ (API 30), phone and tablet |
| 📺 Android TV | Sideload APK, 10-foot UI |
| 🐧 Linux | x64 desktop (WebKitGTK 4.1 for direct sign-in; installed by the packages) |

Windows, macOS and iOS are not planned.

<a id="download"></a>
## ⬇️ Download

Grab the latest build from [GitHub Releases](https://github.com/gmstyle/sonora/releases/latest) or add Sonora via Obtainium on Android:

<a href="https://apps.obtainium.imranr.dev/redirect.html?r=obtainium%3A%2F%2Fapp%2F%257B%2522id%2522%253A%2522com.gmstyle.sonora%2522%252C%2522url%2522%253A%2522https%253A%252F%252Fgithub.com%252Fgmstyle%252Fsonora%2522%252C%2522author%2522%253A%2522gmstyle%2522%252C%2522name%2522%253A%2522Sonora%2522%252C%2522additionalSettings%2522%253A%2522%257B%255C%2522apkFilterRegEx%255C%2522%253A%255C%2522app-%2528arm64-v8a%257Carmeabi-v7a%2529-release%255C%255C%255C%255C.apk%255C%2522%252C%255C%2522autoApkFilterByArch%255C%2522%253Atrue%257D%2522%257D"><img alt="Get it on Obtainium" src="https://img.shields.io/badge/Get_it_on-Obtainium-8A2BE2?style=flat-square&logo=android&logoColor=white"></a>

| Platform | File | Notes |
|----------|------|-------|
| 🤖 Android | `app-release.apk` | Universal, signed |
| 🤖 Android | `app-arm64-v8a-release.apk`, `app-armeabi-v7a-release.apk` | Smaller per-ABI builds |
| 📺 Android TV | Same APKs | Sideload, Leanback launcher |
| 🐧 Linux | `sonora-linux-x64.tar.gz` | Portable, with install scripts |
| 🐧 Linux | `.deb` / `.rpm` | Debian/Ubuntu, Fedora/RHEL |

#### Obtainium (Android)

To add `https://github.com/gmstyle/sonora` manually in [Obtainium](https://github.com/ImranR98/Obtainium), use one of these APK filter regexes:

- `app-arm64-v8a-release\.apk` — most modern Android phones, tablets, and TVs
- `app-armeabi-v7a-release\.apk` — older 32-bit devices
- `app-release\.apk` — universal build

> If you manage updates with Obtainium, you can turn off Sonora's built-in automatic update check in **Settings**.

## 🚀 Getting Started

### Prerequisites

- Flutter 3.47+ (stable channel)
- Android Studio for Android builds
- Chromium / Chrome in `PATH` (optional on Linux, used for PO tokens on signed-in sessions)

<details>
<summary>Linux build dependencies</summary>

```bash
sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev liblzma-dev \
  libmpv-dev libayatana-appindicator3-dev libx11-dev libxi-dev \
  libwebkit2gtk-4.1-dev libsoup-3.0-dev
```

</details>

### Build from source

```bash
git clone https://github.com/gmstyle/sonora.git
cd sonora

flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter gen-l10n
```

Run it:

```bash
flutter run
```

Release builds:

```bash
flutter build apk --release
flutter build linux --release
```

### ⌨️ Headless CLI

```bash
curl -fsSL https://raw.githubusercontent.com/gmstyle/sonora/dev/install.sh | bash
sonora search "the beatles" --limit 5
```

See [CLI documentation](docs/CLI.md) for every command and option.

## 🛠️ Development

Stack: Flutter 3.47+, Riverpod, go_router, Drift, just_audio, [dart_ytmusic_api](https://github.com/gmstyle/dart_ytmusic_api), youtube_explode_dart.

Architecture, database, audio engine and the release pipeline are documented in [SONORA-DEV-DOCS.md](docs/SONORA-DEV-DOCS.md); the UI contract is in [DESIGN.md](docs/DESIGN.md).

- Bugs and feature requests: [GitHub Issues](https://github.com/gmstyle/sonora/issues)
- Pull requests are welcome

Checks before opening a PR:

```bash
dart format .
flutter analyze
flutter test --exclude-tags integration
```

Regenerate after a Drift schema or localization change:

```bash
dart run build_runner build --delete-conflicting-outputs
flutter gen-l10n
```

## ❤️ Support

If Sonora is useful to you, a small donation is always appreciated.

[![Donate with PayPal](https://img.shields.io/badge/Donate-PayPal-00457C?logo=paypal&logoColor=white)](https://paypal.me/gmstyle)

## 📄 License

Distributed under the [GNU General Public License v3.0](https://www.gnu.org/licenses/gpl-3.0.html) (GPL-3.0-only). See [LICENSE](LICENSE) for the full text.

This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, version 3 of the License.

Copyright © 2026 Gabriele Martina.

The complete source code is available at <https://github.com/gmstyle/sonora>.

### Disclaimer

Sonora is an independent, unofficial third-party client and is not affiliated with, endorsed by, or sponsored by YouTube or Google LLC. YouTube and YouTube Music are trademarks of Google LLC, and all other trademarks belong to their respective owners. The developer does not collect personal data, and Sonora does not host, distribute, or sell copyrighted material; all content belongs to its respective owners. This project is for educational purposes only. The developer does not encourage illegal activity and is not responsible for misuse of the software.

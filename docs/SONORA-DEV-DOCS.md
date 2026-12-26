# SONORA — Developer Documentation

## 1. Architectural Overview

Sonora is a cross-platform Flutter music streaming app that uses **YouTube Music** as its data source via `dart_ytmusic_api` and `youtube_explode_dart` for stream URL resolution.

**Main stack:**

| Component | Library | Version |
|---|---|---|
| Framework | Flutter | 3.50.3 (CI stable; `pubspec.yaml` floor `>=3.47.0`) |
| Design system | `material_ui` | ^1.10.0 |
| State Management | `flutter_riverpod` | ^3.5.0 |
| Navigation | `go_router` | ^18.0.1 |
| Local Database | `drift` + `drift_flutter` | ^2.35.2 / ^0.3.1 |
| Media Playback | `just_audio` + `audio_service` | ^0.10.4 / ^0.18.18 |
| Linux audio backend | `just_audio_media_kit` + `media_kit_libs_linux` | ^2.1.0 / ^1.1.3 |
| Fonts | `google_fonts` | ^9.0.0 |
| YTM Data | `dart_ytmusic_api` | git (`gmstyle/dart_ytmusic_api`) |
| Stream URL | `youtube_explode_dart` | git (`gmstyle/youtube_explode_dart`) |
| WebView JS Runner | `youtube_explode_webview` | git (`gmstyle/youtube_explode_dart`, `packages/youtube_explode_webview`) |
| HTTP & AI transport | `dio` | ^5.9.2 |
| Markdown rendering | `gpt_markdown` | ^1.4.1 |
| Casting | `dart_cast` | ^0.8.1 |

**Material UI.** Sonora imports `package:material_ui/material_ui.dart` (not `package:flutter/material.dart`). Themes and widgets use `material_ui` types (`ThemeData`, `ColorScheme`, `TextTheme`). `MaterialApp.router` in `main.dart` sets `localizationsDelegates` to `AppLocalizations.delegate` plus `GlobalMaterialLocalizations.delegates` from `material_ui` (do not use the generated `AppLocalizations.localizationsDelegates` list, which still pulls legacy SDK Material/Cupertino delegates). A full-player title that does not fit scrolls via `OverflowTitle`; `Settings.reduceEffects` keeps it as a single ellipsized line.

**Why `just_audio`.** In-app video playback was removed: catalog music videos still exist and play as **audio**. Android uses ExoPlayer through `just_audio` (no `libmpv.so` in the APK). Linux uses `just_audio_media_kit` (libmpv). Controllers talk to a vendor-neutral `PlaybackEngine`; `audio_service` still owns the MediaSession, notification, Android Auto, and MPRIS. Sonora's `LocalAudioProxyServer` + `MediaCacheService` stay in front of YouTube (403/429, Range, LRU lookahead) — `LockCachingAudioSource` is not used. Shuffle stays in `SkipNavigator` because `just_audio_media_kit` ignores `shuffleOrder`.

**Architecture**: Clean Architecture with 3 layers — `data/`, `domain/`, `presentation/`. Types from `dart_ytmusic_api` (`SongDetailed`, `ArtistFull`, `PodcastFull`, `EpisodeFull`, `UserFull`, `ChartsResult`, etc.) are used directly without mapping. Local entities (liked songs, playlists, subscribed podcasts, saved episodes, etc.) are PODO in `domain/models/library_models.dart`.

---

## 2. Code Structure

```
lib/
├── main.dart                          # App bootstrap + ProviderScope overrides
├── cli/                               # Headless CLI (see docs/CLI.md)
│   ├── cli_output.dart                # Text/JSON output formatter
│   ├── sonora_cli_provider.dart       # CLI dependency injection
│   └── commands/                      # Command implementations
│       ├── search_command.dart
│       ├── play_command.dart
│       ├── download_command.dart
│       ├── library_command.dart
│       └── history_command.dart
├── core/
│   ├── constants/
│   │   ├── app_constants.dart         # kGitHubRepo*, breakpoints, wide layout tokens
│   │   ├── ai_constants.dart          # kAskProxyBaseUrl, kDeepSeekModelId, kAskDailyCreditLimit
│   │   └── api_constants.dart         # gl/hl defaults
│   ├── errors/
│   │   ├── failures.dart              # sealed class Failure (4 variants)
│   │   └── youtube_rate_limited_exception.dart # Post-429 cool-down fail-fast
│   ├── extensions/
│   │   ├── duration_ext.dart           # Duration → "3:45"
│   │   ├── stat_format.dart            # int.toCompact(), stripYtLabel(), nullIfEmpty
│   │   └── string_ext.dart             # String extensions
│   ├── theme/
│   │   ├── app_theme.dart              # Pulse ThemeData light/dark/amoled
│   │   ├── player_colors.dart          # Dark player overlay palette
│   │   └── sonora_pulse_tokens.dart    # Pulse colors, radii, gradients
│   ├── utils/
│   │   ├── backup_utils.dart           # JSON serialize/deserialize (no I/O)
│   │   ├── linux_single_instance.dart  # Unix-socket single-instance + argv URI forward
│   │   ├── linux_tray_models.dart      # DBusMenu model structs for Linux tray actions
│   │   ├── linux_tray_service.dart     # System tray for Linux (tray_manager + localized DBusMenu)
│   │   ├── notification_utils.dart     # Android foreground notification for download
│   │   ├── playlist_url_parser.dart    # YouTube / Spotify playlist URL → id
│   │   └── platform_utils.dart         # isAndroid, isLinux helpers
│   └── link/                           # sonora:// build/parse/share + inbound handler
│       ├── sonora_link.dart
│       └── sonora_link_handler.dart
├── data/
│   ├── datasources/
│   │   ├── ai/
│   │   │   └── deepseek_http_datasource.dart # OpenAI-compatible DeepSeek proxy + BYOK HTTP client
│   │   ├── local/
│   │   │   ├── database.dart           # Drift AppDatabase (schema v28) — pure Dart
│   │   │   ├── database_connection.dart # Flutter-specific driftFlutter() connection factory
│   │   │   ├── database.g.dart         # Generated by build_runner
│   │   │   ├── tables/                 # 18 Drift tables (incl. play_events, ask_*, liked_podcasts, liked_episodes, spotify_match_cache, queue_meta)
│   │   │   └── daos/                   # 5 DAOs (library, playlists, downloads, history, ask)
│   │   └── remote/
│   │       ├── ytmusic_datasource.dart # Wrapper for dart_ytmusic_api
│   │       ├── spotify_playlist_datasource.dart # Public Spotify embed → track list
│   │       ├── stream_datasource.dart  # youtube_explode_dart → stream URL (quality-aware)
│   │       ├── youtube_client_policy.dart # Cookieless vs authenticated client classification + CDN UA mapping
│   │       ├── ytm_session_http_client.dart # Shared YTM cookies/auth + cookieless isolation for explode
│   │       └── youtube_request_scheduler.dart # Concurrency + 429 cool-down gate
│   ├── repositories/
│   │   ├── ask_storage_repository_impl.dart
│   │   ├── deepseek_llm_repository_impl.dart
│   │   ├── music_repository_impl.dart
│   │   ├── library_repository_impl.dart
│   │   └── queue_repository_impl.dart
│   └── services/
│       ├── cast_service.dart           # multi-protocol casting (Chromecast, DLNA)
│       ├── device_link.dart            # AES-256-GCM LAN QR offer + SAS confirmation code
│       ├── device_link_server.dart     # Ephemeral LAN HTTP server receiving sealed sessions
│       ├── js_runner_factory.dart      # WebViewJsRunner (Android) / ChromiumCdpJsRunner (Linux)
│       ├── local_audio_proxy_server.dart # 127.0.0.1 loopback HTTP proxy server (shelf) for direct + SABR streams
│       ├── media_cache_service.dart    # LRU disk cache service (500MB max limit)
│       ├── sabr_proxy_session.dart     # Sparse .tmp HTTP 200/206 bridge + time-based SABR seek
│       ├── sync_service.dart           # P2P local synchronization service
│       ├── webview_cookie_reader.dart  # Android WebView cookie export helper
│       ├── youtube_account_service.dart # Applies, persists, and clears the YTM session
│       └── youtube_session_store.dart  # youtube_session.json (auth cookies + cached AccountInfo)
├── domain/
│   ├── media/
│   │   └── stream_quality_selector.dart # audioOnly (tiered) / muxed (best bitrate)
│   ├── models/
│   │   ├── ask_capabilities.dart       # Feature gates resolved from DeepSeek backend + connectivity
│   │   ├── ask_chat_models.dart        # Chat turns, attachments (mix/playlist_write/artists/tracks/albums/playlists/podcasts/episodes/insights), Pulse Drops
│   │   ├── library_models.dart         # PODO (LikedSong, FollowedArtist, LikedPodcast, LikedEpisode, History, …)
│   │   ├── playlist_import.dart        # Spotify snapshot + PlaylistImportResult
│   │   ├── queue_track.dart            # QueueTrack + contentType (song|video|episode) + podcastBrowseId
│   │   └── media_quality.dart          # MediaQuality { high, mid, low }
│   ├── repositories/
│   │   ├── ask_storage_repository.dart
│   │   ├── grounded_llm_repository.dart
│   │   ├── llm_chat_repository.dart
│   │   ├── llm_completion_repository.dart
│   │   ├── music_repository.dart
│   │   ├── library_repository.dart
│   │   └── queue_repository.dart
│   └── usecases/
│       ├── ai/                         # AskAgentUseCase, AskToolExecutor (18 tools), Pulse Drops, Safe Write, Spotify match
│       ├── backup/
│       │   ├── export_backup_use_case.dart   # backup JSON version 3
│       │   ├── import_backup_use_case.dart
│       │   └── merge_library_use_case.dart # SQLite / P2P merge (incl. podcasts & episodes)
│       ├── download/
│       │   └── start_download_use_case.dart
│       ├── home/
│       │   ├── get_discover_suggestions_use_case.dart
│       │   ├── get_new_releases_use_case.dart
│       │   └── get_similar_artists_suggestions_use_case.dart
│       ├── player/
│       │   ├── play_video_id_use_case.dart
│       │   ├── play_album_use_case.dart
│       │   ├── play_playlist_use_case.dart
│       │   ├── play_podcast_use_case.dart  # episode → MediaItem with contentType=episode
│       │   ├── queue_use_case.dart
│       │   ├── resolve_lead_track.dart     # skips unplayable lead tracks when starting collections
│       │   └── start_radio_use_case.dart
│       ├── playlist/
│       │   ├── sync_youtube_playlist_use_case.dart
│       │   ├── import_spotify_playlist_use_case.dart  # match Spotify tracks on YTM
│       │   ├── refresh_linked_playlist_use_case.dart
│       │   ├── spotify_ytm_match_pipeline.dart # match pipeline + batch Ask disambiguation
│       │   ├── import_remote_playlist_use_case.dart   # YouTube vs Spotify router
│       │   └── ytmusic_track_matcher.dart
│       └── update/
│           └── check_for_updates_use_case.dart
├── l10n/
│   ├── app_en.arb                      # English
│   ├── app_it.arb                      # Italian
│   └── app_localizations_{en,it}.dart   # Generated
└── presentation/
    ├── app/
    │   └── router.dart                  # go_router StatefulShellRoute
    ├── providers/                       # Riverpod providers
    │   ├── player_provider.dart          # PlayerNotifier + PlayerState + PlayerSubView
    │   ├── cast_provider.dart            # CastNotifier + CastState (discovery/session)
    │   ├── sync_provider.dart            # SyncNotifier + SyncState (P2P synchronization)
    │   ├── settings_provider.dart        # SettingsNotifier (SharedPreferences)
    │   ├── stats_provider.dart           # StatsNotifier + StatsState (music + podcast stats)
    │   ├── theme_provider.dart           # themeModeProvider, lightThemeProvider, darkThemeProvider
    │   ├── library_notifier.dart         # CRUD library (songs, albums, podcasts, episodes, …)
    │   ├── download_provider.dart        # Download progress (DownloadsNotifier)
    │   ├── update_notifier.dart          # GitHub release check
    │   ├── palette_provider.dart         # Dominant color extraction per image
    │   ├── action_feedback_provider.dart  # Toast feedback messages
    │   ├── android_tv_provider.dart      # Android TV shell dispatch flag
    │   ├── ask_llm_provider.dart         # AskCapabilities, quota, DeepSeek & Ask use-case providers
    │   ├── ask_notification_service.dart # Pulse Drop local notifications (ask_drop:{id} payload)
    │   ├── ask_storage_provider.dart     # Reactive Ask conversations/messages/drops streams
    │   ├── youtube_account_provider.dart # YoutubeAccountNotifier + youtubeAccountInfoProvider
    │   ├── ytm_library_notifier.dart     # YtmLibraryNotifier remote YTM mutations & targets
    │   ├── play_podcast_use_case_provider.dart
    │   └── ... (DI wiring providers)
    ├── shared/
    │   ├── layouts/                      # app_shell, mobile_shell, tablet_shell, wide_shell, shell_destinations (5-tab primaryShellDestinations + tvDestinations)
    │   └── widgets/                      # shared cards (incl. PodcastCard), tiles, MobileSharedTopBar (1-action Avatar), YoutubeAccountSheet (unified Profile & Settings Hub), AskIcon, YtmLogoIcon, YtmDetailActionButton, ContextMenuSheet facade + context_menu/ (incl. ytm_context_actions, ytm_playlist_picker_sheet)
    └── features/
        ├── home/                         # HomeScreen + 3 layouts + HomeSectionRenderer (podcast/episode cards)
        ├── search/                       # SearchScreen: catalog results plus local library matches
        ├── explore/                      # ChartsScreen, MoodsScreen, MoodPlaylistsScreen, NewReleasesScreen
        ├── browse_section/               # BrowseSectionScreen (generic section browser)
        ├── artist/                       # ArtistScreen + stats row + description + albums/singles/videos show-all
        ├── album/                        # AlbumScreen + AlbumProvider
        ├── playlist/                     # PlaylistScreen + PlaylistProvider
        ├── podcast/                      # PodcastScreen + EpisodeScreen + providers
        ├── user/                         # UserScreen + UserVideosScreen + UserPlaylistsScreen
        ├── player/                       # Playback Engine (facade + controllers):
        │   ├── audio_handler.dart        # SonoraAudioHandler — audio_service facade, transport, wiring
        │   ├── playback_engine.dart      # Vendor-neutral PlaybackEngine port (volume 0..1, replace)
        │   ├── just_audio_playback_engine.dart # Production engine (ExoPlayer / just_audio_media_kit)
        │   ├── queue_controller.dart     # Queue mutations, section tags, persist/sync
        │   ├── track_url_resolver.dart   # Lazy URL resolve + lookahead prefetch
        │   ├── playback_restore_controller.dart  # Cold start / warm resume
        │   ├── playback_recovery_controller.dart # Error retry, offline fallback, net resume
        │   ├── playback_volume_controller.dart   # Crossfade, transition mute, cast-aware volume
        │   ├── playback_state_publisher.dart     # PlaybackState projection + dedupe
        │   ├── skip_navigator.dart       # Skip next/prev index + shuffle history
        │   ├── player_media_controls.dart        # Notification MediaControl builder
        │   ├── like_controller.dart      # Current-track like state (song vs episode)
        │   ├── equalizer_controller.dart # AndroidEqualizer (5 Sonora bands interpolated)
        │   ├── cast_playback_controller.dart     # Chromecast / DLNA cast session
        │   ├── android_auto_browser_controller.dart # AA browse (Explore/Charts/Moods/Podcasts) & voice search
        │   ├── player_sheet.dart / player_sheet_mobile.dart / mini|full_player_content.dart
        │   ├── layouts/                  # mobile / tablet / wide / fullscreen overlay
        │   └── widgets/                  # controls, queue_sheet, related_view, cast_dialog, equalizer_panel, …

        ├── library/                      # Unified LibraryScreen (LibrarySource: local | ytMusic | downloads, lazy IndexedStack) + flat 7 local tabs + PlaylistDetailView
        │   ├── layouts/                  # library_mobile_layout.dart, library_tablet_layout.dart, library_wide_layout.dart
        │   └── widgets/                  # library_source_bar, library_split_layout, tab views (incl. podcasts_tab, history_tab with selective removal/range clear/pagination, sonora_wrapped_view)
        ├── stats/                        # Top-level adaptive StatsScreen (/stats) + widgets/ (stats_summary_cards, stats_ranking_cards, stats_charts)
        ├── downloads/                    # DownloadsScreen (embedded in LibraryScreen across all platforms): completed_downloads_view, download_group_actions, downloads_active_list, downloads_filter_controls
        ├── ask/                          # AskScreen (/ask top-level tab on mobile/tablet/wide; hidden on TV) + AskChatNotifier + Rich Cards + Guided Sheets + Follow-up Chips + Pulse Drops
        ├── ytm_library/                  # YtmLibraryScreen (embedded in LibraryScreen across all platforms) + YtmLibraryFeedNotifier + split/mobile layouts + playlist create/rename dialog
        ├── settings/                     # SettingsScreen (/settings branch opened from unified Profile & Settings Hub on all platforms) + 3 layouts + local_sync_panel + youtube_login_* + device_link_*
        └── tv/                           # Android TV 10-foot UI (TvShell, TvYoutubeAccountDialog, TvLibraryScreen hub, TvYtmLibraryScreen, TvDownloadsScreen, TvDownloadCollectionScreen, dedicated TV screens & widgets)
```

At repository root, `workers/ask-proxy/` hosts the TypeScript Cloudflare Worker proxy backed by Cloudflare Secrets Store and Workers KV (see §24).

---

## 3. CLI Architecture

A standalone headless CLI shares the same data layer as the GUI, usable from the shell without launching Flutter.

### 3.1 Entry point

**`bin/sonora.dart`** — a pure Dart script using `package:args` for argument parsing. It dispatches to the appropriate command handler and prints text or JSON output via `CliOutput`.

### 3.2 Dependency injection

**`lib/cli/sonora_cli_provider.dart`** initialises dependencies without Flutter, in two stages:

- `initializeLocal()` — `AppDatabase` via `NativeDatabase` (Drift's pure-Dart VM driver) + `LibraryRepositoryImpl`. Used by `play` (completed downloads), `library`, and `history`. No Innertube contact.
- `initializeRemote()` — local store plus `YTMusic` / `YtmusicDatasource`, `MusicRepositoryImpl`, `StreamDatasource` (wired with `YtmSessionHttpClient` and, on Linux, `ChromiumCdpJsRunner` → `BotGuardPoTokenProvider` + `RunnerEJSSolver` when a Chromium binary is in `PATH`), and `Dio`. Used by `search`, `download`, and `play` only when the `videoId` is not already downloaded.

`bin/sonora.dart` picks the stage from the command; `play` can upgrade to remote mid-command if `resolveCompletedDownloadUrl` finds nothing.

### 3.3 Command classes

Each command in `lib/cli/commands/` implements a single `execute(ArgResults)` method returning `CliOutput`:

| Command | File | Description |
|---------|------|-------------|
| `search` | `search_command.dart` | Search songs, albums, artists, playlists, videos |
| `play` | `play_command.dart` | Play a completed local download (offline) or stream via mpv/ffplay/vlc; `--player url` prints the URI |
| `download` | `download_command.dart` | Download song via `StreamDatasource` (`getManifest` + `downloadStreamToFile`, direct & SABR) |
| `library` | `library_command.dart` | List/add/remove library items |
| `history` | `history_command.dart` | View, remove items from (`--remove`), or clear listening history |

### 3.4 Output formatting

**`lib/cli/cli_output.dart`** provides a unified output model with `toText()` and `toJson()` methods. All commands accept `--json` for machine-readable output.

### 3.5 Database refactoring for CLI

`database.dart` was refactored to be **pure Dart** (no `drift_flutter` import) so it can be imported from the CLI. A new `database_connection.dart` contains the Flutter-specific `driftFlutter()` call and re-exports `AppDatabase`. The GUI uses `createAppDatabase()` from `database_connection.dart` while the CLI passes `NativeDatabase` directly.

### 3.6 CLI-specific running

```bash
# One-liner install (recommended)
curl -fsSL https://raw.githubusercontent.com/gmstyle/sonora/dev/install.sh | bash

# Direct execution (requires project checkout)
dart run bin/sonora.dart search "the beatles" --limit 5

# Wrapper (created by install.sh, or manually)
~/.local/bin/sonora play "mQER0A0ej0M" --player mpv
```

The install script (`install.sh` in the repo root) automates the full setup: clone, `flutter pub get`, `build_runner`, and wrapper creation.

The CLI cannot run under `flutter pub run` because `sqlite3` native assets require the system Dart VM.

---

## 4. Conventions & Rules

### 4.1 Presentation Layer Rule

No widget ever directly calls `ref.read(*repositoryProvider)`. Allowed paths:

1. **Use Case** (`domain/usecases/`) — orchestrates ≥2 repository/datasource calls
2. **LibraryNotifier** — CRUD on `LibraryRepository`, single repository call
3. **FutureProvider 1:1** — read-only (e.g. `albumProvider → repo.getAlbum()`)

### 4.2 Provider Naming Convention

| Pattern | Usage | Example |
|---|---|---|
| `*Provider` | Read-only state or DI wiring | `homeSectionsProvider`, `databaseProvider` |
| `*Notifier` | Mutable state | `SettingsNotifier`, `LibraryNotifier`, `DownloadsNotifier` |
| `*NotifierProvider` | Provider exposing a Notifier | `playerStateProvider`, `settingsProvider` |

### 4.3 Error Handling

The domain layer uses `sealed class Failure` for typed errors (Server, Cache, Network, Unknown). The presentation layer uses:

- `ErrorRetryWidget` for inline error states
- `ActionFeedbackNotifier` / `FeedbackToast` for transient confirm and error messages
- `OfflineBanner` for persistent offline / connection state
- `PlayerNotifier.hasError` / `errorMessage` for playback errors (surfaced via action feedback)

### 4.4 Stat Formatting

Fields like `playCount`, `viewCount`, `subscriberCount` come from the API in mixed formats:

- **`int` numeric** → `int.toCompact()` (e.g. 9200000 → "9.2M", 1500 → "1.5K")
- **`String` YTM-formatted** → `stripYtLabel()` (e.g. "51M plays" → "51M", "1.2K views" → "1.2K")
- **`String?` nullable** → `.nullIfEmpty` to convert empty strings to null

### 4.5 Localization

ARB files in `lib/l10n/`: `app_en.arb` (primary) + `app_it.arb`. After modification:

```bash
flutter gen-l10n
```

Keys cover: navigation, artist, album, playlist, podcast, episode, library, downloads, search, settings, player, cast, context menu, home/explore, stats/wrapped, and common actions.

### 4.6 Playlist import & linked sync

Library → Playlists → import accepts a YouTube Music / YouTube playlist URL (or id) **or** a public Spotify playlist URL (`open.spotify.com/playlist/…`, `spotify:playlist:…`).

- **YouTube**: `SyncYoutubePlaylistUseCase` loads the playlist via `dart_ytmusic_api` and copies videos into a **linked** local playlist, writing `displayArtists` plus `artistsJson` when YouTube Music credits more than one artist.
- **Spotify**: `SpotifyPlaylistDatasource` reads the public embed page (`/embed/playlist/{id}`) `__NEXT_DATA__` JSON (no Spotify API key). Each track is resolved via `SpotifyYtmMatchPipeline` (`YtmusicDatasource.searchSongs` + `YtMusicTrackMatcher` title/artist/duration score), with optional batch Ask disambiguation (`ResolveSpotifyAmbiguousTracksUseCase` and `RewriteSpotifySearchQueryUseCase`) when candidates tie or miss cleanly. Unmatched tracks are skipped; duplicate YouTube ids in the same playlist are skipped because `playlist_entries` is keyed on `(playlistId, videoId)`. Matched hits persist the YouTube Music `artists` list as `artistsJson` so the library context menu can show **Go to Artist** vs **Go to Artists**. Successful Spotify→YTM matches are stored in `spotify_match_cache` (keyed by Spotify track URI) for faster re-sync.
- Private Spotify playlists and the embed ~100-track cap are limitations of the public embed, not of the official Spotify Web API.

`ImportRemotePlaylistUseCase` chooses the path from `PlaylistUrlParser`.

#### Linked playlists (manual pull sync)

Imported playlists stay **linked** to the remote source (`linkStatus = linked`, plus `sourceKind` / `remoteId` / `remoteName` / `lastSyncedAt` on `local_playlists`).

| Action | Behavior |
|---|---|
| **Sync** | Confirm dialog (remote wins on tracks/order; custom name kept), then blocking progress dialog. `RefreshLinkedPlaylistUseCase` fetches the remote snapshot, resolves tracks (YouTube directly; Spotify via match cache + matcher), then `replacePlaylistEntries` (transactional delete+insert). Returns `PlaylistSyncResult` (`added` / `removed` / `reordered` / `skipped`). |
| **Spotify rate limit** | Public Spotify embed CDN lags the app by hours. After import and after each **successful** sync, Sync stays disabled for **12 hours** (`lastSyncedAt` + `kSpotifySyncCooldown`). Button label stays static (no countdown). YouTube has no rate limit. |
| **Unlink** | Clears link fields and sets `linkStatus = unlinked` — local fork, no further sync. |
| **Re-import same URL** | Dedupes on `(sourceKind, remoteId)` and offers sync instead of creating a duplicate (`PlaylistAlreadyLinkedException`). Same 12h Spotify gate applies. |

Sync is **manual only** (detail actions + custom-playlist context menu). Sonora never pushes changes back to Spotify/YouTube. Legacy imports are backfilled on migration to schema v24 by parsing description text (`Synced from YouTube (ID: …)` / `Imported from Spotify (ID: …)`).

---

## 5. Drift Database — Schema v28

### 5.1 Tables

| Table | PK | Key Fields | Notes |
|---|---|---|---|
| `liked_songs` | videoId | title, artist, thumbnailUrl, artistId, albumId, **artistsJson**, addedAt, isVideo, duration | v8: +artistId/albumId, v12: +isVideo, v14: +duration, **v21: +artistsJson** |
| `followed_artists` | artistId | name, thumbnailUrl, addedAt | v13: +addedAt |
| `liked_albums` | albumId | name, artistName, artistId, thumbnailUrl, year, addedAt | v7: new, v17: +artistId |
| `liked_playlists` | playlistId | name, thumbnailUrl, videoCount, addedAt | v7: new |
| `liked_podcasts` | browseId | name, authorName, authorId, thumbnailUrl, episodeCount, addedAt | **v20: new** — subscribed podcasts |
| `liked_episodes` | videoId | browseId, name, podcastName, podcastBrowseId, thumbnailUrl, durationSec, date, addedAt | **v20: new** — saved episodes |
| `local_playlists` | id (auto) | name, description, createdAt, **sourceKind**, **remoteId**, **remoteName**, **lastSyncedAt**, **linkStatus** | **v24: link meta** (`local`\|`linked`\|`unlinked`; sourceKind `youtube`\|`spotify`) |
| `playlist_entries` | (playlistId, videoId) | position, title, artist, **artistsJson**, thumbnailUrl, isVideo, duration | v9: +title/artist/thumbnailUrl, v12: +isVideo, v16: +duration, **v22: +artistsJson** |
| `spotify_match_cache` | spotifyTrackUri | videoId, title, matchedAt, score | **v24: new** — Spotify URI → YTM videoId |
| `downloads` | videoId | title, artist, **artistsJson**, thumbnailUrl, localPath, format, fileSize, downloadedAt, status, isVideo, isExplicit, **collectionId**, **collectionType**, **collectionName**, **collectionIndex** | v5/v6: +title/artist/thumbnailUrl, v11: +isVideo, v15: +isExplicit, **v21: +artistsJson**, **v23: +collection\***, **v25: +collectionIndex** |
| `history` | id (auto) | videoId, title, artist, thumbnailUrl, playedAt, playCount, isVideo, duration, **contentType**, **podcastBrowseId** | v4: +thumbnailUrl, v11: +isVideo, v14: +duration, **v20: +contentType (`song`\|`video`\|`episode`) + podcastBrowseId** |
| `play_events` | id (auto) | videoId, title, artist, thumbnailUrl, playedAt, playCount, isVideo, duration, isExplicit, contentType, podcastBrowseId | **v28: new** — per-play event log (indexed on `played_at`, `video_id`) for annual Wrapped; legacy `history` rows backfilled on upgrade |
| `search_history` | id (auto) | query, **queryKey**, searchedAt | **v26: +queryKey** (unique, trimmed lowercase) — one row per query; upsert refreshes `query` / `searchedAt` |
| `queue_items` | position (auto) | videoId, title, artist, albumTitle, thumbnailUrl, durationSec, isVideo, streamUrl, artistId, albumId, **artistsJson**, **section** | v3: +streamUrl, v10: +artistId/albumId, v18: +section, **v21: +artistsJson** |
| `queue_meta` | id (=0) | currentIndex, currentVideoId, positionMs, shuffleMode, repeatMode, updatedAt | **v19: new** — single-row playback pointer co-located with queue (atomic persist with `queue_items`) |
| `ask_conversations` | id | title, createdAt, updatedAt | **v27: new** — Sonora Ask chat sessions |
| `ask_messages` | id | conversationId (FK cascade), role, content, attachmentsJson, toolNamesJson, isError, createdAt | **v27: new** — messages and rich interactive cards |
| `ask_proactive_drops` | id | kind, title, body, starterPrompt, seedId, createdAt, readAt, dismissedAt | **v27: new** — proactive Pulse Drops with read/dismiss state |

### 5.2 Code Generation

```bash
dart run build_runner build --delete-conflicting-outputs
```

Generated file: `database.g.dart`. **Every table modification** requires:

1. Increment `schemaVersion` in `database.dart`
2. Add migration in `MigrationStrategy.onUpgrade`
3. Re-run `build_runner`

### 5.3 Backup JSON format (version 3)

`ExportBackupUseCase` writes a JSON document with `"version": 3`. Keys:

| Key | Contents |
|---|---|
| `likedSongs` / `followedArtists` / `likedAlbums` / `likedPlaylists` | Music library |
| `likedPodcasts` / `likedEpisodes` | **v3** — subscribed podcasts + saved episodes |
| `localPlaylists` (+ entries) | Custom playlists |
| `history` / `searchHistory` | Listening + search history (history may include `contentType` / `podcastBrowseId`) |
| `settings` | Portable prefs — see §12 |

The optional `settings` object uses the SharedPreferences key names from §12 (`Settings.toBackupMap` + `EqualizerState.toBackupMap`). Device-local `downloadPath` and runtime/migration keys are omitted. Import applies the map via `SettingsNotifier.applyBackupMap` / `EqualizerNotifier.applyBackupMap` and ignores unknown keys. Older zips that only have `streamQuality` still apply that value to `streamAudioQuality`.

`ImportBackupUseCase` and `MergeLibraryUseCase` (P2P sync) restore/merge the library keys. Older backups without podcast keys remain valid (empty lists). P2P merge does not apply the `settings` object.

---

## 6. Media Engine — Important Details

### 6.1 `SonoraAudioHandler` + controllers

`SonoraAudioHandler` (`audio_handler.dart`) extends `BaseAudioHandler` from `audio_service`. It is the **facade** registered with `AudioService.init`: it owns a `PlaybackEngine` (`JustAudioPlaybackEngine`), exposes the public playback/queue API to `PlayerNotifier` / tray / notifications, and wires specialized **controllers**. Controllers never hold a back-reference to `SonoraAudioHandler`; they receive `PlaybackEngine`, repositories, and narrow callbacks (`requestPlay`, queue getters, cast predicates, …).

```
                    ┌──────────────────────────────────────┐
                    │         SonoraAudioHandler           │
                    │  (facade: transport, setQueue/playNow│
                    │   skip, AA overrides, cast forward)  │
                    └───────────────┬──────────────────────┘
                                    │ constructs / delegates
          ┌─────────────┬───────────┼───────────┬─────────────┐
          ▼             ▼           ▼           ▼             ▼
   QueueController  TrackUrl   Playback*    SkipNavigator  CastPlayback
                    Resolver   Restore/     PlayerMedia    Controller
                               Recovery/    Controls       AndroidAuto
                               Volume/      LikeController BrowserController
                               StatePub     Equalizer
```

| Controller | File | Responsibility |
|---|---|---|
| `QueueController` | `queue_controller.dart` | Queue mutations (add/remove/move/clear/purge), section tagging (`user`/`upnext`), `queueId`, MediaItem↔`EngineMedia` conversion (incl. proxy URLs), `syncQueue` / `persistQueue`, `replaceAt` (`PlaybackEngine.replace`) / `runBatch` |
| `TrackUrlResolver` | `track_url_resolver.dart` | Lazy URL resolve for pending items; adaptive lookahead (`current`+`+1` immediate, `+2`/`+3` after 20s); disk pre-cache via `MediaCacheService` (audio-only) |
| `PlaylistOpenCoordinator` | `playlist_open_coordinator.dart` | The three wholesale playlist replacements — `setQueue` (stages paused), `playNow` (resolves the first URL, opens playing; `just_audio` activates the session) and `rebuildMedia` (re-derives `EngineMedia` after a quality change). All run under the queue's FIFO lock; `shouldAbort` is evaluated after any in-flight open so the most recent caller wins |
| `TrackTransitionCoordinator` | `track_transition_coordinator.dart` | Owns `PlaybackEngine` stream subscriptions (`setupListeners`) and the track-change cascade: queue pointer → media item → cast → resolve → queue sync → fade-in, plus duration stamping bound to playlist identity. `isResolvingItem` suppresses the pointer, media item, sync and fade but deliberately **not** the resolver. Order is locked by `test/track_transition_coordinator_test.dart` |
| `PlaybackIntentController` | `playback_intent_controller.dart` | Single source of truth for what the *user* wants playback to be doing (`userWantsPlaying`), as opposed to what the engine is doing. In-app and MediaSession share the same `play()` / `pause()` / `stop()` contract; PLAY is never rejected. Full truth table in the class doc; covered by `test/playback_intent_controller_test.dart` |
| `PlaybackRestoreController` | `playback_restore_controller.dart` | Cold-start restore from Drift + warm-resume stale-URL refresh; owns `RestoreStatus` / `savedPosition` / `awaitReady`. MediaSession / Android Auto `play()` calls `ensureReady()` (not only `awaitReady`) so a warm process refreshes a stale stream URL without opening the phone UI |
| `PlaybackRecoveryController` | `playback_recovery_controller.dart` | One-shot URL retry on player error; offline/cached fallback; auto-resume on connectivity restore; `onPlayError` stream |
| `PlaybackVolumeController` | `playback_volume_controller.dart` | Crossfade envelope, transition mute, cast-aware local volume |
| `PlaybackStatePublisher` | `playback_state_publisher.dart` | Projects `PlaybackEngine` state → `audio_service` `PlaybackState` with emit dedupe; `invalidate()` after batch resolves; never emits `idle` during restore/resolve (Android Auto MediaSession) |
| `SkipNavigator` | `skip_navigator.dart` | Next/previous index calculation, shuffle history, rapid-skip target index |
| `PlayerMediaControls` | `player_media_controls.dart` | Pure builder for notification / MPRIS custom actions (shuffle, repeat, like, start radio) |
| `LikeController` | `like_controller.dart` | Current-track liked flag + library toggle |
| `EqualizerController` | `equalizer_controller.dart` | Android: interpolates 5 Sonora bands (100/300/1k/3k/10k Hz) onto `AndroidEqualizer` device bands. Linux: no-op (system EQ) |
| `CastPlaybackController` | `cast_playback_controller.dart` | Cast connect lifecycle, `castSong` token cancellation, remote play/pause/seek sync. Also the documented audio-session exception: while Cast is connected the local engine is paused, so `setActive(true)` and phone-call pause/resume are forwarded to the remote session. `JustAudioPlaybackEngine.configureSession()` (`music()`) is the official local setup; interruptions, becoming-noisy and activation stay with `just_audio` |
| `AndroidAutoBrowserController` | `android_auto_browser_controller.dart` | AA browse tree, search, `playFromMediaId` / `playFromSearch` |

**What stays on the facade:** `_synchronizedOpen` (serializes `setQueue` / `playNow`), `_userWantsPlaying`, playlist listeners that orchestrate mediaItem emit → cast → resolve → sync → fade-in, and thin forwards (`updateCastState`, `setEqualizer`, AA overrides).

**Injected at construction (`main.dart`):**

- `MusicRepository`, `LibraryRepository`, `PlayVideoIdUseCase`, `SharedPreferences`, `QueueRepository`, optional `LocalAudioProxyServer`
- A single shared `Connectivity` instance is used across the player module (resolver / recovery / AA)

**Media Player & Local HTTP Proxy Architecture:**

Sonora uses `just_audio` as its core audio engine (ExoPlayer on Android, libmpv via `just_audio_media_kit` on Linux), decoupled from remote networks via a dedicated loopback HTTP Proxy Server (`LocalAudioProxyServer` built with `shelf`).

```
┌─────────────────┐       HTTP Loopback       ┌────────────────────────┐
│    just_audio   │ ────────────────────────> │ LocalAudioProxyServer  │
│ (ExoPlayer/mpv) │  http://127.0.0.1:PORT/   │     (Shelf / Dart)     │
└─────────────────┘                           └───────────┬────────────┘
                                                          │
                                     ┌────────────────────┴────────────────────┐
                                     ▼                                         ▼
                         ┌───────────────────────┐                 ┌───────────────────────┐
                         │   Local Disk Cache    │                 │    YouTube Music      │
                         │ (MediaCacheService)   │                 │ (StreamDatasource +   │
                         └───────────────────────┘                 │ RequestScheduler)     │
                                                                   └───────────────────────┘
```

- **`LocalAudioProxyServer` (`local_audio_proxy_server.dart`)**:
  - Runs locally on `127.0.0.1` using a dynamic ephemeral port assigned by the OS at startup.
  - Intercepts player requests for `http://127.0.0.1:<PORT>/stream?videoId=<videoId>&qa=<high|mid|low>` (legacy `q` still accepted as fallback for audio quality).
    - `qa` — streaming audio quality from `Settings.streamAudioQuality` (built by `QueueController.toMedia`).
    - Catalog music videos use the same audio-only proxy path.
  - **Fast Disk Cache Serving & Signed Proxy URLs**: `LocalAudioProxyServer` signs `/stream` URLs with a per-session HMAC-SHA256 key (`signStreamParams` + constant-time verification) so external processes cannot abuse the loopback/LAN proxy. It checks `MediaCacheService` first for every request (using async cache I/O and race-protected writes). If the track is cached on disk (`sonora_media_cache`), it serves byte chunks directly with full `Range: bytes=...` support (`206 Partial Content`) for instant seeking with zero network usage (audio webm/mp3). Muxed `{id}.mp4` and video-only `{id}.v.*` leftovers are ignored.
  - **Remote Proxying with Anti-429 Resilience**: If not cached, resolves the playback selection via `StreamDatasource.getStreamUrl(videoId, audioQuality:)` and `YoutubeRequestScheduler` (bounded concurrency, min spacing, post-429 cool-down).
  - **SABR/UMP Proxy Bridge (`SabrProxySession`)**: When `StreamDatasource.cachedSabrStream` returns a `SabrAudioStreamInfo`, `LocalAudioProxyServer._serveSabrStream` opens or reuses a `SabrProxySession` (up to 2 LRU sessions keyed by `videoId|qa` and checked on `tag` + `url`). `SabrProxySession` pumps `StreamDatasource.openSabrStream(...).chunks()` into a sparse temporary file and serves HTTP `200`/`206` byte-range responses (`Accept-Ranges: bytes`). Out-of-buffer seeks estimate the target timestamp from recorded segment timings or proportional offset and restart `SabrStream` at `initialPlayerTimeMs`. Completed full-file buffers are promoted into `MediaCacheService` (awaited by `dispose()` before temp cleanup). `StreamProtectionStatus = 3` / `403` invalidates the PO token session and active SABR sessions; `429` opens the shared rate-limit cool-down.
  - **Transparent Auto-Retry & URL Refresh**: On CDN `403` or `5xx`, the proxy invalidates the cached plan, resolves a fresh URL, and retries (up to 3) — seamlessly switching to `_serveSabrStream` if the refreshed manifest resolves to SABR. On CDN `429` it opens the shared cool-down and does **not** cascade into more Innertube manifest calls. Socket drops still refresh the URL when the cool-down is inactive.
  - **YTM session bridge & JS runner**: `StreamDatasource` builds `YoutubeExplode` with `YtmSessionHttpClient`, `YoutubeClientPolicy`, and a shared `BaseWebJsRunner` (`WebViewJsRunner` lazily created on Android/ATV; `ChromiumCdpJsRunner` on Linux, disposed on tray quit / restart) feeding both `BotGuardPoTokenProvider` and `RunnerEJSSolver`. Cookieless native clients (`VISIONOS`, `ANDROID_VR`, `IOS`, `ANDROID`, `ANDROID_MUSIC`) and anonymous `visitorData` bootstrap endpoints (`/youtubei/v1/visitor_id`, `/sw.js_data`) strip browser cookies, `Authorization`, and `Origin` while preserving caller-provided anonymous `X-Goog-Visitor-Id` and enforcing per-client `User-Agent` on `googlevideo.com`. Authenticated `youtube.com` / `music.youtube.com` calls (such as `WEB_REMIX` and `TVHTML5`) inject `.youtube.com` cookies (`SOCS=CAI`), `VISITOR_DATA`, `SAPISIDHASH`, `X-Goog-AuthUser`, `X-Goog-PageId`, and absorb `Set-Cookie` rotations and `LOGIN_INFO` revocations. `LocalAudioProxyServer` attaches `.youtube.com` cookies only when `YoutubeClientPolicy.shouldAttachCookiesForStreamUrl` is true.
  - **Manifest cascade**:
    - *Signed in + JS runner available*: `webRemix` (`requireWatchPage: false`, BotGuard PO token + EJS `n`/`sig`, falling back to SABR on 403 direct probe) → `visionosSabr` → `visionos` + `androidVr` → `tv` (`requireWatchPage: true`) → `androidMusic`.
    - *Signed out or no JS runner*: `visionosSabr` + `visionos` (cookieless, no BotGuard/WebView startup) → `androidVr` → (`webRemix` if runner exists) → `tv` → `androidMusic`.
    - HTTP 429 trips a ~15 min cool-down (`YoutubeRateLimitedException` fail-fast); look-ahead resolve and `cacheAudio` pause while cooling down.
  - **Background Cache Population**: As remote streams play, audio is saved asynchronously via `StreamDatasource.cacheAudio` → youtube_explode `StreamClient` (same authenticated downloader as library downloads; not a raw Dio GET). Lookahead prefetch (`TrackUrlResolver`) uses the same path and skips work during cool-down. Changing stream audio quality clears this cache.
  - After URL resolve / restore / retry, `QueueController.endResolving` fires `onResolvingIdle` (e.g. persist playback pointer). Pause/stop persist index + videoId + position together (`persistPlaybackPointer`).

- **Stream quality selection (`StreamQualitySelector` + `MediaQuality`)**:
  - Shared enum `MediaQuality { high, mid, low }` for streaming audio (`Settings.streamAudioQuality`) and downloads (`Settings.downloadQuality`).
  - Playback picks audio-only in order: `manifest.audioOnly` (direct) → `manifest.sabrAudio` (SABR), tiered via `sortByBitrate()` (high = first, mid = median, low = last), falling back to the best `manifest.muxed` stream if both are empty.
  - **Downloads**: always audio-only using `downloadQuality`, even when the catalog item `isVideo` (that flag is stored as metadata only). Cast routes through `LocalAudioProxyServer.getCastStreamUrlForVideo` (rejecting raw `?sabr` URLs) so SABR tracks stream via the phone's LAN proxy.
  - `StreamDatasource` maintains a bounded playback URL cache keyed by `videoId|audioQ` and exposes `clearUrlCache()` when stream audio quality changes. `LikeController` rolls back optimistic like state if a persistence or remote mutation fails.

- **Dual-Path Playback Architecture:**
  - **Explicit User Downloads** (`StartDownloadUseCase`): Triggered by user action. Selects an audio stream via `StreamQualitySelector` using `downloadQuality` (never muxed/video). Files are saved permanently to disk (`/Sonora/` or `/Sonora/<collection>/`) and recorded in SQLite (`DownloadsTable`, including catalog `isVideo` metadata and optional `collectionId` / `collectionType` / `collectionName` / `collectionIndex` from bulk `batchId` — `collectionIndex` is the 0-based position in the source album/playlist/podcast list so completed groups keep source order). Re-downloads write to a `.part` staging file; the previous completed file and SQLite row are replaced only after the new file is fully written (`DownloadReplacement`). A failed replacement restores the previous completed row. `PlayVideoIdUseCase.resolveUrl` is the **single playback URL entry point** for all play paths (album, playlist, podcast, smart mix, radio, favorites, local playlists, Android Auto downloads browse, Play All download groups, play-next / add-to-queue, CLI `play`, skip/restore/recovery): order is completed library download → audio-only media-cache hit → live stream. Cast, library download acquisition, and `LocalAudioProxyServer` still resolve YouTube streams separately via `resolveStreamUrl` / `getStreamUrl`. Completed downloads are grouped in the UI via `downloadGroupsProvider` (persisted collection → inferred folder → Singles); default track order within a collection group uses `collectionIndex` ascending (legacy rows without an index fall back to `downloadedAt` desc).
  - **Transparent Stream Cache** (`LocalAudioProxyServer` + `MediaCacheService`): Automatic background buffering during online playback (audio-only). Saved to temporary cache (`sonora_media_cache`) with a user-configurable LRU size cap. Routed via local proxy loopback URLs; `file://` audio-only cache hits also bypass the proxy in `QueueController.toMedia`.

**Lazy URL Resolution (Adaptive Lookahead)** — owned by `TrackUrlResolver`:
Related Items (up-next/auto-play) are added to the queue as **pending** (`extras['needsUrl'] = true`). When the playlist index changes, the resolver resolves the URL for the current item and the next item (`currentIndex + 1`) immediately to guarantee a seamless transition. If the current track plays stably for more than **20 seconds**, a background timer pre-resolves `currentIndex + 2` and `currentIndex + 3` (throttled with a 3-second delay). If the user skips, stops, or clears the queue, the pending timer is cancelled. While `StreamDatasource.isRateLimited` is true, look-ahead resolve and disk prefetch stop so cool-down is not extended.

`skipToQueueItem` jumps immediately when the engine URI is already playable (local proxy or `file://`), even if `needsUrl` is still true. YouTube resolve runs in the background after the jump. Shuffle skip targets a random index that lookahead did not prefetch; blocking on Innertube before the jump was a 1–2s stall. The dummy placeholder (`http://localhost/dummy_…`) is the only URI that still blocks skip. `QueueController.replaceAt` uses `PlaybackEngine.replace` (just_audio: remove + insert at index) rather than remove → add → move, which threw `IllegalArgumentException` in ExoPlayer on Android.

**Dart-Side Shuffle & Race Condition Protection:**

- **Custom Shuffle** (`SkipNavigator`): Engine-level shuffle is not used (`JustAudioPlaybackEngine.setShuffle` only notifies listeners; `just_audio_media_kit` ignores `shuffleOrder`). When shuffle is enabled (`AudioServiceShuffleMode.all`), `skipToNext()` selects a random index. Natural track end does not emit `completed` on a concatenating just_audio playlist (the engine auto-advances `+1`); `TrackTransitionCoordinator` intercepts that auto-advance and also calls `skipToNext` in the last ~450ms so shuffle applies without a sequential blip. A shuffled-history list tracks previously played indices so `skipToPrevious()` can step backward along the exact shuffled path.
- **Rapid Skip Protection** (`SkipNavigator`): During rapid manual skips, asynchronous playlist index updates lag behind taps. A synchronous target-skip index keeps each rapid tap resolving to the correct item.
- **Centralized Play Guarding**: Usecase execution for albums, playlists, smart mixes, and local custom playlists is centralized within `PlayerNotifier` (`playAlbum`, `playPlaylist`, `playSmartMix`, `playLocalPlaylist`). These methods pause playback, set `isSwitching: true`, and guard asynchronous network URL resolutions using a monotonic `_operationVersion` counter, discarding obsolete requests when the user taps multiple items in rapid succession.

**Auto-skip on error** — owned by `PlaybackRecoveryController`:
If the stream URL expires or fails after retries, recovery advances to an offline/cached track when possible, otherwise stops and notifies via `onPlayError` (forwarded by the facade).

**Crossfade** — owned by `PlaybackVolumeController`:
Volume fade-in/fade-out on the position stream. Duration configurable via `Settings.crossfadeSeconds` (pushed from `PlayerNotifier` via `setCrossfadeDuration`).

**Restore** — owned by `PlaybackRestoreController`:
`PlayerNotifier` observes `restoreStatusStream` / `savedPosition` to block controls and seed the seek bar during cold start and warm resume. Restore keeps local `file://` URLs only when they are downloads or **audio-only** media-cache files.

### 6.2 `PlayerNotifier` (player_provider.dart)

Riverpod Notifier with immutable `PlayerState`:

```dart
class PlayerState {
  final bool isPlaying, isLoading, isSwitching, isPaused, hasError;
  final String? errorMessage;
  final MediaItem? currentSong;
  final List<MediaItem> queue;
  final int currentIndex;
  final Duration position, duration;
  final AudioServiceShuffleMode shuffleMode;
  final AudioServiceRepeatMode repeatMode;
  final Duration? sleepTimerRemaining;
}
```

Also exposes `PlayerSubView` enum (`none` / `lyrics` / `queue` / `related` / `notes`) via `playerSubViewProvider`. The Related panel (`related_view.dart`) loads `MusicRepository`-backed related sections for songs; for episodes with a `podcastBrowseId` it lists more episodes from `podcastProvider`. Show notes (`PlayerSubView.notes`) load `EpisodeFull.description` via `episodeProvider`. Sleep timer supports minute countdowns and an end-of-track mode that pauses when the current item completes.

**Podcast playback:** `PlayerNotifier.playPodcast(...)` uses `PlayPodcastUseCase` to build a queue of episode `MediaItem`s with `extras['contentType'] = 'episode'` and `podcastBrowseId`. Like toggles on the full/mini player write to `liked_episodes` when `QueueTrack.isEpisode` is true; lyrics are hidden for episodes. History recording passes `contentType` / `podcastBrowseId` into `HistoryDao.recordPlay`.

**Auto-play "Up Next":** When `autoPlayUpNext` is active and the current song is about to end, `PlayerNotifier` prefetches related songs via `getUpNexts()` and adds them to the queue in the background.

### 6.3 MediaItem.extras — Convention

The `extras` field on `MediaItem` carries additional metadata:

| Key | Type | Source | Usage |
|---|---|---|---|
| `url` | String | StreamDatasource / local download | Media URL for the playback engine |
| `videoId` | String | Always present | Unique YT ID |
| `isVideo` | String ("true"/"false") | getVideo fallback | Toggles between Audio and Video player |
| `needsUrl` | String ("true") | Lazy resolution | Flag for deferred resolution |
| `viewCount` | String? | SongFull.viewCount (int→String) | FullPlayerContent stats |
| `publishDate` | String? | SongFull/VideoFull.publishDate | FullPlayerContent stats |
| `musicVideoType` | String? | SongFull/VideoFull.musicVideoType | MV badge |
| `artistId` | String? | Song resolution | Navigation to artist page |
| `albumId` | String? | Song resolution | Navigation to album page |
| `section` | String ("user" / "upnext") | `QueueController` / queue repository | Tag identifying which conceptual queue section the item belongs to (see §6.4) |
| `contentType` | String (`song` / `video` / `episode`) | `QueueTrack` / `PlayPodcastUseCase` | Distinguishes music vs podcast episodes for likes, history, and UI |
| `podcastBrowseId` | String? | Podcast / episode playback | Parent podcast browse id for navigation and history |

### 6.4 User Queue / Up Next Split (schemaVersion 18)

The playback queue is logically split into two **sections** that share the same underlying engine playlist but are presented as distinct zones in the UI (and on Android Auto). A single `MediaItem` belongs to exactly one section, encoded in `extras['section']` as `'user'` or `'upnext'`. Items written before this feature have no `section` key and are interpreted as `'user'`.

- **User Queue** (`section: 'user'`) — tracks the user explicitly added via "Play all", "Play next", "Add to queue", or any single-track tap. This is the only section the user can fully manage (reorder, remove, clear).
- **Up Next** (`section: 'upnext'`) — autoplay suggestions fetched by `StartRadioUseCase` (gated by `Settings.autoPlayUpNext`). Items are appended to the playlist with this tag and removed when the user disables autoplay.

**Data model:**

- `QueueSection` enum (`lib/domain/models/queue_section.dart`) with values `user` and `upnext`, plus a `tag`/`fromTag(String?)` helper that defaults to `user` for legacy values.
- The `queue_items` Drift table carries a `section` column (default `'user'`) added by migration 17 → 18.
- `QueueRepositoryImpl.persistQueue` writes each item's section; `restoreQueue` reads it back and exposes it via `extras['section']`.

**Lock model (`SonoraAudioHandler`):**

All playlist-rebuilding actions (`setQueue`, `playNow`) are serialized through a single `_synchronizedOpen` lock with an optional `shouldAbort` predicate. When provided, `shouldAbort` is evaluated right after any in-flight action completes; if it returns `true`, the queued action is skipped entirely, so the most recent caller always wins. The lock is reset to `null` only if no newer call replaced it (identity check: `identical(_playlistOpenLock, completer.future)`). `PlayerNotifier` passes `shouldAbort: () => _operationVersion != v` to all handler calls, ensuring that a newer user tap or autoplay trigger discards the stale in-flight action.

**Player / queue side (`QueueController` + facade):**

- `QueueController.toMedia` defaults every untagged item to the user section as a safety net for legacy call-sites.
- `setQueue` and `playNow` on the facade accept `shouldAbort` and forward it to `_synchronizedOpen`; playlist preparation uses `QueueController.preparePlaylist`.
- `appendUpNext(List<MediaItem>)` tags each item as upnext and adds via `QueueController` under a resolving guard (so playlist listeners don't emit intermediate queue syncs).
- `setAutoplayEnabled(bool)` purges the upnext section in-place when the user toggles autoplay off. The current track is preserved if it itself is upnext.
- `purgeUserQueue()` removes every user-queue item, preserving the upnext section (and the currently playing item).
- `moveQueueItem(int oldIndex, int newIndex)` delegates to `QueueController.move`, which re-tags via the up-next boundary captured **before** the move (upnext item dragged above boundary → promoted to user; user item dragged below → demoted to upnext). The currently playing item is never re-tagged. `PlayerNotifier` does not perform any re-tagging.
- `MediaItem.extras['section']` is the only authoritative source of truth — there is no second playlist.

**PlayerNotifier side:**

- `PlayerState` exposes three derived fields recomputed whenever the queue changes: `userQueue` (user items), `upNextQueue` (upnext items), `upNextStartIndex` (the global index of the first upnext item, or `null` if empty). A `userQueueExhausted` getter is also provided.
- `_prefetchAutoPlayUpNext` and `_fetchAutoPlayUpNext` use `appendUpNext` instead of `addToQueue`/`addAllToQueue`. The trigger logic is unchanged: still guarded by `Settings.autoPlayUpNext`, `_isFetchingUpNext`, and `_operationVersion`.
- A listener on `settingsProvider` calls `_handler.setAutoplayEnabled(false)` the moment the user toggles autoplay off, so the upnext section disappears immediately.
- `playVideoId` uses a **250ms debounce timer** (fire-and-forget, no Completer). Last tap wins via `_operationVersion`. `state.isSwitching` drives the UI loading indicator.
- `playNow`, `playAlbum`, `playPlaylist`, `playSmartMix`, `playLocalPlaylist` all pass `shouldAbort: () => _operationVersion != v` to the handler so that a newer user action skips the in-flight operation.
- `clearQueue({bool includeUpNext = false})` defaults to clearing only the user queue (`purgeUserQueue` on the handler + `clearUserQueue` on the DB). Pass `includeUpNext: true` to wipe everything (`clearQueue` on both).

**Persistence & restore:**

- On the first startup after the upgrade, the persisted queue is cleared (`kPostQueueSplitDoneKey` flag in SharedPreferences) and playback meta is reset, so playback starts from a clean state (handled in `PlaybackRestoreController`).
- If `autoPlayUpNext` is off at restore time, any upnext items still in the persisted queue are filtered out (also in `PlaybackRestoreController`).
- Pause/stop write index + `videoId` + position atomically via `persistPlaybackPointer`, so a track change that happened while URL resolve had `isResolvingItem` set still lands on disk. `onResolvingIdle` also flushes the pointer.
- Media-cache `file://` URLs are not persisted for `isVideo` tracks (audio-only files must not restore as the video source).

**UI:**

- `QueueSheet` renders two stacked sections with a header for each: "Playing Next" (user) with a `SliverReorderableList`, and "Up Next" with a non-reorderable `SliverList`. Drag reorder uses `ReorderableDelayedDragStartListener` (long-press to initiate). Shows `ShimmerVariant.queue` skeleton while `isQueueSynced` is false.
- `UpNextCompanion` lists the tracks after the current one (user queue, then the radio section). The first row calls `skipToNext`. Later rows call `skipToIndex`. An empty list shows the autoplay state, with Enable disabled while offline. On mobile the disc and that card share the center slot; lyrics, queue, related, notes, and insights replace the whole slot, and the transport stays below it. Tablet (`tabletPlayerFrame`, `WidePlayerLayout.tablet`) uses that same page, including the previous and next covers (each carrying the title, artist, and explicit mark on a photo scrim), and `WideContextPanels(stacked: true)`. The tablet shelf shows the expand control (`openPlayer`). Lyrics and notes replace the scroll. The queue panel is 300. Curiosities take half the window, clamped to 320–420. Both are a `PlayerSurfaceCard` that slides in from the right. Wide (`widePlayerFrame`) scrolls a now-playing page as a pinned sliver: the current disc fills the first screen and collapses into a glass bar with the track title. The previous and next covers sit apart on either side, each carrying the title, artist, and explicit mark on a photo scrim. Below that, `WideContextPanels` gives artist and album the left column and `RelatedView(embedded: true)` the right. Both columns are `wideContextColumnHeight` (the viewport under the pinned bar) and the longer one scrolls inside itself. A drag past a column edge moves the page scroll. The wide action row hides the related toggle. Lyrics and notes replace that scroll. Curiosities open in the same right-hand card (`widePlayerFrame.insights`, 480 below `kWideContentBreakpoint` and 560 from that split) and close the queue panel while they are open. The card slides in from the right. `wideCanvasView` maps a related subview back to the scroll. The bottom bar is three equal zones: track info, then seek and transport, then the actions. `playerQueueDrawerProvider` opens the queue as a right drawer that can stay beside them (`wideQueueOpen`, `wideCanvasView`). Title, seek, and transport sit in the bottom bar. The drawer is 320 below `kWideContentBreakpoint` and 380 from that split.
- Android Auto uses the native `MediaSession.queue` (synced by `QueueController` through `SonoraAudioHandler.queue`) and `skipToQueueItem` from Android Auto's built-in Now Playing queue button rather than exposing redundant browse tabs for live queue sections. Under-the-hood `userQueue`/`upNextQueue` getters still support `AndroidAutoBrowserController.resumptionChildrenFor` during MediaBrowser resumption queries.

### 6.5 Casting & Session Synchronization (`cast_playback_controller.dart`)

Sonora supports casting to **Chromecast** and **DLNA** devices (WiFi speakers, Smart TVs) using `dart_cast`. The casting engine is managed by `CastPlaybackController`, which bridges the facade with the remote casting session via narrow callbacks (`requestPlay`, volume controller, current media item).

**Discovery:**
`CastNotifier` manages the discovery lifecycle. When `startDiscovery()` is called (typically when opening the `CastDialog`), `SonoraCastService` starts scanning via mDNS (Chromecast) and SSDP (DLNA). `main.dart` listens to `castStateProvider` and calls `SonoraAudioHandler.updateCastState`, which forwards to the controller.

**Session Redirection & Dual-Player State Sync:**
When a device is connected:

1. Local playback is paused; local volume is muted via `PlaybackVolumeController`. `just_audio` does not deactivate the audio session on pause, so the notification, Android Auto, and headset keep controlling the Cast session.
2. Playback commands (`play`, `pause`, `skip`, `seek`) on `SonoraAudioHandler` forward to `SonoraCastService` when connected. Because the local engine is paused, `play()` calls `CastPlaybackController.activateAudioSession()` (`AudioSession.setActive(true)` — the documented exception when the audio plugin is not playing) then `castService.play()`.
3. Phone-call interruptions while Cast is connected are forwarded to the remote session; local interruptions stay with `just_audio`. Unplugging headphones is a no-op on Cast (`just_audio` would only pause the already-paused local engine).
4. The queue state is synchronized in two ways:
   - **Cast Media Resolution**: The current media URL is resolved on demand and sent to the remote device via `castMedia`.
   - **Queue Synchronization**: Whenever an item is resolved or changed while casting, the local playlist is updated to match. On cast disconnection, local volume is restored and playback can resume seamlessly.

**Concurrency & Race Mitigation:**

- **Cast Song Token**: Rapid skip/play actions can fire multiple overlapping `castMedia` requests. A token-based cancellation strategy (`_castSongToken`) cancels obsolete cast media loads in-flight.
- **Error Fallback**: If a URL expires or fails while casting, `PlaybackRecoveryController` refreshes the stream URL and pushes the update to the active cast session (via injected cast callbacks) instead of only restarting local playback.
- **`requestPlay`**: After a successful cast load, the controller must call the facade's `play()` (not `player.play()`) so `castService.play()` stays in sync — same pattern used by `TrackUrlResolver`.

**Alexa Support:**
Since Echo devices often don't support open casting protocols reliably, Sonora provides a shortcut to **Bluetooth Settings** within the Cast Dialog to facilitate manual pairing for Alexa speakers.

### 6.6 Android Auto Browse Engine & Modular Builders (`android_auto_browser_controller.dart`, `android_auto/`)

`AndroidAutoBrowserController` is a thin facade delegating to modular builders and controllers under `lib/presentation/features/player/android_auto/` (`AaMediaId`, `AaContentStyles`, `AaL10n`, `AaBrowseCache`, `AaContentMapper`, `AaHomeBuilder`, `AaLibraryBuilder`, `AaYtmLibraryBuilder`, `AaExploreBuilder`, `AaDownloadsBuilder`, `AaSearchController`, `AaPlaybackDispatcher`). It does not depend on `SonoraAudioHandler`; the facade injects queue/item/playback/YTM-session callbacks and exposes `getChildren`, `getItem`, `playFromMediaId`, `search`, `playFromSearch`, `invalidateCache`, `invalidateYtmLibrary`, and `resumptionChildrenFor`.

**Root & Browse Architecture:**
Four fixed root tabs with vector icons (`ic_aa_home`, `ic_aa_library`, `ic_aa_explore`, `ic_aa_downloads`), grouped `Home` subsections via `EXTRA_CONTENT_STYLE_GROUP_TITLE_HINT`, `EXTRA_SUGGESTED` support, and TTL + `SharedPreferences`-backed cold-cache persistence (`AaBrowseCache`):

- **Home (`__home__`)**: Adapts cleanly to online vs offline. Online: in-progress podcasts, listening history, persisted Sonora Pulse Drops & Ask Mixes (`__drops__`), quick driving moods (`__drive_moods__`), personalized / YTMusic home shelves. Offline: downloads summary, local playlists, followed artists, and history.
- **Library (`__library__`)**: When signed in to YouTube Music and online, **YT Music (`__ytm_library__`)** appears at the top with 5 driving-safe sub-sections (Liked Songs `LM`, Playlists, Albums, Artists, Podcasts); followed by local Favorites, playlists (local + liked), followed artists (Top songs, Albums, Singles, Artist Radio, Follow), liked albums, Podcasts (`__podcasts__`) + Saved Episodes (`__saved_episodes__`), History, and Smart Mixes + Ask/Pulse Drops (`__mixes__`).
- **Explore (`__explore__`)**: Charts (`__charts__` → Videos, Daily, Weekly, Genres, Languages, Top Artists), Moods & Genres (`__moods__`), and explicit offline state card when offline.
- **Downloads (`__downloads__`)**: Grouped using shared `buildDownloadGroups` logic (Downloaded Albums, Playlists, Podcasts, Singles, plus All Downloads).

**Voice Search & Hybrid Sonora Ask (`AaSearchController`):**
Supports keyboard search and Google Assistant voice commands (`playFromSearch`):

- Structured voice focus extras (`EXTRA_MEDIA_FOCUS`) and short queries run parallel YTMusic + local download/library queries (including podcasts).
- Descriptive natural-language queries (≥ 4 words, no structured `EXTRA_MEDIA_FOCUS`, online & Ask configured) invoke `AskActionKind.mixIntent` via `LlmCompletionRepository` to translate the request into catalog search terms + seed artists and play a cohesive mix immediately, falling back cleanly to normal search if anything fails.
- Standard `playFromSearch` eagerly resolves and starts playing the first matching track to minimize startup latency while populating the rest of the queue behind it.

**Headless Coordination (`HeadlessSessionCoordinator`):**
Because Android Auto runs even when the Flutter UI (`PlayerNotifier`) is unmounted, `SonoraAudioHandler` delegates listening history recording (`recordPlay`) and Up Next autoplay radio prefetch/advance directly to `HeadlessSessionCoordinator`.

### 6.7 Internet Connectivity & Offline Playback

Sonora monitors network state globally using `connectivity_plus` and Settings `offlineMode` to handle offline scenarios gracefully. There are **two distinct modes**:

| Mode | Trigger | Playback | UI |
|---|---|---|---|
| **Offline mode** (Settings) | `offlineMode == true` | **Completed library downloads only** (no transparent media-cache, no streaming) | Network CTAs disabled; Home shows local sections + offline-mode copy |
| **Physical disconnect** | No network interface | Downloads OK; media-cache OK if queue already has metadata | Banner warning; Home uses no-connection copy; same CTA disable via `isOfflineProvider` |

- **Shared connectivity** (`ConnectivityUtils.connectivity`): one `Connectivity` instance for UI (`connectivity_provider`), player recovery, and DNS probes. Avoids duplicate platform-channel subscriptions.
  - **UI offline** (`isOfflineProvider`): Settings offline **or** interface-only disconnect (`ConnectivityResult.none`). Does **not** DNS-probe.
  - **Playback fail-fast** (`ConnectivityUtils.isOffline` / `isOnline`): interface check + DNS lookup to `google.com` (1.5s) so captive portals fail streaming early.
- **Offline Playback Guard in `PlayVideoIdUseCase`**:
  - **Single play URL path**: all playback goes through `resolveUrl` (download → audio media-cache → stream). Exceptions: cast, download acquisition, and the local audio proxy (they call `resolveStreamUrl` / `getStreamUrl`).
  - Local-first: completed download → `file://` with DB metadata when available.
  - Settings `offlineMode`: `resolveUrl` skips transparent media-cache and throws if not a download.
  - Physical offline: `resolveUrl` may still return a media-cache hit; `execute()` without a download/cache still fails.
  - `QueueController.toMedia`: in forced offline, only non-cache `file://` (library downloads) play; media-cache and remotes become the silent placeholder. Proxy is never used.
  - `LocalAudioProxyServer`: returns 503 while forced offline (before serving disk cache).
  - `PlaybackRecoveryController.advancePastUnplayable`: in forced offline, advances only to library downloads (not cache, not already-resolved remote URLs).
  - Mid-session toggle ON: keeps the **current** track playing (even if streaming); cancels in-flight media-cache prefetch for other slots. On skip / engine auto-advance, `_enforceForcedOfflineAt` / `skipToQueueItem` always re-resolve via `resolveUrl` — only a library download may continue; otherwise playback **stops** (no hunting for a later download). Toggle OFF: resolve/proxy resume normally from the current queue position; no forced rebuild.
  - Android Auto `_isOffline()` ORs Settings `offlineMode` with physical disconnect.
  - `PlaylistOpenCoordinator.playNow` refuses to start if the initial engine URI is still a placeholder after resolve.
- **Network CTA gating**: when `isOfflineProvider` is true, UI disables radio/download/cast/catalog search/autoplay/related/sync entry points (context menus, CastButton, queue autoplay, settings local-sync open, etc.). The Search field stays editable and still matches the local library. Like, follow, subscribe, and local playlists stay enabled.
- **Status chips** (same surface language as `FeedbackToast`: `surfaceContainerHigh`, radius 20, role mark):
  - `OfflineBanner` in `AppShell`: top-right on all layouts (not in the wide sidebar). Manual offline → tap calls `setOfflineMode(false)`; physical offline is informational; connection restored auto-dismisses after 2 s.
  - Home offline card: role mark + `offlineModeActiveMessage` / `noConnectionActiveMessage`; when manual offline, also `disableOfflineMode`; always offers `goToDownloads`.
  - `DownloadProgressBanner`: floating progress chip above the dock (hidden on `/downloads`); batch downloads expose aggregate `progress` so the bar keeps moving.
- **Error Interception**:
  - `PlayerErrorListener` and `ErrorRetryWidget` map socket/timeout errors to `weakConnectionError`.

### 6.8 5-Band Equalizer

Sonora features a software-based **5-Band Equalizer** (`EqualizerController`) with centers at 100 / 300 / 1000 / 3000 / 10000 Hz.

- **Android**: Gains are interpolated (log-frequency) onto the device `AndroidEqualizer` bands in the `just_audio` `AudioPipeline`. Band values are clamped to the platform min/max dB.
- **Linux**: In-app EQ is disabled. The settings tile and equalizer panel explain that users should apply EasyEffects or the PipeWire / PulseAudio system equalizer.
- **Equalizer State**: Managed via `EqualizerNotifier` and persisted in SharedPreferences; `EqualizerNotifier` calls `SonoraAudioHandler.setEqualizer`, which forwards to `EqualizerController`. The facade also bootstraps EQ from prefs at construction.
- **Presets**: Offers predefined gain tables for common genres (e.g., Rock, Pop, Classical, Bass Boost, Vocals).

---

## 7. Adaptive UI

### 7.1 Breakpoints

```dart
const double kCompactBreakpoint    = 600.0;  // → MobileShell when shortestSide < 600
const double kMediumBreakpoint     = 840.0;  // Internal layout (not shell)
const double kExpandedBreakpoint   = 1200.0; // → WideShell (NavigationDrawer)
const double kWideContentBreakpoint = 1600.0; // Internal content split (not a shell)
const double kCompactContentPadding = 16.0;  // Mobile family horizontal pad
```

Helpers in [`layout_breakpoints.dart`](../lib/core/utils/layout_breakpoints.dart): `isCompactShell` / `isTabletShell` / `isWideShell`. `AppShell` and feature family layouts use these — compact is **`shortestSide < 600`**, not content `maxWidth < 600`, so landscape phones keep mobile layouts.

- not compact and width 600–1200 → `TabletShell` (NavigationRail collapsed)
- Every complex feature screen has separate layouts: `*_mobile_layout.dart`, `*_tablet_layout.dart`, `*_wide_layout.dart`
- Wide content inside `WideShell` follows one of four families (feed, facet, entity, document). Tokens and the screen map are in `docs/DESIGN.md`. `kWideContentBreakpoint` (1600) reveals the Search and Downloads utility rail. Library stays two columns. Feed and facet stay edge-to-edge: do not wrap them in `Center` plus a `maxWidth`.

Family tokens in `lib/core/constants/app_constants.dart`: facet rails `kFacetFilterRailWidth` (200) and `kFacetUtilityRailWidth` (280), document soft max `kDocumentContentMaxWidth` (1320), wide pad `kWideContentPadding` (32), tablet pad `kTabletContentPadding` (24), compact pad `kCompactContentPadding` (16). Entity pages keep one full-width column. `kFeedFourColumnContentWidth` (800) is a content-box threshold, not a shell: feed grids use 3 columns below it (unless the shell is compact → always 2).

Mobile (`shortestSide` &lt; 600) uses the same four families without rails: pad 16, max 2 feed columns, facet chips, stacked entity + icon `DetailActionsBar`, Settings list→push. Tablet (not compact, width 600–1199): master rail 200, Search on chips, entity content stacked, document clamp wide-only. No utility rail under 1200.

### 7.1.1 Detail header actions

Album, YouTube playlist, artist, podcast, and local playlist detail screens share [`DetailActionsBar`](../lib/presentation/shared/widgets/detail_actions_bar.dart).

Chrome is **fixed on all breakpoints** (no per-width secondary budget). Compact follows `isCompactShell` (shortestSide), not window width:

| Layout | Chrome |
|---|---|
| Compact (`shortestSide` &lt; 600) | Queue + Save icons + Shuffle + ⋮ + circular Play |
| Tablet / wide | Play + Shuffle + Queue + Save (labeled) + ⋮ |

Primary slots (play-centric + affinity):

| Entity | In bar | In More (⋮ → `ContextMenuSheet`) |
|---|---|---|
| Album / YT playlist | Play, Shuffle, Queue, Like | Download, Share, Go to artist (album) |
| Artist | Play, Shuffle, Queue, Follow | Radio, Share |
| Podcast | Play, Shuffle, Queue, Subscribe | Download, Share |
| Local playlist | Play, Shuffle, Queue, Download | Rename, Sync, Unlink, Delete |

Header `onOverflow` passes `omitActionIds` for the four bar actions so More does not duplicate them. Long-press / list context menus keep the full sheet (empty omit set). Self-navigation tiles still use `hideGoTo*` when already on that entity page.

Affinity controls (shared [`DetailAffinityButton`](../lib/presentation/shared/widgets/detail_affinity_button.dart)): compact is an `IconButton`; tablet and wide are `FilledButton.tonalIcon` whose fill stays `secondaryContainer`. Active state swaps the icon and tints the glyph and label. Idle glyphs use `onSurfaceVariant`. Context menus and the player share the same pairs and tints.

| Action | Idle → Active | Active color | Surfaces |
|---|---|---|---|
| Like (album, YT playlist, song) | Material `favorite_border` → `favorite` | `colorScheme.primary` | Detail bar, context sheet, player |
| Follow (artist) | Lucide `userPlus` → `userCheck` | `colorScheme.primary` | Detail bar, context sheet |
| Subscribe (podcast) / save episode | Lucide `bookmark` → `bookmarkCheck` | `colorScheme.primary` | Detail bar, context sheet, player (episodes) |

Local playlist download in-bar uses [`DetailDownloadButton`](../lib/presentation/shared/widgets/detail_download_button.dart) (loader / check / count + primary tint when in progress or partial). When signed in to YouTube Music, `DetailActionsBar` also accepts an optional `ytmControl` slot ([`YtmDetailActionButton`](../lib/presentation/shared/widgets/ytm_detail_action_button.dart)) for one-tap remote subscribe/save/playlist actions, while the player surfaces [`YtmPlayerLikeButton`](../lib/presentation/shared/widgets/ytm_detail_action_button.dart) (initialized from `SongFull.likeStatus` and supporting right-click/long-press playlist picking) and [`YtmPlayerPlaylistButton`](../lib/presentation/shared/widgets/ytm_detail_action_button.dart).

### 7.2 Navigation

Router: `go_router` with `StatefulShellRoute.indexedStack` in `AppShell` and destination descriptors in [`shell_destinations.dart`](../lib/presentation/shared/layouts/shell_destinations.dart).

| Branch | Path | Screen | Sub-routes / Notes |
|---|---|---|---|
| 0 | `/` | HomeScreen | `artist/:artistId` (+ `albums` / `singles` / `videos`), `album/:albumId`, `playlist/:playlistId`, `browse-section/:browseId`, `charts`, `moods` (+ `moods/playlists`), `new-releases`, `podcast/:browseId`, `episode/:videoId`, `user/:channelId` (+ `videos` / `playlists`), smart-mix detail |
| 1 | `/search` | SearchScreen | `podcast/:browseId`, `episode/:videoId`, `user/:channelId` (+ nested videos/playlists), plus shared artist/album/playlist routes as needed (includes `SearchOpenAskButton` handoff to `/ask?prompt=...` and full-history `LibraryMatchSection` with direct history removal) |
| 2 | `/library` | LibraryScreen | Unified Library hub across mobile, tablet, wide, and Android TV (`LibrarySource`: `local`, `ytMusic`, `downloads` + lazy `IndexedStack`, with `?source=` query handoff cleared via `replace('/library')`). Non-TV uses `LibrarySourceBar` and displays all 7 local tabs (`favorites`, `artists`, `playlists`, `albums`, `podcasts`, `history`, `mixes`) on one flat level without a "More" overflow menu; `WideShell` exposes indented quick-source sub-items under Library. Android TV renders `TvLibraryScreen` with its D-pad source switcher (`_TvLibrarySourceBar`) hosting local TV sections, `TvYtmLibraryScreen(embedded: true)`, and `TvDownloadsScreen(embedded: true)`. |
| 3 | `/downloads` | DownloadsScreen | Redirects to `/library?source=downloads` on all platforms (including Android TV) |
| 4 | `/ask` | AskScreen | `initialPrompt`, `initialDropId`; top-level tab in `primaryShellDestinations` on mobile, tablet, and wide (`NavigationBar` stays visible on mobile; no floating Ask FAB; hidden on Android TV) |
| 5 | `/ytmusic` | YtmLibraryScreen | Redirects to `/library?source=ytmusic` on all platforms (including Android TV; `TvShell` uses `tvDestinations`: branches `0, 1, 2`, keeping `/ask` and `/stats` hidden) |
| 6 | `/settings` | SettingsScreen | `?section=` category slug; opened via the unified Profile & Settings Hub across all platforms (`YoutubeAccountSheet` on mobile/tablet/wide, `TvYoutubeAccountDialog` on Android TV). Mobile Back returns to `mobileLastPrimaryBranchProvider` |
| 7 | `/stats` | StatsScreen | Top-level adaptive listening statistics screen (compact column, tablet 2-column grid, wide Bento layout) with unseen Wrapped badge (`statsWrappedBadgeProvider`) |

Shared cards (`ScaleButton`) and entity list tiles (`SongTile`, `AlbumTile`, `PlaylistTile`, `ArtistTile`, `PodcastTile`, `EpisodeTile`, plus custom playlist rows) trigger `onSecondaryTap` context menus on Linux desktop, and [`presentContextMenu`](../lib/presentation/shared/widgets/context_menu/context_menu_presenter.dart) resets `ListTileTheme` to `Theme.of(context).listTileTheme` so page-local `ListTileTheme.merge` overrides (such as `SearchWideLayout` zero padding) do not alter menu rows.

Artist album and single “show all” routes use `MusicRepository.getArtistAlbums` / `getArtistSingles`. Those `dart_ytmusic_api` methods follow discography browse continuations (up to 10 pages) so the full catalog is returned when YouTube Music paginates the grid. When that call is empty or fails, the screen still lists the releases already shown on the artist page.

Mobile, tablet, and wide share the same 5 primary destinations via `primaryShellDestinations` (`Home`, `Search`, `Library`, `Stats`, `Ask`) with unified badge resolution (`ShellDestination.hasBadge`). On mobile, `MobileSharedTopBar` exposes **strictly 1 right-hand action** (the profile Avatar button `YoutubeAccountIconButton`), which opens the unified Profile & Settings Hub (`YoutubeAccountSheet`) for both signed-in and guest users; when `/settings` is active, the bottom `NavigationBar` clears its highlight and the Avatar highlights instead. `TabletShell`, `WideShell`, and `TvShell` likewise consolidate Account and Settings into a single Profile & Settings footer entry (`YoutubeAccountSheet` on tablet/wide, `TvYoutubeAccountDialog` on TV).

Home mood chips are [`HomeChipsBar`](../lib/presentation/features/home/widgets/home_section_renderer.dart) in `HomeFeedLayout`'s `AppBar.bottom` (`homeSelectedChipParamsProvider`). `homeBaseResultProvider` is the unfiltered feed: the discover hero is `sections.first`, plus the chip list and ambient art. `homeEditorialSectionsProvider` is `sections.sublist(1)` when no chip is selected, and `getHome(params:)` when one is. A selected chip replaces the scroll body and jumps it to the top. All keeps resume, Explore, your music, discover, and those default shelves. Offline hides the chip row. The shelf shimmer replaces the previous mood while a chip feed loads.

The player overlay sits **above** the shell and is not a route. Mobile floats a 60px mini-player card above the NavigationBar (inset 16, 8 gap). Tablet and wide dock an 80px mini shelf across the full scaffold, under the rail or sidebar and the content. Artwork and catalog metadata (artist, album, or podcast) live on the left of that shelf. Opening the full player is a slide-up push of `FullPlayerContent`. Tapping artist, album, or podcast metadata navigates to that screen. Visual tokens are Sonora Pulse (`docs/DESIGN.md`): Plus Jakarta Sans, fixed light/dark/AMOLED schemes, no Monet.

### 7.3 Adaptive Overlays (Modal BottomSheets & Dialogs)

To offer a premium, native-feeling user experience on both mobile and wide screens, panels that present temporary secondary configurations are adaptive:

- **Adaptive Breakpoint**: Evaluated dynamically using the screen width against `kExpandedBreakpoint` (1200.0 dp).
- **Mobile / Tablet (<1200dp)**: Rendered as a modal bottom sheet (`showModalBottomSheet`) that slides up from the bottom.
- **Desktop / Wide (>=1200dp)**: Rendered as a centered modal dialog (`showDialog`) with a fixed maximum width, visual dark backdrop overlay, and a prominent exit button (`X`).
- **Affected Overlays**:
- **Equalizer** (`EqualizerPanel`)
- **Local Synchronization** (`LocalSyncPanel`)
- **Device Casting** (`CastDialog`)
- **Sleep Timer** (`showPlayerTimerDialog` inside `PlayerSharedWidgets`)
- **Playlist import** (`ImportPlaylistDialog`): short form, so compact (<600dp) is a full-width modal bottom sheet; tablet (600–1199dp) is a centered dialog locked at 480dp; wide (≥1200dp) is locked at 560dp. The card width is fixed up front so pasting a long YouTube/Spotify URL cannot grow the overlay.
- **Profile & Settings Hub** (`YoutubeAccountSheet` opens for both signed-in and guest users on phone, tablet, and desktop: bottom sheet below 1200dp, centered dialog at ≥1200dp; exposes Settings, signed-in account details / QR link / sign out, or guest sign-in via `startYoutubeSignInWithContainer` so sign-in after sheet dismissal never reads a disposed `WidgetRef`. Android TV uses `TvYoutubeAccountDialog` when signed in or `DeviceLinkQrPanel` when signed out; Linux sign-in chooses between `YoutubeLoginLinuxDialog` and `DeviceLinkQrPanel` via `YoutubeSignInMethodSheet`).

---

## 8. Distribution & CI/CD

### 8.1 Release Workflow (`.github/workflows/release.yml`)

**Trigger**: push on `main` + PR targeting `main`

| Step | Detail |
|---|---|
| Validate | Installs host native-asset packages (`pkg-config`, `clang`, `libgtk-3-dev`, `libx11-dev`, `libxi-dev`) because `window_manager` builds `cnativeapi` during `dart run` / `flutter test` → `flutter pub get` → `build_runner` → `flutter analyze` → `flutter test --exclude-tags integration` |
| Prepare | Extracts version from `pubspec.yaml`, skips if tag `v{version}` (or legacy `v{version}+{build}`) already exists, writes `release-notes.md` via `scripts/generate_release_notes.py` |
| Android build | Builds a universal `app-release.apk` plus `--split-per-abi` (`arm64-v8a`, `armeabi-v7a`); signing from `key.properties` (keystore from GitHub secret `KEYSTORE_BASE64`); the x86_64 split is deleted before upload (emulator-only) |
| Linux build | Installs deps before `build_runner` (`clang`, `cmake`, `ninja`, `pkg-config`, `libgtk-3-dev`, `libx11-dev`, `libxi-dev`, `liblzma-dev`, `libstdc++-12-dev`, `libayatana-appindicator3-dev`, `libmpv-dev`, `libwebkit2gtk-4.1-dev`, `libsoup-3.0-dev`) → `flutter build linux --release` |
| Linux packaging | Installs `ruby`, `ruby-dev`, `build-essential`, `rpm` and `fpm`; builds DEB (Debian/Ubuntu) + RPM (Fedora/RHEL) via `packaging/linux/build-packages.sh`, bundling `/opt/sonora/sonora-updater` and Polkit policy `com.gmstyle.sonora.policy` with `root:root` ownership |
| GitHub Release | Tag `v{version}`, body from `release-notes.md`, three APKs (`app-release.apk` first, then arm64 / armeabi splits) + tarball + DEB + RPM + `SHA256SUMS` attached |
| CHANGELOG.md | After the GitHub Release, `scripts/insert_changelog_entry.py` prepends `## [{version}+{build}]` and pushes with `[skip ci]` |

**Flutter version**: 3.50.3 (cached via `subosito/flutter-action`).

**APK size**: ABI-aware clients download a per-ABI split (~43.6 MB arm64) instead of the
125.7 MB universal APK. The universal build stays in the release only as a bridge for older
in-app updaters. R8 and resource shrinking are already enabled by the Flutter Gradle plugin for
release builds, which also picks up `android/app/proguard-rules.pro` automatically. See
[apk-size-baseline.md](apk-size-baseline.md).

**In-app updater**: `selectApkAsset` in `lib/domain/usecases/update/apk_asset_selection.dart`
picks the APK matching `Build.SUPPORTED_ABIS`. The universal `app-release.apk` is uploaded first
so pre-ABI-aware clients (which take the first `.apk`) still update on every device; once those
clients are on a build with ABI selection, later updates prefer the matching split and fall back
to the universal APK when no ABI matches.

**Obtainium**: releases use the plain `v{version}` tag (no build-number suffix) so Obtainium detects
new versions. Because the tag omits the build number, a build-number-only bump (e.g. `2.1.7+93`
when `v2.1.7` already exists) is skipped by `prepare`; every release must bump the semver version.
The README `Download` section documents the Obtainium badge (regex `app-(arm64-v8a|armeabi-v7a)-release\.apk` + `autoApkFilterByArch`) and manual filter regexes.

**Release notes**: generated from [Conventional Commits](https://www.conventionalcommits.org/) since the previous tag (`feat` / `fix` / `perf` only). Preview locally with `python3 scripts/generate_release_notes.py`. Housekeeping (`chore`, `docs`, `ci`, `test`, `refactor`, `chore(release)`, …) is omitted so the in-app dialog stays user-facing. The seed file is `CHANGELOG.md`.

### 8.2 Local Workflow Testing

The release workflow can be simulated locally with [`act`](https://github.com/nektos/act) before pushing to `main`.

**Prerequisites:**

- `podman` (v5+), with socket enabled: `systemctl --user enable --now podman.socket`
- `act` v0.2+ installed from [GitHub releases](https://github.com/nektos/act/releases)

**Usage:**

```bash
# Export the podman socket for act
export DOCKER_HOST=unix:///run/user/1000/podman/podman.sock

# Run the validate job (flutter pub get → analyze → test, no secrets needed)
act -j validate

# Dry-run a later job to verify step sequencing (no secrets, no real build)
act -j prepare --dryrun
```

The `validate` job runs Flutter analysis + tests inside a container mimicking the GitHub runner. `build-android` requires the `production` environment and GitHub secrets (`KEYSTORE_BASE64`, etc.), so it cannot run end-to-end locally — use `--dryrun` on `prepare` / `build-linux` / `create-release` to verify sequencing.

**Packaging test (no container):**

```bash
flutter build linux --release
bash packaging/linux/build-packages.sh --format all --skip-build
```

### 8.3 In-App Update

`UpdateNotifier` + `CheckForUpdatesUseCase` check the GitHub Releases API (`/releases/latest`). The release `body` is sanitized (`sanitizeReleaseNotes`) to drop Version/Build headers and a Downloads footer, then rendered in the unified `UpdateDialog` via `ReleaseNotesView` before the user taps download/install.

- **Android**: selects the APK matching `Build.SUPPORTED_ABIS` (`selectApkAsset`), downloads it to Downloads, and launches the system package installer via `ApkInstaller`.
- **Linux (`.deb` / `.rpm`)**: `LinuxInstallDetector` checks the package manager owning `Platform.resolvedExecutable` (`rpm -qf` / `dpkg -S` + `dpkg-query`) while excluding sandboxes (Flatpak/Snap) and immutable/read-only roots (`ostree`, `NixOS`, `ro` mounts). `selectLinuxPackageAsset` picks the matching `.deb`/`.rpm` asset, downloads it to a temporary directory under `/tmp`, verifies its SHA-256 digest against `SHA256SUMS`, elevates via `pkexec /opt/sonora/sonora-updater` (using `packaging/linux/com.gmstyle.sonora.policy` for `apt-get`, `dnf` 4/5, `zypper`, or `rpm`), tears down audio/proxy/DB/single-instance/tray state, and spawns a detached watcher that relaunches `/opt/sonora/sonora` once the old PID exits.
- **Fallback**: portable `.tar.gz`, local dev builds, immutable systems, and unsupported architectures open GitHub Releases in the external browser (`UpdateInstallTarget.manual`).

Throttle: max 1 startup check/24h via `SharedPreferences`.

### 8.4 Signing

- **Keystore**: uploaded as base64 GitHub secret → decoded to `android/app/upload-keystore.jks`
- **Alias**: `gmstyle`
- **GitHub Secrets**: `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`
- **Android config**: `build.gradle.kts` reads from `key.properties`

---

## 9. Dynamic API Fields (Not Persisted)

These fields come from YTMusic APIs and are displayed directly in the UI **without** being saved to the local database.

### 9.1 Full Mapping

| Field | Source Type | Dart Type | Widget | Helper |
|---|---|---|---|---|
| `subscriberCount` | `ArtistFull` / `ArtistDetailed` | `String?` | ArtistScreen stats row | `stripYtLabel()` |
| `monthlyListeners` | `ArtistFull` / `ArtistDetailed` | `String?` | ArtistScreen, ArtistTile, ArtistCard | `stripYtLabel()` |
| `totalViews` | `ArtistFull` | `String?` | ArtistScreen stats row | `stripYtLabel()` |
| `description` | `ArtistFull` | `String?` | ArtistScreen `_ExpandableText` | direct |
| `playCount` | `SongDetailed` / `VideoDetailed` | `String?` | SongTile, SongCard, ContextMenuSheet, Home, Album | `stripYtLabel()` |
| `viewCount` | `SongFull` (`int?`), `VideoFull`/`VideoDetailed` (`String?`) | mixed | FullPlayerContent, ContextMenuSheet | `int.toCompact()` or `stripYtLabel()` |
| `publishDate` | `SongFull` / `VideoFull` | `String?` | FullPlayerContent (under artist) | direct |
| `musicVideoType` | `SongFull` / `VideoFull` | `String?` | MediaItem.extras → MV badge | direct |

### 9.2 Helpers in `stat_format.dart`

```dart
extension CompactNumber on int {
  String toCompact();  // 9200000 → "9.2M", 1500 → "1.5K"
}

String? stripYtLabel(String? value);  // "51M plays" → "51M"
extension StringX on String {
  String? get nullIfEmpty;  // "" → null
}
```

### 9.3 Discarded Fields (Not Used)

- `channelId` — duplicates `artistId`
- `category` — always "Music"
- `albumId` on `SongDetailed` — duplicates `album?.albumId`
- `uploadDate` — nearly identical to `publishDate`

---

## 10. Android Auto — Content Tree

### 10.1 Browse structure

```
/ (root)
├── Home                  (__home__)            [4th-class root tab 1/4, list + grouped subsections]
│   ├── Continue listening / Suggested           (in-progress episodes, history + EXTRA_SUGGESTED)
│   ├── Pulse Drops & Smart Mixes (__drops__)   (persisted Pulse Drops + Ask Mixes + local Mixes)
│   ├── Moods for your drive (__drive_moods__)  (Energy / Focus / Chill / Workout)
│   └── Personalized / YTMusic home shelves (online) OR Offline fallback (Downloads, Playlists, Artists)
├── Library               (__library__)         [root tab 2/4]
│   ├── YT Music          (__ytm_library__)     (signed-in & online only: Liked Songs LM, Playlists, Albums, Artists, Podcasts)
│   ├── Favorites         (__favorites__)        (Play All + Shuffle + track list)
│   ├── Playlists         (__playlists__)        (local & liked, Play/Shuffle/Like actions)
│   ├── Artists           (__artists__)          (followed artists → Play/Radio/Shuffle/Follow + Top songs/Albums/Singles)
│   ├── Albums            (__albums__)           (liked albums → Play/Shuffle/Like + tracks)
│   ├── Podcasts & Episodes (__podcasts__)
│   │   ├── Saved Episodes (__saved_episodes__) (bookmark-saved episodes with resume position)
│   │   └── {podcast}     (__podcast__:{browseId}) (Play/Shuffle/Subscribe + episode list)
│   ├── History           (__history__)          (Play/Shuffle + recently played)
│   └── Smart Mixes       (__mixes__)            (Most Played, Recently Played, Forgotten Favorites, Ask/Pulse Drops)
├── Explore               (__explore__)         [root tab 3/4, or offline banner state]
│   ├── Charts            (__charts__)           (Videos, Daily, Weekly, Genres, Languages, Top Artists)
│   └── Moods & Genres    (__moods__)            (categories → mood playlists)
└── Downloads             (__downloads__)       [root tab 4/4, offline-first grouped tree]
    ├── Downloaded Albums (__dl_album__:{id})
    ├── Downloaded Playlists (__dl_playlist__:{id})
    ├── Downloaded Podcasts (__dl_podcast__:{browseId})
    └── Singles / All Downloads
```

Playable items inside contextual shelves/albums/playlists/podcasts use encoded `AaMediaId.playTrack(...)` IDs (`__play__:{contextKind}:{contextId}:{index}:{videoId}`) so playback preserves the surrounding queue and starts at the tapped track's `initialIndex`. Entity actions use `__act__:{action}:{targetKind}:{targetId}` (and legacy `__action__:` IDs remain supported).

### 10.2 Custom Actions

Now Playing actions are built adaptively in `PlayerMediaControls.build`:

**Music mode:**

| Action | ID | Function |
|---|---|---|
| Like (Local) | `actionLike` (`like`) | Toggle local liked song (Coolwalk slot 1) |
| Like on YT Music | `actionYtmLike` (`ytm_like`) | Toggle remote `rateSong` using custom YT Music icon (`ic_ytm_outline` / `ic_ytm_filled`; signed-in & online only, Coolwalk slot 2) |
| Shuffle | `actionShuffle` (`shuffle`) | Toggle shuffle mode |
| Repeat | `actionRepeat` (`repeat`) | Cycle repeat (none → all → one) |
| Start Radio | `actionStartRadio` (`start_radio`) | Start dynamic radio from current track (hidden offline) |

**Podcast Episode mode:**

| Action | ID | Function |
|---|---|---|
| Rewind 10s | `action_rewind_10` | Seek backward 10 seconds |
| Forward 30s | `action_forward_30` | Seek forward 30 seconds |
| Save Episode | `action_like` | Toggle `liked_episodes` bookmark |
| Playback Speed | `action_cycle_speed` | Cycle playback rate `1.0x → 1.25x → 1.5x → 2.0x` |

**In-tree Entity Actions (also parsed by `AaMediaId`):**

- Album: `play` / `shuffle` / `affinity` (local like) / `ytm_affinity` (save/remove on YTM when signed in & online)
- Artist: `play` / `shuffle` / `radio` / `affinity` (local follow) / `ytm_affinity` (subscribe/unsubscribe on YTM when signed in & online)
- Playlist / Local Playlist: `play` / `shuffle` / `affinity` (local like) / `ytm_affinity` (save/remove non-editable non-`LM` playlist on YTM)
- Podcast: `play` / `shuffle` / `affinity` (local subscribe) / `ytm_affinity` (save/remove on YTM when signed in & online)
- Smart Mix / History / Favorites / YT Music Liked Songs (`LM`) / Downloads / Pulse Drop / Ask Mix: `play` / `shuffle`

All Android Auto remote YTM mutations sync bidirectionally with `YtmLibraryNotifier` / `PlayerNotifier` via `SonoraAudioHandler.ytmMutations`, `notifyYtmSongLikeChanged`, `notifyYtmCollectionChanged`, and `onYtmSessionChanged`.

### 10.3 AudioService & Manifest Config

- `main.dart` sets `androidBrowsableRootExtras` and `AndroidManifest.xml` declares `AudioService` browse hints (`CONTENT_STYLE_SUPPORTED = true`, `CONTENT_STYLE_BROWSABLE_HINT = 2` grid default with per-item overrides, `CONTENT_STYLE_PLAYABLE_HINT = 1` list default) plus `MEDIA_PLAY_FROM_SEARCH` on `MainActivity`.
- `PlayerMediaControls`, `AaL10n`, and `HeadlessSessionCoordinator` localize labels without `BuildContext` via `resolveAaL10n()` (`lookupAppLocalizations(PlatformDispatcher.instance.locale)`).
- Headless sessions run without `PlayerNotifier` mounted: `HeadlessSessionCoordinator` records listening history and handles Up Next radio prefetch/advance, while transient `onPlayError` events surface localized `PlaybackState.errorMessage` values.

---

## 11. Linux Specifics

### 11.1 System Tray

`LinuxTrayService` uses `tray_manager` and [`linux_tray_models.dart`](../lib/core/utils/linux_tray_models.dart) (`DBusMenu`) for:

- Tray icon with play/pause state
- Localized context menu: Now Playing header, Play/Pause, Next, Previous, Toggle Like, Shuffle/Repeat mode, Queue submenu, Sleep timer, Mute/Volume presets, Offline toggle, quick navigation (Home, Search, Library, YT Music, Downloads, Ask), Resume/Shuffle Liked, and Quit
- `window_manager` with `setPreventClose(true)` — close → hide to tray

### 11.2 MPRIS

`audio_service_mpris` provides D-Bus MPRIS integration on Linux. There is **no MPRIS-specific code in `main.dart`**: the package is a federated platform implementation that registers itself as `AudioServicePlatform.instance`, so it activates implicitly when `AudioService.init` runs. It derives the D-Bus identity from `androidNotificationChannelId` / `androidNotificationChannelName` in `AudioServiceConfig`, and forwards D-Bus play/pause/next/previous/seek to `SonoraAudioHandler`.

Being Dart-only, it does not appear in `linux/flutter/generated_plugin_registrant.cc`.

### 11.3 Linux Packaging

Packages are built via `packaging/linux/build-packages.sh` using `fpm`:

```bash
flutter build linux --release
bash packaging/linux/build-packages.sh --format all
```

Produces:

| Format | File | Install command |
|--------|------|----------------|
| **DEB** | `build/packages/sonora_<version>-<build>_amd64.deb` | `sudo dpkg -i build/packages/sonora_*.deb` <br> `sudo apt install -f` (auto-resolve deps) |
| **RPM** | `build/packages/sonora-<version>-<build>.x86_64.rpm` | `sudo dnf install build/packages/sonora-*.x86_64.rpm` |

**Layout** (both formats):

- Binary → `/opt/sonora/sonora`
- Symlink → `/usr/bin/sonora` (PATH access)
- Desktop entry → `/usr/share/applications/com.gmstyle.sonora.desktop`
- Icons → `/usr/share/icons/hicolor/{48,64,128,256}/apps/sonora.png` + scalable SVG
- Tray icon → `/opt/sonora/tray_icon.png`
- Post-install → `gtk-update-icon-cache` + `update-desktop-database`

**Dependencies** (auto-resolved by the package manager):

- `libgtk-3-0` / `gtk3` — GTK3 runtime
- `libayatana-appindicator3-1` / `libappindicator-gtk3` — System tray icon
- `libmpv2` / `mpv-libs` — Linux audio backend (`just_audio_media_kit`)

**Options:**

- `--format deb|rpm|all` — select package format
- `--skip-build` — skip `flutter build linux --release` if bundle already exists

---

## 12. Settings — Persistent Preferences

`SettingsNotifier` (backed by `SharedPreferences`) manages portable prefs plus a few device/runtime keys. Export/import of `backup.json` → `settings` is centralized in `Settings.toBackupMap` / `applyBackupMap` (plus `EqualizerState.toBackupMap` / `EqualizerNotifier.applyBackupMap`) so keys cannot drift from the `k*Key` constants.

| Key | Type | Default | Backup | Side-effect |
|---|---|---|---|---|
| `themeMode` | int (ThemeMode enum) | 0 (system) | yes | ThemeProvider |
| `useAmoled` | bool | false | yes | ThemeProvider |
| `gl` | String | "US" | yes | Applied when YTMusic initializes at startup; reinitialize + invalidate home on change |
| `hl` | String | "en" | yes | Applied when YTMusic initializes at startup; reinitialize + invalidate home on change |
| `crossfadeSeconds` | int | 2 | yes | `PlaybackVolumeController` crossfade |
| `restoreQueueOnStartup` | bool | true | yes | Restore at boot |
| `autoPlayUpNext` | bool | true | yes | PlayerNotifier auto-play |
| `streamAudioQuality` | String (`high`/`mid`/`low`) | `high` | yes | Proxy / audio stream pick; clears URL + media cache |
| `mediaCacheSize` | String (`mb500`/`gb1`/`gb2`/`gb5`) | `gb1` | yes | `MediaCacheService` max size |
| `downloadQuality` | String (`high`/`mid`/`low`) | `high` | yes | `StartDownloadUseCase` audio stream pick |
| `downloadOnlyOnWifi` | bool | false | yes | StartDownloadUseCase |
| `trackHistory` | bool | true | yes | History insert on play |
| `checkUpdatesOnStartup` | bool | true | yes | UpdateNotifier at boot |
| `isLibraryGridView` | bool | false | yes | Library layout |
| `artworkStyle` | String (`vinyl`/`pulse`/`bars`/`plain`) | `vinyl` | yes | Player artwork stage. Episodes stay `plain` |
| `brandAccent` | String (`cyan`/`azure`/`indigo`/`violet`/`fuchsia`/`rose`/`red`/`orange`/`amber`/`lime`/`green`/`mint`) | `cyan` | yes | Brand fill. Surfaces stay Pulse |
| `useVinylStyle` | bool | true | yes | Legacy twin of `artworkStyle == vinyl`. Read only when `artworkStyle` is absent |
| `reduceEffects` | bool | false | yes | Reduced motion / effects |
| `offlineMode` | bool | false | yes | Downloads-only playback + disable network CTAs |
| `localSyncEnabled` | bool | false | yes | P2P sync server |
| `localSyncAutoEnabled` | bool | false | yes | Auto-start local sync |
| `playlistConflictStrategy` | String | `merge` | yes | Local playlist merge strategy |
| `equalizerEnabled` | bool | false | yes | `EqualizerController` (prefs owned by `EqualizerNotifier`) |
| `equalizerGains` | StringList (5 bands) | `0.0`×5 | yes | `EqualizerController` filter gains |
| `equalizerPreset` | String | `flat` | yes | Display preset name in Equalizer UI |
| `wrappedSeenYear` | int? | null | no | Last calendar year whose Sonora Wrapped was opened on this device |
| `downloadPath` | String? | null | no | Device filesystem path; not portable |
| `lastUpdateCheckTime` | int | — | no | Runtime throttle |
| `postQueueSplitDone` | bool | — | no | One-shot queue migration |
| `batteryPromptDismissed` | bool | — | no | One-shot Android prompt |
| `deepseekApiKey` | String? | null | no | Device-local personal DeepSeek key (enables BYOK mode) |
| `askProxyUrlOverride` | String | `""` | no | Device-local override for managed Ask proxy URL |
| `askDropsEnabled` | bool | true | no | Toggle proactive Pulse Drops generation |
| `askNotificationsEnabled` | bool | false | no | Toggle local notifications for new Pulse Drops |
| `askUseTasteContext` | bool | true | no | Allow Ask library/taste tools to read listening history |
| `askInstallId` | String | auto-generated | no | Anonymous device install ID for Worker quota headers |
| `lastAskDropEvalTime` | int | — | no | Runtime 24h Pulse Drop evaluation throttle |

`librarySortType` (library UI) and sync pairing ids are also persisted locally and are not part of the settings backup map. Legacy Ask/Gemini keys (`askMode`, `geminiApiKey`, `aiIntroSeen`) are deleted during migration on load.

On first launch after an upgrade, `migrateLegacySettingsPrefs` copies leftover `streamQuality` into `streamAudioQuality` (so the user's chosen quality is kept) and deletes `streamQuality` plus leftover `enableVideoPlayback`. New keys missing from older installs use the defaults above. Import of an older zip ignores unknown keys and still maps `streamQuality` → `streamAudioQuality`.

---

## 13. Tests

### 13.1 Test Files

143 files, 1105 tests as of `2.1.7+92`. Counts below are `test(` / `testWidgets(` occurrences. Video-player tests were removed with in-app video playback; equalizer interpolation and just_audio mapping tests were added. Main suites (not exhaustive):

| File | Count | Coverage |
|---|---|---|
| `test/daos_test.dart` | 83 | All DAOs with upsert, edge cases |
| `test/library_repository_test.dart` | 40 | Toggle, mapping, CRUD |
| `test/playback_intent_controller_test.dart` | 19 | MediaSession PLAY contract, interruptions, engine reports, cold restore |
| `test/settings_provider_test.dart` | 34 | Settings model + setters + backup map + upgrade migration |
| `test/track_transition_coordinator_test.dart` | 13 | Cascade order and `isResolvingItem` suppression |
| `test/track_url_resolver_prefetch_test.dart` | 15 | Lazy resolve + adaptive lookahead |
| `test/queue_meta_atomicity_test.dart` | 12 | Atomic playback-pointer persistence |
| `test/media_cache_service_test.dart` | 14 | LRU disk cache behaviour |
| `test/queue_controller_to_media_test.dart` | 14 | `toMedia` URI selection (proxy / file / dummy) |
| `test/stream_quality_selector_test.dart` | 8 | audioOnly tiers + muxed fallback |
| `test/update_asset_selection_test.dart` | 12 | Per-ABI APK pick for the in-app updater (incl. universal bridge) |
| `test/media_cache_uri_test.dart` | 8 | Cache URI classification |
| `test/playback_restore_local_url_test.dart` | 7 | Restore with local / stale / audio-only cache URLs |
| `test/just_audio_playback_engine_test.dart` | 7 | Repeat-mode + `AudioSource` tag mappings |
| `test/cast_playback_interruption_test.dart` | 7 | Cast-only interruptions; local path left to `just_audio` |
| `test/equalizer_interpolation_test.dart` | 4 | 5-band → device-band gain interpolation |
| `test/battery_prompt_provider_test.dart` | 6 | Battery-optimisation prompt state |
| `test/downloads_notifier_test.dart` | 12 | Download progress state |
| `test/core/url_staleness_test.dart` | 5 | Stream URL expiry checks |
| `test/local_audio_proxy_server_test.dart` | 12 | Loopback server, quality query params, validation |
| `test/playback_state_publisher_test.dart` | 6 | engine state → `AudioProcessingState` |
| `test/player_state_test.dart` | 7 | PlayerState + Settings base |
| `test/queue_split_test.dart` | 5 | User queue / Up Next section split |
| `test/release_changelog_test.dart` | 5 | Release-notes sanitisation |
| `test/ytmusic_datasource_test.dart` | 5 | Live network: search, suggestions, reinitialize |
| `test/android_auto_recent_test.dart` | 3 | AA recent-items node |
| `test/core/extensions/duration_ext_test.dart` | 3 | `Duration` → `"3:45"` |
| `test/media_cache_size_test.dart` | 3 | Cache size accounting |
| `test/youtube_request_scheduler_test.dart` | 5 | Request throttling + 429 cool-down |
| `test/queue_repository_test.dart` | 1 | Queue persist / restore round-trip |

`test/ytmusic_datasource_test.dart` hits the live YouTube Music API and can fail offline. CI runs `flutter test --exclude-tags integration` so these live-network tests do not gate validate/release.

### 13.2 Commands

```bash
# Static analysis
flutter analyze

# Tests (unit / widget; same as CI)
flutter test --exclude-tags integration

# Live YouTube Music API (optional, local)
flutter test --tags integration

# Drift code generation
dart run build_runner build --delete-conflicting-outputs

# l10n generation
flutter gen-l10n
```

---

## 14. Git Dependencies

`dart_ytmusic_api`, `youtube_explode_dart`, and `youtube_explode_webview` are git dependencies pointing at `gmstyle`'s forks (tracking `dev` / default branch):

```yaml
dart_ytmusic_api:
  git:
    url: https://github.com/gmstyle/dart_ytmusic_api.git

youtube_explode_dart:
  git:
    url: https://github.com/gmstyle/youtube_explode_dart.git

youtube_explode_webview:
  git:
    url: https://github.com/gmstyle/youtube_explode_dart.git
    path: packages/youtube_explode_webview
```

Album, playlist and artist list rows expose `SongDetailed.isPlayable` / `VideoDetailed.isPlayable` from YouTube Music's grey-out display policy. Detail screens and catalog cards keep unplayable rows in the list (dimmed + ban icon); the song context menu hides play / queue / radio / download / add-to-playlist / new like (unlike remains if the row was already saved). `PlayAlbumUseCase` / `PlayPlaylistUseCase` drop them before building the queue. YouTube playlist sync/refresh and Spotify import matching also skip unplayable candidates (`skippedCount` / `skipped`). See `lib/core/utils/playable_tracks.dart`.

`getAlbum` additionally resolves greyed-out tracks during load: it follows each track's YouTube Music watch-page `rel=canonical` redirect in parallel. When a replacement upload exists, `SongDetailed.videoId` becomes that id, `originalVideoId` keeps the catalog id, and `isPlayable` is set to `true`, so the album page and Play all stay aligned. Tracks with no redirect stay unplayable (UI + queue handling unchanged). Local favorites and playlist entries already saved are left as-is (no purge).

To update:

```bash
flutter pub upgrade dart_ytmusic_api
```

---

## 15. Deep Links & Share (`sonora://`)

Outbound share and inbound open use the custom scheme **`sonora://`** (no HTTPS landing page). Helpers live in `lib/core/link/`.

### URL contract

| Kind | Shared URL | Inbound action |
|------|------------|----------------|
| Track / MV | `sonora:///track/{videoId}` | `playVideoId` only (no track screen) |
| Episode | `sonora:///episode/{videoId}` | `go('/episode/…')` |
| Artist | `sonora:///artist/{artistId}` | `go('/artist/…')` |
| Album | `sonora:///album/{albumId}` | `go('/album/…')` |
| Playlist | `sonora:///playlist/{playlistId}` | `go('/playlist/…')` |
| Podcast | `sonora:///podcast/{browseId}` | `go('/podcast/…')` |
| User | `sonora:///user/{channelId}` | `go('/user/…')` |
| Browse section | `sonora:///browse-section/{browseId}?params=&title=` | `go` with query |

- **Build / parse**: `buildSonoraLink` / `parseSonoraLink` in `sonora_link.dart` (safe `Uri` encoding; rejects other schemes).
- **Share text**: `formatSonoraShareText` / `buildSonoraShareCaption` → `{title} — {subtitle}\n{url}` when metadata is available.
- **Share helper**: `shareSonoraLink` — on **Linux** copies to the clipboard (`SonoraShareResult.copied` + toast `linkCopied`); elsewhere `SharePlus.instance.share` (`share_plus` v12+ API).
- **Dispatch**: `SonoraLinkHandler` / `dispatchSonoraLink` in `sonora_link_handler.dart`. Wired from `SonoraApp` after the first frame (pending queue if `rootNavigatorKey` is not ready yet). Offline navigate/play shows `deepLinkNeedsConnection` (track still plays if the id is in `downloadedIdsProvider`). Failures use `deepLinkOpenFailed`.

Share call sites (context menu, player, episode screen, user screen) emit `sonora://` URLs with title/subtitle when known. Backup share and Sonora Wrapped are unchanged.

### Android

- `AndroidManifest.xml`: `VIEW` + `BROWSABLE` + `DEFAULT` intent-filter with `android:scheme="sonora"` on `MainActivity` (`singleTop`).
- **`flutter_deeplinking_enabled=false`** inside `MainActivity` so Flutter’s built-in deeplink handler (and thus GoRouter) does **not** consume the same intent as `app_links`.
- **Single ingress**: `app_links.uriLinkStream` (includes cold-start; do not also call `getInitialLink()`) → `SonoraLinkHandler` only.
- GoRouter still has `overridePlatformDefaultLocation: true` and `onException` as belt-and-suspenders for unknown paths like `/track/…`.

### Linux single-instance

- Module: `lib/core/utils/linux_single_instance.dart`.
- Unix domain socket at `$XDG_RUNTIME_DIR/sonora/instance.sock` (fallback `~/.local/share/sonora/instance.sock`).
- Called at the start of `main()` **before** `runApp`: secondary process forwards argv URI and `exit(0)`; primary listens and exposes `uriStream`.
- On a forwarded URI the primary calls `windowManager.show()` + `focus()` (works when hidden in tray).
- **GtkApplication D-Bus uniqueness**: closing the window only hides to tray, so `xdg-open sonora://…` usually hits an already-running primary. The native runner (`linux/runner/my_application.cc`) detects `g_application_get_is_remote()`, writes the URI to the same Unix socket, then activates the primary. Without that bridge, only the window is presented and Dart never sees the link.
- Desktop packaging: `Exec=… %u`, `MimeType=x-scheme-handler/sonora;`, and best-effort `xdg-mime default com.gmstyle.sonora.desktop x-scheme-handler/sonora` in `post-install.sh` / release `install.sh`.
- If a stale `~/.local/share/applications/com.gmstyle.sonora.desktop` shadows the system entry after an RPM/DEB upgrade, remove or refresh that user file so `%u` / `MimeType` take effect.

### Pre-release checklist

- [ ] Share track/album → text includes title (and artist when known) + `sonora://` URL
- [ ] Linux: Share → clipboard + “Link copied” toast (no email client)
- [ ] Android: `adb shell am start -a android.intent.action.VIEW -d 'sonora:///track/…'` → play, no ErrorScreen
- [ ] Android: same for `sonora:///album/…` → album screen
- [ ] Linux: `xdg-open 'sonora:///…'` cold start and with app in tray → one instance, correct action
- [ ] Offline: open a non-downloaded link → error toast, no crash

---


## 16. Palette Provider

`palette_provider.dart` extracts dominant colors from album/artist artwork using `palette_generator_master`:

```dart
final paletteNotifierProvider =
    NotifierProvider<PaletteNotifier, Map<String, PaletteData>>();
```

`PaletteData` contains `dominantColor` (Color) and `isDark` (bool). Used by the player screen for dynamic background theming based on the current song artwork.

---

## 17. Action Feedback

`action_feedback_provider.dart` is the single entry point for transient UI messages (e.g. "Added to queue", play/shuffle started, soft errors):

```dart
enum FeedbackKind { confirm, error }

void report(String message, {FeedbackKind kind = FeedbackKind.confirm});

final actionFeedbackProvider =
    NotifierProvider<ActionFeedbackNotifier, ActionFeedback?>();
```

`ActionFeedbackListener` (mounted in mobile / tablet / wide shells) listens and renders via `FeedbackToast`: an overlay chip at the top using `surfaceContainerHigh`, `onSurface`, radius 20, and an 8px role mark (`primary` or `error`). Duration is 2 s for confirm and 4 s for error. Copy must come from `AppLocalizations`; exception details go to `debugPrint`, not the chip.

`OfflineBanner` remains a separate persistent status chip (top-right; tap disables manual offline) and does not emit a second transient message on tap. `DownloadProgressBanner` is the matching persistent progress chip above the dock.

---

## 18. Checklist for Common Changes

### Adding a dynamic API field to the UI

1. Add the field to the `dart_ytmusic_api` model (in the separate repo)
2. Pass the field through the chain: `YtmusicDatasource` → `MusicRepositoryImpl` → Use Case/Provider → Widget
3. If numeric or has YTM suffix, use `int.toCompact()` or `stripYtLabel()` from `stat_format.dart`
4. Add l10n key in `app_en.arb` + `app_it.arb` → `flutter gen-l10n`

### Adding a Drift table

1. Create the file in `lib/data/datasources/local/tables/`
2. Add the table to `@DriftDatabase(tables: [...])` in `database.dart`
3. Increment `schemaVersion`
4. Add migration in `MigrationStrategy.onUpgrade`
5. Add methods to the appropriate DAO
6. `dart run build_runner build --delete-conflicting-outputs`

### Adding a screen with adaptive layout

1. Create `lib/presentation/features/nome_feature/`
2. Create 3 layouts: `*_mobile_layout.dart`, `*_tablet_layout.dart`, `*_wide_layout.dart`
3. Create the main screen using `LayoutBuilder` to select the layout
4. On wide, pick one family from §7.1 (feed, facet, entity, document). Feed and facet do not use `Center` + `maxWidth`
5. Add the route in `router.dart`
6. Create the provider if needed

### Manual release build

```bash
# Android — universal + per-ABI splits, as the release workflow does
flutter build apk --release --build-name=2.1.7 --build-number=92
flutter build apk --release --split-per-abi --build-name=2.1.7 --build-number=92
# optional: drop emulator-only split
rm -f build/app/outputs/flutter-apk/*x86_64*.apk

# Linux — Flutter bundle
flutter build linux --release

# Linux — DEB/RPM packages
bash packaging/linux/build-packages.sh --format all
```

The CI/CD `release.yml` workflow handles everything automatically on push to `main`.

---

## 19. P2P Local Synchronization

Sonora implements a peer-to-peer (P2P) local synchronization mechanism to sync the user's music library (likes, custom playlists, subscribed podcasts, saved episodes, listening history, search history) directly over Wi-Fi between two devices (Android & Linux) running the application.

### 19.1 Architecture & Flow

The sync process is divided into discovery and data transfer:

1. **Discovery (UDP Sockets)**:
   - When the user opens the Sync Dialog, the app starts listening on UDP port `53530`.
   - The scanning client broadcasts a `SONORA_DISCOVERY_REQUEST` packet to the subnet on port `53530`.
   - Listening servers respond with a unicast message formatted as: `SONORA_DISCOVERY_RESPONSE;<friendly_device_name>;<http_server_port>`.
   - The scanner parses this response and adds the device to the list.

2. **Data Sync Server (Shelf)**:
   - When **Local Sync** is toggled ON in Settings, `SonoraSyncService` boots a local HTTP `shelf` server bound to a dynamic free port.
   - The server exposes a `POST /api/sync/merge` endpoint to receive library sync requests.
   - When a request is received, the server extracts the payload containing the remote library details.
   - A global approval prompt is shown to the user on the receiving device via `main.dart`'s incoming request stream. If accepted, it invokes `MergeLibraryUseCase` to merge the SQLite data.

3. **Client Request**:
   - The client serializes its local Drift DB data in memory (similar to the backup mechanism but without writing files to disk) and POSTs it to the target device's `/api/sync/merge` endpoint.
   - Once the server processes and merges the data, it returns its own merged library payload back to the client, allowing both devices to stay fully in sync (mutual two-way sync).

### 19.2 Key Classes

- `SonoraSyncService` ([sync_service.dart](../lib/data/services/sync_service.dart)): Direct interface with raw sockets and HTTP servers. Controls server/client lifecycles and parses UDP payloads.
- `MergeLibraryUseCase` ([merge_library_use_case.dart](../lib/domain/usecases/backup/merge_library_use_case.dart)): Deep SQLite library merging logic. Merges liked songs, artists, playlists, albums, **liked podcasts**, **liked episodes**, local playlists, history, and search histories. Uses database transactions to ensure data consistency.
- `SyncNotifier` ([sync_provider.dart](../lib/presentation/providers/sync_provider.dart)): Riverpod notifier representing the P2P sync state machine (`SyncState`). Operates reactively and toggles the local server on/off based on the persistent `localSyncEnabled` settings provider.

### 19.3 User Experience & Error Handling

- **Device Naming**: Automatically generates a friendly name based on OS and environment (e.g. `"Sonora (gmstyle - Linux)"` by reading the host's `USER` env variable, or `"Sonora (Android)"`), preventing loopback IP aliases (`"localhost"` or DHCP router hostnames) from cluttering the UI.
- **Friendly Exceptions**: Dio connection errors or rejected requests (HTTP 403) are caught and mapped to user-friendly translated labels.
- **Debug Inspection**: Technical exceptions (stack traces/raw errors) are only displayed in the UI when compiled in debug mode (`kDebugMode` is true). In release builds, only clean and descriptive localized alerts are presented to the user.

---

## 20. Listening Statistics & Sonora Wrapped

Sonora features a local-first **Listening Statistics** dashboard and an interactive **Sonora Wrapped** flow. All statistics and summaries are calculated offline directly from the Drift SQLite database.

### 20.1 Offline Data Aggregation

- **Database Query**: Both `StatsScreen` (`statsProvider`) and Sonora Wrapped (`wrappedStatsProvider`) read from real-time reactive streams of `play_events` (schema v28, indexed on `played_at` and `video_id`). Legacy `history` rows are backfilled into `play_events` on schema v27 → v28 upgrade (and on legacy pre-v28 backup imports/merges) preserving cumulative `playCount` at `playedAt`.
- **Period Filtering**: `StatsScreen` defaults to **Last 30 days** (`statsPeriodProvider`) and offers pill `ChoiceChip` filters for **Last 7 days**, **Last 30 days**, **This year**, **All time**, and dynamic past calendar years discovered via `statsAvailableYearsProvider` (`watchPlayEventYears()`).
- **Music vs podcast split**: Rows with `contentType == 'episode'` are aggregated separately from music (`song` / `video` / default).
- **Listening Time & KPIs**:
  - For each event row, listening time is `duration * playCount` (missing duration fallback: **210s** for music, **1800s (30 min)** for episodes).
  - Durations `>= 60 min` are formatted as `{hours}h {minutes}m`.
  - `StatsListeningTimeCard` also displays period KPIs: total plays, unique tracks, unique artists (music only), and active days.
- **Top Items**:
  - **Top Songs**: Music events grouped by `videoId`, sorted by `playCount`, limited to 5, displaying play counts and launching playback on tap when online.
  - **Top Artists**: Music events grouped by `artist` name (sum of play counts) + latest thumbnail.
  - **Top Episodes**: Episode events grouped by `videoId`, sorted by `playCount`, limited to 5, displaying play counts.
  - **Top Podcasts**: Episode events grouped by `podcastBrowseId` / podcast name into `PodcastStats`, limited to 5.
- **Activity Charts**:
  - **Activity Trend** (`StatsActivityTrendChart`): Daily buckets for 7d/30d, monthly buckets for calendar years and trailing 12 months on All time, with tooltips showing plays and minutes.
  - **Hourly Distribution**: Exact per-event play counts into 24 bins by hour of `playedAt` (0–23).
  - **Weekly Distribution**: Exact per-event play counts into 7 bins by weekday (Monday–Sunday) with tooltips.
- **Availability Guard**: Sonora Wrapped unlocks only during the end-of-year season (**December 1 – January 7**; Jan 1–7 targets `year - 1`) when `play_events` for that Wrapped calendar year contains at least **3 unique music tracks** and total listening duration of at least **5 minutes**.
- **AI Narrator & Pulse Drops**: `WrappedFacts` carries `year` in `toPromptMap()` / `fingerprint`, and both client BYOK (`generate_wrapped_narrative_use_case.dart`) and proxy (`workers/ask-proxy/src/prompts.ts`) prompts frame the narration for that calendar year. `StatsAiInsightCard` displays a `Wrapped {year}` pill badge to stay unambiguous alongside period filters. `EvaluateProactiveDropsUseCase` reads `play_events` via `getPlayEventsInRange` for `weekly_recap` (7d) and `heavy_rotation` (14d) so lifetime `history.playCount` never inflates recent windows.
- **Uncapped Backup & Sync**: `ExportBackupUseCase`, `ImportBackupUseCase`, and `MergeLibraryUseCase` read all `play_events` without the previous 10,000-row cap.

### 20.2 Sonora Wrapped Stories UI (`sonora_wrapped_view.dart`)

The Wrapped features a story-style sequential slide transition mechanism (similar to Instagram/Spotify Stories) with a glassmorphic aesthetic:

- **Slide Sequencing**: State machine (`_currentSlide`) + `Timer` progress indicators at the top.
- **Story Timeline** (includes music and podcast slides when data exists):
  - Intro (neon gradient + vinyl animation)
  - Total listening duration (animated count)
  - Top Artist
  - Top Songs
  - Top Podcasts / Top Episodes (when podcast listening data is present)
  - Summary & Share (`SharePlus`)
- **Entry points** (only during season when the guard passes):
  - Home resume zone (`HomeWrappedEntry`): [SonoraWrappedBanner] until `Settings.wrappedSeenYear == activeYear`, then a compact replay row. On mobile the card is full width above the resume row. On tablet and wide it sits in the mixes column of that row, still stacked, so the action stays with the title. The statistics pane uses the same stacked card at the pane width. Cards follow `cardTheme` (elevation 0, `surfaceContainerHigh`, scheme colors, `FilledButton`). Opening Wrapped calls `SettingsNotifier.markWrappedSeenForYear(year)`. The key is stored with the other preferences and left out of backup settings.
  - Statistics tab banner, only rendered when `wrappedStatsProvider` is available for the active season.
- **Interactions**:
  - Tap left ~30%: previous slide
  - Tap right ~70%: next slide
  - Top-right `X`: exit Wrapped

---

## 21. Podcasts & Episodes (parity with music entities)

Podcasts are first-class library/player citizens (local subscribe only — **no** remote YouTube Music subscribe API).

### 21.1 Screens & navigation

| Screen | Route | Role |
|---|---|---|
| `PodcastScreen` | `/podcast/:browseId` (also under `/search/...`) | Podcast metadata, episode list, subscribe, play/shuffle, download-all |
| `EpisodeScreen` | `/episode/:videoId` | Episode detail, play from podcast context, save episode, go-to-podcast |
| Library **Podcasts** tab | Library tab index | Lists `liked_podcasts`; search filter includes podcasts/episodes |

Search episode taps navigate to `EpisodeScreen` (not immediate play). Podcast list row taps still start playback via `playPodcast`.

### 21.2 Data & playback

- Tables: `liked_podcasts`, `liked_episodes`; history columns `contentType` + `podcastBrowseId` (schema **v20**).
- `PlayPodcastUseCase` maps `PodcastEpisode` → `MediaItem` with `contentType=episode`.
- `LibraryNotifier` / `LibraryRepository` expose subscribe + save-episode CRUD; backup/P2P merge include both collections (backup **v3**).
- `ContextMenuSheet.showForPodcast` / `showForEpisode` mirror album/song menus.
- Home `HomeSectionRenderer` renders `PodcastDetailed` / `EpisodeDetailed` cards (Podcasts chip no longer filtered out).

### 21.3 Explore & users (related YTM surfaces)

| Feature | API (`MusicRepository`) | UI |
|---|---|---|
| Charts | `getCharts` | `ChartsScreen` (`/charts`), AA `__charts__` |
| Moods & Genres | `getMoodCategories` / `getMoodPlaylists` | `MoodsScreen` + `MoodPlaylistsScreen`, AA `__moods__` |
| New Releases | `getNewReleases` / `GetNewReleasesUseCase` | `NewReleasesScreen` (`/new-releases`) |
| User channels | `getUser` / `getUserVideos` / `getUserPlaylists` | `UserScreen` + nested videos/playlists routes |
| Related (player) | related browse via song metadata; podcast episodes when `podcastBrowseId` set | `PlayerSubView.related` + `related_view.dart` |
| Show notes (player) | `EpisodeFull.description` | `PlayerSubView.notes` + `show_notes_view.dart` |

---

## 22. YouTube Music Account & LAN Device Link

Sonora supports optional YouTube Music sign-in so users can access personalized Home shelves, library items, and age-gated tracks across Android, Linux, and Android TV.

### 22.1 Session storage & service

- **`YoutubeSessionStore`** ([youtube_session_store.dart](../lib/data/services/youtube_session_store.dart)): Persists filtered YouTube auth cookies and the cached `AccountInfo` card to `youtube_session.json` inside the application support directory, **encrypted at rest with AES-256-GCM** (`package:cryptography`) using a per-install 32-byte key in `youtube_session.key` (deleted on `clear()` for cryptographic erasure). Excluded from Sonora JSON backups and Android Auto Backup / device-to-device transfers (`backup_rules.xml`, `data_extraction_rules.xml`).
- **`YoutubeAccountService`** ([youtube_account_service.dart](../lib/data/services/youtube_account_service.dart)): Restores cookies into `YTMusic.cookieJar` at startup, applies new cookies via `applyAuthCookies` (forcing `SOCS=CAI`), reinitializes `YtmusicDatasource` with the active `gl`/`hl`, and calls `streams.invalidatePoTokenSession()` on sign-in, sign-out, or remote `LOGIN_INFO` revocation (clearing the BotGuard minter, URL cache, and active `SabrProxySession`s). Sign-out and revocation also call `clearDesktopWebSession()` ([desktop_web_session.dart](../lib/data/services/desktop_web_session.dart)), which wipes the Linux WebKitGTK profile (`WebviewWindow.clearAll()`); cookies there are memory-only, but `localstorage`/`indexeddb` persist on disk.

### 22.2 Providers & Home reactivity

- **`youtubeAccountProvider`** ([youtube_account_provider.dart](../lib/presentation/providers/youtube_account_provider.dart)): Exposes `YoutubeAccountState` (`signedIn` and monotonic `sessionGeneration`). `youtubeSessionStoreProvider` defaults to `null` so widget tests that do not override it remain in guest state cleanly.
- **`youtubeAccountInfoProvider`**: When signed in, fetches live profile metadata via `YtmusicDatasource.getAccountInfo()` (`account/account_menu`) when online and caches it to disk, falling back to `cachedAccount()` when offline or when `account_menu` is unavailable.
- **Home feed refresh**: `homeBaseResultProvider` and `homeEditorialSectionsProvider` watch `youtubeAccountProvider.select((a) => a.sessionGeneration)` so sign-in and sign-out refresh Home shelves reactively.

### 22.3 Sign-in flows & LAN handoff

- **Android (phone/tablet, `!isAndroidTv`)**: `YoutubeLoginWebView` ([youtube_login_webview.dart](../lib/presentation/features/settings/youtube_login_webview.dart)) clears WebView cookies asynchronously via `MainActivity.clearWebViewCookies`, strips `; wv)` / `Version/4.0` from the system WebView UA (`MainActivity.getDefaultUserAgent`), runs Google `ServiceLogin` directly, settles on `music.youtube.com`, captures cookies only from YouTube origins (`WebViewCookieReader`, never `.google.com`) plus `account_menu` `AccountInfo` (`SESSION_INDEX`, `DELEGATED_SESSION_ID`, `VISITOR_DATA`), and applies them via `youtubeAccountProvider`.
- **Cookie rotation & revocation**: `YTMusic.onSessionCookiesChanged` triggers a debounced `YoutubeSessionStore.scheduleSaveFrom` so rotated cookies persist to `youtube_session.json`; `onSessionRevoked` clears local session state if YouTube explicitly wipes `LOGIN_INFO`.
- **Linux (phone-free, `isLinux`)**: `YoutubeLoginLinuxDialog` ([youtube_login_linux.dart](../lib/presentation/features/settings/youtube_login_linux.dart)) opens a native WebKitGTK window through `desktop_webview_window` (`webview_flutter` has no Linux implementation), and keeps Google popups/`target=_blank` links in the same window with an injected script. It polls `getAllCookies()` (per current URI) plus `location.href`, collects cookies only from YouTube hosts through `YoutubeLoginCookieCollector` ([youtube_login_rules.dart](../lib/data/services/youtube_login_rules.dart)), and finishes on `music.youtube.com` once `SAPISID` + `LOGIN_INFO` have been stable for 2s. The cookies are normalized onto `.youtube.com` and applied through `youtubeAccountProvider`; the window and profile are cleared with `WebviewWindow.clearAll()` before and after the flow.
- **Linux & Android TV device link (`isAndroidTv`, or `isLinux` fallback)**: `DeviceLinkQrPanel` ([device_link_qr_panel.dart](../lib/presentation/features/settings/device_link_qr_panel.dart)) starts an ephemeral LAN HTTP server (`DeviceLinkServer`, skipping virtual/tunnel network interfaces when selecting the LAN IPv4) and renders a QR offer (`sonora-link:1:<ip>:<port>:<keyBase64Url>`, 3-minute TTL) alongside a 6-digit HMAC-SHA256 SAS confirmation code (`DeviceLinkOffer` in [device_link.dart](../lib/data/services/device_link.dart)). On a signed-in Android phone, `DeviceLinkScannerScreen` ([device_link_scanner_screen.dart](../lib/presentation/features/settings/device_link_scanner_screen.dart)) scans the QR, seals cookies + cached `AccountInfo` with 256-bit AES-GCM (`DeviceLinkCrypto`), and POSTs the payload to `/session`. Both Sign-in and Link Device CTAs are disabled while `isOfflineProvider` is true.

### 22.4 Shell entry points & Account Details UI

Shared widgets live in [youtube_account_button.dart](../lib/presentation/shared/widgets/youtube_account_button.dart) (with the dedicated TV dialog in [tv_youtube_account_dialog.dart](../lib/presentation/features/tv/widgets/tv_youtube_account_dialog.dart)):

- **Mobile (`MobileSharedTopBar` / `HomeFeedLayout`)**: `YoutubeAccountIconButton` is the **single** right-hand AppBar action, opening the unified Profile & Settings Hub (`YoutubeAccountSheet`) for both signed-in and guest users.
- **Tablet (`TabletShell`)**: `YoutubeAccountRailButton` sits as the single unified Profile & Settings button at the bottom of the `NavigationRail`.
- **Wide (`WideShell`)**: Uses `YoutubeAccountRailButton` when collapsed (`72px`) and a unified Profile & Settings footer card (`YoutubeAccountAvatar`, name/Guest, `profileAndSettings` subtitle, settings icon) when expanded (`240px`).
- **Android TV (`TvShell`)**: Unified Profile & Settings footer `_TvNavItem` (avatar when collapsed; name/Guest, `profileAndSettings` subtitle, and settings icon when expanded) opening the D-pad navigable `TvYoutubeAccountDialog` (profile or guest card with QR sign-in, Settings entry, and sign-out when signed in).
- **Settings (`_AccountSection`)**: Shares `YoutubeAccountAvatar` and `confirmYoutubeSignOut` (which clears Android WebView cookies and the Linux WebKitGTK profile). Signed-out routing is `isAndroid && !isTv` → `YoutubeLoginWebView`, `isLinux && !isTv` → `YoutubeLoginLinuxDialog` with a secondary "Link a device" QR tile, `isTv` → QR only.

### 22.5 Personal YT Music Library & Remote Sync

- **Screen & Feed ([`YtmLibraryScreen`](../lib/presentation/features/ytm_library/ytm_library_screen.dart), [`YtmLibraryFeedNotifier`](../lib/presentation/features/ytm_library/providers/ytm_library_provider.dart))**: Across phone, tablet, desktop, and Android TV, `/ytmusic` redirects to `/library?source=ytmusic`. Non-TV embeds `YtmLibraryScreen(embedded: true)` inside `LibraryScreen`, while Android TV embeds `TvYtmLibraryScreen(embedded: true)` inside `TvLibraryScreen` under `LibrarySource.ytMusic`. Renders `YtmSignedOutView` when signed out and `YtmLibraryBody` (reusing `libraryCollectionGridDelegate`, `LibraryCollectionShimmer`, and shared `AlbumCard` / `PlaylistCard` / `ArtistCard` / `PodcastCard` and entity `*Tile` widgets) when signed in. Category filter chips (`All`, playlists, songs, albums, artists, podcasts) and sort continuations (`selectSort`) preserve active selections across feed invalidations within the same account session.
- **Mutations ([`YtmLibraryNotifier`](../lib/presentation/providers/ytm_library_notifier.dart))**: `ytmLibraryActionsProvider` provides optimistic state with automatic rollback for `rateSong`, `rateCollection` (albums/playlists/podcasts), `setArtistSubscription`, `createPlaylist`, `addVideosToPlaylist`, `removeVideoFromPlaylist`, `renamePlaylist`, and `deletePlaylist`, while invalidating `ytmLibraryFeedProvider`, `playlistProvider` / `playlistVideosProvider` (`LM`/`VLLM` + VL/plain variants), `artistProvider`, `albumProvider`, and `songFullProvider`.
- **Detail, Player & Context Menu Integration**: `DetailActionsBar.ytmControl` (`YtmDetailActionButton`), `YtmPlayerLikeButton` / `YtmPlayerPlaylistButton` (reading `SongFull.likeStatus` when online via `resolveYtmSongLiked`), `Ytm*ContextActions`, and `YtmPlaylistPickerSheet` (add/remove playlist toggle) expose remote sync actions while authenticated and online.

---

## 23. Android TV (10-Foot UI)

Android TV is a **device shell** (`isAndroidTvProvider`, overridden in `main.dart` from `AndroidTv.isAndroidTv`) rather than a width breakpoint. It reuses domain, data, player, Riverpod providers, and `go_router` routes while keeping presentation 100% detached under `lib/presentation/features/tv/`.

- **Shell & Navigation (`TvShell`)**: Left collapsed icon rail that expands on focus into an overlay drawer covering `tvDestinations` (`/`, `/search`, `/library`, excluding `/ask` and `/stats`); `/settings` is a sibling route opened from the unified Profile & Settings footer entry (`TvYoutubeAccountDialog`, matching the other platforms). `/downloads` and `/ytmusic` redirect into `/library?source=...`.
- **Unified TV Library Hub (`TvLibraryScreen`)**: Uses a D-pad source switcher (`Local | YT Music | Downloads`) and lazy `IndexedStack` hosting local TV sections, [`TvYtmLibraryScreen`](../lib/presentation/features/tv/screens/tv_ytm_library_screen.dart)`(embedded: true)`, and [`TvDownloadsScreen`](../lib/presentation/features/tv/screens/tv_downloads_screen.dart)`(embedded: true)` (with 40/60 drill-down into [`TvDownloadCollectionScreen`](../lib/presentation/features/tv/screens/entity/tv_download_collection_screen.dart)).
- **Browser Home & Focus**: Vertical stack of horizontal shelves (Quick Picks, Smart Mixes, playlists, new releases, offline shelves) sized via `tv_metrics.dart` (`TvFocusable` glow/scale). Pressing D-pad Left on the first item of a shelf calls `TvShellFocus.requestSidebar`.
- **Desktop Preview Flag (`FORCE_TV`)**: In non-release builds (`!kReleaseMode`), [`AndroidTv.isAndroidTv`](../lib/core/utils/android_tv.dart) honors `--dart-define=FORCE_TV=true` so the full TV shell can be tested natively on Linux (real database, downloads, and network):
  ```bash
  flutter run -d linux --dart-define=FORCE_TV=true
  ```
  Keyboard mapping: Arrow keys (D-pad), `Enter`/`Space` (Select), hold `Enter`/`Space` ≥400ms (context menu), `Esc` (Back).
- **Now Playing & Lyrics**: Top-right now-playing pill (`TvNowPlayingPill`) and a sidebar entry open a full-bleed Now Playing overlay (not a `/player` route) with synced lyrics and translation support; playback on TV is foreground-only (leaving foreground stops audio) and stays active across the system screensaver.
- **Dialogs & Manifest**: Long-press (Select hold) opens centered D-pad context-menu dialogs; Search uses the system Android TV IME; `AndroidManifest.xml` declares `LEANBACK_LAUNCHER`, `leanback`/`touchscreen` (`required="false"`), and `android:banner` for sideload distribution.

---

## 24. Sonora Ask

Sonora Ask provides an integrated, music-scoped conversational hub at `/ask` alongside assisted playlist matching, track curiosity insights, lyrics translation, and Wrapped storytelling.

- **Proxy & BYOK Transport ([`DeepSeekHttpDatasource`](../lib/data/datasources/ai/deepseek_http_datasource.dart))**:
  - **Managed Cloudflare Proxy (`workers/ask-proxy/`)**: Default mode using `kAskProxyBaseUrl`. Accepts the closed `AskActionKind` set (`chat`, `mix_intent`, `search_intent`, `track_insights`, `lyrics_translate`, `wrapped`, `spotify_match`, `pulse_drop`), attaches authoritative server-side prompts (`prompts.ts`), enforces per-device (`30/day`), per-IP (`90/day`), global (`10,000/day`), and weekly Pulse Drop (`3/week`) limits via Workers KV (`QUOTA_KV`), and authenticates to DeepSeek (`deepseek-flash`) with a Cloudflare Secrets Store binding (`DEEPSEEK_API_KEY`). Multi-round tool calls and batched Spotify chunks sharing a `turnId` consume a single daily credit.
  - **Quota Sync (`AskQuotaNotifier.refresh`)**: Both `AskScreen` and Settings → Ask trigger `GET /v1/quota` on open (when online and in proxy mode) so the credit badge reflects server usage immediately after restart.
  - **Thinking Mode + Web Search + Client Tools**: Both the BYOK client path and the Cloudflare Worker enable DeepSeek thinking mode (`reasoning_effort: 'low'`, omitting custom `temperature`) and preserve `reasoning_content` across tool-call sub-turns whenever `deepseek_web_search` is combined with client tools.
  - **Personal BYOK Mode**: Setting `Settings.deepseekApiKey` switches `AskBackendMode` to `byok`, calling `https://api.deepseek.com/chat/completions` directly with unlimited device credits.
- **Function Calling & Grounding ([`AskAgentUseCase`](../lib/domain/usecases/ai/ask_agent_use_case.dart), [`AskToolExecutor`](../lib/domain/usecases/ai/ask_tool_executor.dart))**:
  - Exposes **18 verified tools**: 17 read/emit tools — Drift library (`get_taste_profile`, `get_listening_history`, `search_local_library`, `get_local_playlist_tracks`, `get_now_playing`), YouTube Music (`search_catalog`, `get_artist_info`, `get_song_related`, `get_album_or_playlist`, `get_charts_or_moods`, `get_song_lyrics`), and rich attachment emitters (`propose_mix`, `attach_artists`, `attach_tracks`, `attach_albums`, `attach_playlists`, `attach_podcasts_or_episodes`) — plus `propose_playlist_write` (Safe Write) and opt-in server-side `deepseek_web_search`.
  - Read-only tool calls within a round execute concurrently in batches of up to 4 (preserving result order and enforcing an iterative proposal wrap-up when approaching round budgets).
  - `Settings.askUseTasteContext` strictly gates `get_taste_profile`, `get_listening_history`, `search_local_library`, `get_local_playlist_tracks`, and background Pulse Drop evaluation.
  - Chat system instructions enforce music/audio scope, ban fabricating catalog IDs/URLs, preserve Safe Write semantics, and keep responses conversational under the Sonora Ask persona.
- **Native Catalog Widgets & Safe Write Policy ([`ApplyAskPlaylistWriteUseCase`](../lib/domain/usecases/ai/apply_ask_playlist_write_use_case.dart))**:
  - Rich cards (`AskMixAttachment`, `AskPlaylistWriteProposal`, `AskArtistsAttachment`, `AskTracksAttachment`, `AskAlbumsAttachment`, `AskPlaylistsAttachment`, `AskPodcastsAttachment`, `AskEpisodesAttachment`) are persisted inside `ask_messages.attachmentsJson` and render the app's native catalog widgets (`SongTile`, `ArtistCard`, `AlbumCard`, `PlaylistCard`, `PodcastTile`, `EpisodeTile`) so context menus and detail navigation work seamlessly.
  - No Drift playlist or library table is mutated until the user taps **Confirm & save** / **Save playlist** (or **Discard**). Before saving an unsaved mix or pending proposal, users can remove individual unwanted tracks directly from the card, and persisted playlist entries preserve `track.isVideo`.
- **Hub UI, Cancellation, Follow-ups & Entry Points ([`AskScreen`](../lib/presentation/features/ask/ask_screen.dart), [`openAskFromContextMenu`](../lib/presentation/shared/widgets/context_menu/context_menu_presenter.dart))**:
  - Adaptive layouts across mobile, tablet, and desktop (guided quick actions, parametric `Expand Playlist` and `Tailored Mix` overlays, conversation drawer/rail with confirmation before clearing history, Pulse Drops strip/utility rail, web-search toggle, credit badge, [`AskIcon`](../lib/presentation/shared/widgets/ask_icon.dart) brand mark). Android TV (`TvShell`) hides Ask (`tvDestinations` excludes `/ask`).
  - Displays live localized `AskProgressPhase` status while generating. Stopping a turn (`AskCancelledException`, Stop button or Esc on desktop) removes the discarded user message, restores the prompt in the composer and drops a conversation created by that turn. Non-duplicating **Retry** on transient failures, in-place **Regenerate** of the last reply, copy-answer, and contextual `AskFollowUpChips` after assistant turns.
  - Contextual Ask entry points launch a fresh `/ask?prompt=...` conversation from Search (`SearchOpenAskButton`), Song (`Ask Sonora for similar`), Artist (`Ask Sonora for similar`), and Local Playlist (`Expand with Ask`) context menus (disabled when offline, hidden on Android TV).
  - Assistant responses render via `gpt_markdown` (`SelectionArea` + `GptMarkdown`, `isStreaming: false`, `useDollarSignsForLatex: false`, theme-matched `GptMarkdownStyleSheet`, `http`/`https` link validation via `url_launcher`) as plain text in a centered reading column (760 max) with rich cards below; only the user turn uses a tinted chat bubble.
- **Proactive Pulse Drops, Background Execution & Cloudflare Stack ([`EvaluateProactiveDropsUseCase`](../lib/domain/usecases/ai/evaluate_proactive_drops_use_case.dart), [`AskBackgroundWorker`](../lib/data/services/ask_background_worker.dart), [`AskNotificationService`](../lib/presentation/providers/ask_notification_service.dart))**:
  - **Prioritized Triggers**: Evaluates signals in priority order — `new_release` (round-robin batch of 5 followed/liked artists via `MusicRepository.getArtist`, with silent baseline seeding on first check via `AskPulseStateStore`), `new_podcast_episode` (round-robin batch of 4 liked podcasts), `comeback_mix` (after ≥ 5 days away), `weekly_recap` (Fri ≥ 15:00 / Sun ≥ 16:00 with ≥ 5 weekly plays), `editorial_pulse` (synced from Cloudflare Cron KV), `forgotten_favorites`, `heavy_rotation`, and `taste_discovery` — deduplicating against `getRecentDrops()` (including dismissed drops) and respecting a 48h cooldown (remotely tunable via KV).
  - **Cloudflare Edge Stack (`workers/ask-proxy/`)**:
    - **AI Gateway (`sonora-ask-gateway`)**: Observes and rate-limits both DeepSeek (`chat` / tools / insights) and Workers AI traffic with per-action `cf-aig-metadata`.
    - **Workers AI (`@cf/meta/llama-3.3-70b-instruct-fp8-fast`)**: Generates `pulse_drop` JSON payloads (with automatic fallback to DeepSeek on error) and runs on Mon/Fri `06:00 UTC` Cron Triggers (`scheduled()`) to publish seasonal `pulse:editorial:<locale>` sparks into `QUOTA_KV`.
    - **KV Remote Config (`GET /v1/pulse/config`)**: Serves kill-switch (`enabled`), `cooldownHours`, `quietHoursStart`/`End`, `enabledTriggers`, `weeklyRemaining` (`WEEKLY_DROPS_LIMIT = 3`), and `editorialPulse`.
  - **Android `workmanager` & Linux Tray**: On Android (non-TV), `AskBackgroundScheduler` registers a 12h periodic `WorkManager` job (`connected` + `requiresBatteryNotLow`) that executes in a headless isolate (with Drift WAL + `busy_timeout=5000`) even when Sonora has been closed for days; on Linux, an in-process 6h `Timer.periodic` evaluates drops while living in `LinuxTrayService`.
  - **Quiet Hours & Cold-Start Routing**: Drops evaluated during quiet hours (`22:00–09:00` default) defer to `09:30` local time on Android via `zonedSchedule` (`AndroidScheduleMode.inexactAllowWhileIdle`) and stay in-app on Linux. `main.dart` inspects `getNotificationAppLaunchDetails()` so tapping a notification from a killed state routes straight to `/ask?dropId=...`.

### 24.1 Ask Turn Call Flow & Component Interaction

The diagram below traces a single Sonora Ask turn from any UI entry point through the agent loop, tool execution, LLM transport, persistence, and Safe Write confirmation:

```text
Entry points (SearchOpenAskButton, openAskFromContextMenu, AskGuidedActions,
              AskDropsSection, AskFollowUpChips, AskComposer)
  │
  ▼  (/ask?prompt=... starts a fresh chat via _consumeInitialArgs)
AskScreen
  │  sendMessage(text, locale) / retryLastFailed(locale)
  ▼
AskChatNotifier  ──────────────────────────────────────────────────────┐
  │ 1. Preflight (isOfflineProvider, askCapabilitiesProvider)          │
  │ 2. Upsert conversation & user AskChatMessage                       │
  │    ──► AskStorageRepository (Drift: ask_conversations/ask_messages)│
  │ 3. Build AskToolExecutor (LibraryRepo, MusicRepo,                  │
  │    askUseTasteContext, playerStateProvider snapshot)               │
  │                                                                    │
  ▼  execute(userMessage, executor, history, onProgress, isCancelled)  │
AskAgentUseCase  (1 shared turnId per user turn)                       │
  │                                                                    │
  ├──► LlmChatRepository (DeepSeekLlmRepositoryImpl)                   │
  │      │  onQuotaUpdated ──► AskQuotaNotifier                        │
  │      ▼                                                             │
  │    DeepSeekHttpDatasource                                          │
  │      ├── Proxy mode ─► workers/ask-proxy (/v1/ask, QUOTA_KV,       │
  │      │                 prompts.ts, 1 credit/turnId) ─► AI Gateway  │
  │      │                 (sonora-ask-gateway) ─► DeepSeek            │
  │      └── BYOK mode  ─► Direct DeepSeek API (thinking + reasoning   │
  │                        forwarding when web search + tools combine) │
  │                                                                    │
  │◄── toolCalls[] (loop until final answer / wrap-up / Stop cancel)   │
  │      │                                                             │
  │      ▼  read-only tools batched (<=4 concurrent);                  │
  │         emitters & Safe Write proposals sequential                 │
  │    AskToolExecutor                                                 │
  │      ├── Drift (LibraryRepository, gated by askUseTasteContext)    │
  │      └── YTM catalog (MusicRepository)                             │
  │                                                                    │
  ▼  AskAgentResult (assistantText, attachments[], sources[], tools[])  │
AskChatNotifier ◄──────────────────────────────────────────────────────┘
  │
  ├── Success ─► Insert assistant AskChatMessage ──► AskStorageRepository
  │                │
  │                ▼  askMessagesProvider(convId) stream
  │              AskScreen renders GptMarkdown + native catalog cards
  │                │  (SongTile, ArtistCard, AlbumCard, PlaylistCard, …)
  │                ├── Optional pre-save track trim ─► removeTrackFromAttachment
  │                └── User taps Confirm & save ─────► ApplyAskPlaylistWriteUseCase
  │                                                      └─► LibraryRepository (Drift)
  │
  ├── Cancelled (Stop) ─► AskCancelledException ─► stop turn, keep user message
  │
  └── Error ─► set errorKind + retryPrompt ─► _reportErrorBanner
                 └─► actionFeedbackProvider ─► ActionFeedbackListener ─► FeedbackToast
                       (Retry -> retryLastFailed without duplicating user message,
                        Open settings -> /settings?section=ai,
                        Close -> clearError)
```

---

## 25. Licensing

Sonora is distributed under **GPL-3.0-only** (`LICENSE`). The copyleft requirement comes from the dependency graph, not from a preference:

- **`dart_ytmusic_api`** (git dependency) is **GPL-3.0**; every distributed build links it, so the combined work must be GPL-3-compatible.
- **Linux** links/loads **libmpv** (`mpv`, GPL-2.0-or-later) through `just_audio_media_kit` → `media_kit`; the `.deb`/`.rpm` declare `libmpv2` / `mpv-libs` instead of bundling it.
- **Android** has no GPL native code: `just_audio` uses Media3/ExoPlayer (Apache-2.0) and no `libmpv.so` is packaged.

All other dependencies are MIT, BSD, Apache-2.0, MPL-2.0 (`dbus`, `nm`) or Unlicense (`just_audio_media_kit`); none is GPL-2.0-only, AGPL, non-commercial or 4-clause BSD. Apache-2.0 is compatible with GPLv3 but not GPLv2, which is another reason the project stays on v3.

**Release obligations**

- Ship `LICENSE` with every artifact: it is an asset (`pubspec.yaml`), registered in `LicenseRegistry` from `main.dart` so it appears in Settings → Info → Licenses, copied into the Linux bundle and published with the GitHub release, and installed as `/usr/share/doc/sonora/copyright` by `packaging/linux/build-packages.sh`.
- Keep the source available (public repository) and link it from the About section (`kGitHubRepoUrl`).
- Preserve third-party notices: Flutter generates `NOTICES` from package licenses. Apache-2.0 / MIT / BSD components (`Media3`, `dio`, `cryptography`, `app_links`, `shelf_router`, `gpt_markdown`, …) and the proprietary Google ML Kit binary behind `mobile_scanner` must stay attributed.

Releases published before the relicensing remain MIT for their recipients; GPL-3 applies from the first release that carries this `LICENSE`.

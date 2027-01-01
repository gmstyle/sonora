# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/),
and this project adheres to [Conventional Commits](https://www.conventionalcommits.org/).

## [2.1.8+93] - 2027-01-01

### Features

- **linux**: Animate six-bar tray icon during playback

### Bug Fixes

- **ytm**: Use artist subscription channelId for Official Artist Channels
- **player**: Avoid stacking duplicate full player routes

## [2.1.7+92] - 2026-12-26

### Features

- **tv**: Unify Android TV Profile & Settings hub
- **tv**: Unify Android TV Library hub and document FORCE_TV
- **tv**: Redesign Android TV Downloads and add FORCE_TV preview flag
- **downloads**: Unify Downloads hub with Library UX and refine Android Auto
- **stats**: Migrate statistics and pulse drops to play_events with period filters
- **wrapped**: Make Sonora Wrapped seasonal and annual with play_events

### Bug Fixes

- **downloads**: Prevent disposed ref in group menu, gate offline retries, and decouple TV imports
- **downloads**: Include artist in album folders and UI, prune empty dirs

## [2.1.6+91] - 2026-12-20

### Features

- **player**: Redesign mobile/tablet player actions and simplify mini player
- **ui**: Reorganize song context menu with quick actions and compact YTM card
- **ytm**: Add playlist editing, track reordering, and history removal
- **search,artist,album**: Adopt tier 2 top result, artist sections and album metadata
- **home**: Integrate Explore hub Trending shelf and 4-zone Home layout
- **player**: Add watch queue radio tuner chips for touch and TV
- **search**: Add rich search suggestions and Option A typeahead layout
- **credits**: Show song credits sheet from song and now-playing context menus

### Bug Fixes

- **tv,search,album**: Complete tier 2 TV browse screens, unplayable top result guard, and album header separator
- **entity**: Keep back navigation on loading and error states
- **player**: Classify music videos from track type instead of hardcoded isVideo flags

## [2.1.5+90] - 2026-12-12

### Features

- **library**: Show all local library tabs on one level without More overflow menu
- **navigation**: Promote Stats to top-level, unify Library sources, and consolidate Profile Hub
- **history**: Add selective removal, pagination, range clear, and full search
- **player**: Refine vinyl tonearm geometry and play/pause animation
- **settings**: Integrate settings into shell with shared mobile top bar

### Bug Fixes

- **l10n**: Avoid duplicate accountGuest key by using profileGuestLabel
- **player**: Bound playback URL cache, use async cache I/O, rollback failed likes, and harden release CI
- **security**: Sign proxy URLs, encrypt YouTube session, and fix cache races
- **ask**: Sanitize pulse drop text and keep discursive replies conversational

## [2.1.4+89] - 2026-12-07

### Features

- **playlists**: Add suggested songs section and clarify YTM library labels

### Bug Fixes

- **ask**: Retry background drop check on failure
- **playlists**: Harden suggestions refresh fallback, initial shimmer, and widget key updates
- **ytm**: Clarify labels
- **ytm**: Normalize playlist IDs in isOnEntityPage so deleting pops detail

## [2.1.3+88] - 2026-12-05

### Features

- **login**: Sign in to YouTube Music directly on Linux

### Bug Fixes

- **ytm**: Guard library feed refresh on provider existence and update dart_ytmusic_api lock
- **ytm**: Harden playlist CRUD, optimistic creation refresh, and picker layout
- **login**: Align Linux and Android sign-in flows and add Linux method chooser
- **tv**: Preserve update dialog focus and cache TV detection on boot

## [2.1.2+87] - 2026-12-02

### Bug Fixes

- **android-auto**: Keep YTM drawables from release resource shrinking

## [2.1.1+86] - 2026-12-01

### Features

- **android-auto**: Integrate YouTube Music library and quick actions
- **player**: Add YT Music like button to mini player when signed in

### Bug Fixes

- **player**: Prime SABR streams with 403 fallback, prevent Linux load deadlock, and fix tray menu UAF

## [2.1.0+85] - 2026-11-29

### Features

- **ask**: Use the Sonora Ask mark instead of the Lucide sparkles icon
- **ui**: Align playlist and podcast headers on clean surface canvas
- **ytmusic**: Add YTM detail actions, card menu buttons, and library UI controls
- **ui**: Move cover entity headers onto clean surface canvas
- **ytmusic**: Add YouTube Music personal library section and remote sync actions
- **linux**: Refactor system tray menu with localized DBusMenu controls
- **ui**: Redesign entity headers, DetailActionsBar, and shimmer skeletons

### Bug Fixes

- **ytm**: Unify library grids, add right-click menus, and fix player like/menu sync
- **player**: Dismiss full player overlay on context menu navigation
- **player**: Soften neighbor cover scrim and hug YTM/like buttons left
- **ytmusic**: Preserve category chips on filter selection and invalidate VL/plain playlist IDs
- **library**: Pop nested detail route immediately on custom playlist deletion
- **ask**: Own save-mix dialog controller lifecycle inside StatefulWidget

## [2.0.5+84] - 2026-11-27

### Features

- **home**: Convert home header to SliverAppBar and unify background
- **streams**: Integrate SABR proxy streaming, BotGuard PO tokens, and hidden WebView/CDP runner

### Bug Fixes

- **streams**: Harden SABR proxy seek/promotion, 403 fallback, Cast, CLI, and Linux shutdown

## [2.0.4+83] - 2026-11-25

### Bug Fixes

- **linux**: Guard getNotificationAppLaunchDetails on Android

## [2.0.4+82] - 2026-11-25

### Features

- **android-auto**: Modularize browse tree and add Hybrid Ask voice search
- **player**: Add adaptive AA controls, speed support, and headless coordinator
- **android-auto**: Update manifest, Sonora Pulse drawables, and l10n
- **ask**: Add proactive background drops with WorkManager and Cloudflare stack

### Bug Fixes

- **android-auto**: Align contextual playback indices, search dispatch, and mappers
- **player**: Track network offline state, reset speed on music, and clear stale errors
- **player**: Remove nested scroll in insights panel and pad bottom

## [2.0.3+81] - 2026-11-22

### Features

- **android**: Rebuild launcher icon and TV banner from brand SVGs
- **ask**: Refine chat layout, stop restore, and reply actions
- **ask**: Polish Ask Hub, contextual entry points, pre-save editing, and shared error banner
- **ask**: Parallel tools, live progress, stop/retry, follow-ups, and parametric sheets
- **ask**: Native catalog widgets, proposal wrap-up, and web-search thinking mode
- **ask**: Informal music-companion tone and new welcome copy
- **ask**: Refactor Ask to dedicated hub backed by DeepSeek proxy
- **update**: Add native Linux .deb/.rpm in-app updater

### Bug Fixes

- **entity**: Keep the last row above the system bar on tablet and wide
- **shell**: Reserve the full mobile dock above page content
- **ask**: Merge track metadata instead of overwriting on re-registration
- **ask**: Carry artwork and metadata into now-playing track cards
- **player**: Use uniform tinted background and refine glass app bar
- **wrapped**: Render fullscreen story card with theme surfaces
- **tv**: Resolve full artist songs list and shuffleId on TvArtistScreen

## [2.0.1+79] - 2026-11-20

### Bug Fixes

- **settings**: Prevent double keyboard inset in YouTube login WebView
- **home**: Avoid duplicate New releases shelf when home feed includes one
- **downloads**: Sort download collection groups by selected sort order

## [2.0.0+78] - 2026-11-19

### Features

- **player**: Integrate lyrics translate pill at bottom and hide when unavailable
- **player**: Refine tablet/wide context columns and scroll hint
- **tv**: Enrich TV home with Quick Picks, Smart Mixes, playlists, new releases, and offline shelves
- **tv**: Replace bottom dock with top-right pill and sidebar now-playing entry
- **account**: Surface YouTube Music account across shells and fix TV QR sign-in
- **tv**: Expose YouTube account category in TV Settings
- **tv**: Complete standalone 10-foot redesign and D-pad focus
- **tv**: Treat ATV as Material TV browser product
- **tv**: Align leanback UI to JetFit anatomy and fix D-pad focus
- **tv**: Ship detached leanback screens and D-pad polish
- **tv**: Add TvShell as a device shell over shared routes
- **tv**: Keep Leanback launch scaffolding without TV UI
- **account**: Add YouTube Music sign-in and LAN session handoff

### Bug Fixes

- **tv**: Add dedicated 10-foot shimmer skeletons across TV screens
- Resolve flutter analyze warnings in settings and resolveLeadTrack test
- **player**: Harden cookieless stream handling and YouTube session HTTP client
- **auth**: Harden YouTube SSO login, cookie lifecycle, and device link
- Isolate cookieless stream clients and enable TVHTML5 SAPISIDHASH fallback
- **player**: Resume playback when advancing past unplayable track
- **settings**: Align wide/tablet layout widths, paddings, and back buttons
- **theme**: Derive secondary color roles and TV playlist gradient from BrandAccent
- **player**: Skip unplayable lead track when starting album or playlist
- **player**: Prevent RenderFlex overflow in narrow PlayerControls
- **player**: Unify full player background and integrate lyrics surface
- **tv**: Update focus tests for pill, fix pill overflow, and allow refocusing sticky error toast
- **tv**: Restore previous focus after dismissing sticky feedback toast
- **tv**: Keep playback during screensaver, confirm on exit, and allow dismissing error banners
- **tv**: Align search and library posters with home shelf cards
- **tv**: Match entity/search catalog data and dismiss sticky toasts with D-pad
- **tv**: Resolve focus traps in Downloads and Library screens
- **account**: Avoid Android TV provider on the phone/Linux Settings branch
- **player**: Clear stuck mini-player loading after restore race

## [1.9.1+77] - 2026-11-14

### Features

- **theme**: Let people choose the brand accent
- **player**: Let people choose the cover stage
- **player**: Show artist and explicit mark on the neighbor covers
- **player**: Show the track title on the neighbor covers
- **player**: Draw vinyl artwork as a record with a tonearm
- **entity**: Open the parent page from the header credit

### Bug Fixes

- **ci**: Run the Android release on JDK 21
- **android**: Meet Flutter's Gradle and AGP minimums
- Clear the remaining analyzer findings
- **player**: Match the full-player thumb to the mini cover
- **linux**: Ship a symbolic tray glyph instead of the full logo
- **linux**: Restore the window after the tray hides it
- **home**: Size the mix row and hold the resume column

## [1.9.0+76] - 2026-11-10

### Features

- **player**: Split the compact player in landscape
- **player**: Keep lyric contrast off the cover art
- **settings**: Split tablet and wide Settings into a document layout
- **library**: Keep the wide library on two columns
- **search**: Show library matches on the search page
- **player**: Give the wide now-playing columns one height
- **player**: Enlarge synced lyrics and highlight the current line
- **ui**: Stack entity pages in one full-width column
- **ui**: Share one banner header across entity pages
- **artist**: Reorganize the wide artist page around the song list
- **home**: Pin mood chips and replace the feed when one is selected
- **player**: Collapse the now-playing disc into a pinned glass bar
- **player**: Slide queue and curiosities in as surface cards
- **ui**: Float the mobile mini player and nest moment mix in Your mixes
- **player**: Align the tablet now-playing page with wide
- **player**: Rebuild the wide now-playing page around the disc
- **ui**: Align tablet layouts with feed, facet, entity, and document families
- **ui**: Apply wide layout families across feed, facet, entity, and document
- **ui**: Apply Sonora Pulse theme and full-width mini player

### Bug Fixes

- **ci**: Install GTK, X11, and Xi before the cnativeapi host build
- **player**: Keep the shelf like against the title
- **search**: Store each recent query only once
- **ytmusic**: Apply the saved content language at startup
- **ui**: Tint like with brand cyan and align selection controls
- **ui**: Align mobile layouts with shell and Pulse filled contrast
- **library**: Leave playlist detail and refresh home after delete

## [1.8.14+75] - 2026-10-26

### Features

- **player**: Keep screen awake on Android while lyrics are open

### Bug Fixes

- **home**: Avoid double keyboard resize under Moment Mix
- **android**: Declare Sonora as an audio music app

## [1.8.13+74] - 2026-10-24

### Features

- **ai**: Add Ask intro wizard and Settings deep link
- **ai**: Add player curiosities and lyrics translation
- **ai**: Name moment mixes from LLM title field
- **ai**: Preview moment mix and save as local playlist
- **ai**: Add Gemini BYOK cloud Ask beside on-device Qwen
- **library**: Minimize playlist import to shared dock progress banner
- **library**: Richer Spotify import progress with Ask assist cue
- **library**: Review ambiguous Spotify→YTM import matches
- **search**: Add on-device Ask natural-language search

### Bug Fixes

- **player**: Surface YouTube rate limits and keep error toasts sticky
- **player**: Cool down YouTube 429s and share the YTM session
- **ai**: Stop Gemini Mix JSON truncation from Flash thinking
- **ai**: Switch Ask to dynamic INT4 and cache the inference model
- **library**: Remove swipe-to-unlike from list tabs

## [1.8.12+73] - 2026-10-11

### Features

- **wrapped**: Surface the listening recap from Home
- **share**: Polish deeplink share UX and Android ingress
- **share**: Open shared content via sonora:// deep links

### Bug Fixes

- **android**: Let app_links own sonora:// without GoRouter double-nav

## [1.8.11+72] - 2026-10-01

### Features

- **artist**: Share the show-all grid across albums, singles, and videos
- **artist**: Add show-all pages for albums and singles

## [1.8.10+71] - 2026-09-28

### Bug Fixes

- **player**: Keep Linux queue index aligned during look-ahead

## [1.8.9+70] - 2026-09-26

### Bug Fixes

- **downloads**: Keep album and playlist tracks in source order
- **library**: Block liking and playlist adds for unplayable tracks

## [1.8.8+69] - 2026-09-23

### Features

- Dim and skip unplayable album and playlist tracks

## [1.8.7+68] - 2026-09-22

### Bug Fixes

- **downloads**: Capture context-menu song download before sheet close
- **downloads**: Keep context-menu collection downloads after sheet close

## [1.8.6+67] - 2026-09-20

### Features

- **library**: Confirm before linked playlist sync
- **ui**: Unify detail affinity icons and download states
- **ui**: Share detail action bar with cap/overflow and hide self-nav
- **library**: Add linked playlist pull-sync with Spotify 12h gate
- **downloads**: Organize completed downloads by collection
- **downloads**: Improve download UX with batch cancel and grouped progress

### Bug Fixes

- **player**: Soft offline transition and single resolveUrl path
- **player**: Honor Settings offline mode for streams and cache
- **cli**: Play completed downloads without Innertube init
- **downloads**: Keep completed files until a re-download succeeds
- **player**: Separate mini seek strip from play controls
- **ui**: Fix detail action bar alignment and More duplicates
- **ui**: Use adaptive ContextMenuSheet for local playlist More
- **player**: Play downloaded tracks from local files on all play paths

## [1.8.5+66] - 2026-09-17

### Bug Fixes

- **library**: Show Go to Artist on imported playlist tracks

## [1.8.4+65] - 2026-09-17

### Features

- **library**: Stabilize import playlist overlay across breakpoints
- **library**: Persist multi-artist credits on imported playlists
- Multi-artist credits from dart_ytmusic_api 1.8.0
- **library**: Import public Spotify playlists

### Bug Fixes

- **library**: Keep the import playlist sheet usable above the keyboard

## [1.8.3+64] - 2026-09-13

### Features

- **player**: Podcast-aware full player UX and landscape fixes
- **ux**: Polish Settings rail, Clear Queue, Cast, shimmer, offline CTA
- **ux**: Pin Explore, trim tablet framing, move Settings off nav
- **ui**: Tighten library, search, and nav chrome

### Bug Fixes

- **player**: Advance Cast queue when a remote track ends
- **player**: Refresh warm stream URL on MediaSession play
- **player**: Follow the standard MediaSession play/pause contract

## [1.8.2+63] - 2026-09-12

### Features

- **player**: Show album, artist, or podcast context in the sidebar now-playing card
- **player**: Replace capsule seek bar with a thin streaming track

### Bug Fixes

- **player**: Let just_audio own local audio session handling
- **player**: Open full player from any mobile mini-player tap

## [1.8.1+62] - 2026-09-05

### Features

- **player**: Split now-playing chrome from mini-player transport

### Bug Fixes

- **player**: Keep restored queue index from jumping back on startup

## [1.8.0+61] - 2026-09-05

### Features

- **player**: Switch playback engine to just_audio

### Bug Fixes

- **settings**: Align backup keys and migrate leftover prefs
- **player**: Cache lookahead with authenticated downloads
- **linux**: Ship window icon and silence ayatana deprecation
- **update**: Ship universal APK with ABI splits for updater bridge
- **player**: Allow Pixel Buds tap after in-app pause
- **player**: Hand off playback to Chromecast without dual audio
- **player**: Do not wipe queue pointer during cold restore
- **android**: Allow loopback HTTP for the local audio proxy
- **player**: Restore queue paused without hanging mini-player
- **player**: Shuffle on track end and unstick mini-player loading
- **download**: Fetch song bytes through youtube_explode, not a raw Dio GET
- **home**: Render song shelves instead of empty hero carousel
- **update**: Pick the APK matching the device ABI
- **player**: Allow earbuds tap-to-resume after MediaSession pause

## [1.7.4+60] - 2026-09-02

### Bug Fixes

- **ui**: Stop shimmer carousel cards overflowing by 10px
- **player**: Allow playNow after pause so artist/album play starts
- **player**: Block spurious resume when earbuds removed while paused
- **linux**: Skip Android Auto notifyChildrenChanged on non-Android platforms
- **mixes**: Deduplicate most played and forgotten favorites queries
- **aa**: Show now-playing on cold start without browse tap
- **aa**: Keep MediaSession alive across transient empty playlists
- **home**: Fill-width liked albums grid on wide and sync library data

## [1.7.2+58] - 2026-08-22

### Features

- **release**: Generate changelog notes and show them before update
- **home**: Refresh UI with themed zones and editorial-only chip reload

### Bug Fixes

- **library**: Replace hardcoded tab indices with LibraryTab enum
- **android-auto**: Map podcast, episode, and artist YT home shelves

## [1.7.0] - 2026-08-21

### Features

- **explore**: add Charts, Moods, and New Releases UI
- **ytmusic**: wire search, podcasts, users, and v1.7 library APIs
- **ytmusic**: wire v1.6 APIs, native radio, and new releases feed
- **player**: add Charts/Moods to Android Auto Explore and fix mobile action overflow
- **player**: add desktop scroll arrows to related content carousels
- **player/artist**: add related panel and artist videos show-all
- **podcast**: align episodes with library, player, stats, and Android Auto
- **settings**: add configurable media cache size with 1 GB default
- **cache**: store adaptive video as a dual-file pair without FFmpeg
- **cache**: remux adaptive video with FFmpeg Kit on Android and Linux

### Bug Fixes

- **player**: close full player before opening related browse pages
- **player**: wait for async video seek before finishing queue restore
- **player**: restore video playback via HLS when muxed streams are gone

### Other Changes

- **android**: upgrade Gradle/AGP/Kotlin and drop unmaintained plugins

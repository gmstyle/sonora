import 'dart:async';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sonora/domain/models/library_models.dart';
import 'package:sonora/domain/repositories/music_repository.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/presentation/features/artist/providers/artist_provider.dart';
import 'package:sonora/presentation/features/playlist/providers/playlist_provider.dart';
import 'package:sonora/presentation/features/ytm_library/ytm_library_screen.dart';
import 'package:sonora/presentation/providers/android_tv_provider.dart';
import 'package:sonora/presentation/providers/connectivity_provider.dart';
import 'package:sonora/presentation/providers/download_provider.dart';
import 'package:sonora/presentation/providers/library_notifier.dart';
import 'package:sonora/presentation/providers/music_repository_provider.dart';
import 'package:sonora/presentation/providers/player_provider.dart';
import 'package:sonora/presentation/providers/settings_provider.dart';
import 'package:sonora/presentation/providers/youtube_account_provider.dart';
import 'package:sonora/presentation/shared/widgets/album_tile.dart';
import 'package:sonora/presentation/shared/widgets/artist_tile.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/action_tiles.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/album_context_menu.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/context_menu_presenter.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/playlist_context_menu.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/podcast_context_menu.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/song_context_menu.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/song_full_provider.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/ytm_context_actions.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/ytm_playlist_picker_sheet.dart';
import 'package:sonora/presentation/shared/widgets/context_menu_sheet.dart';
import 'package:sonora/presentation/shared/widgets/detail_actions_bar.dart';
import 'package:sonora/presentation/shared/widgets/episode_tile.dart';
import 'package:sonora/presentation/shared/widgets/playlist_card.dart';
import 'package:sonora/presentation/shared/widgets/playlist_tile.dart';
import 'package:sonora/presentation/shared/widgets/podcast_card.dart';
import 'package:sonora/presentation/shared/widgets/podcast_tile.dart';
import 'package:sonora/presentation/shared/widgets/song_tile.dart';
import 'package:sonora/presentation/shared/widgets/ytm_detail_action_button.dart';
import 'package:sonora/presentation/shared/widgets/ytm_logo_icon.dart';

class _FakeYoutubeAccount extends YoutubeAccountNotifier {
  _FakeYoutubeAccount(this.initialSignedIn);

  final bool initialSignedIn;

  @override
  YoutubeAccountState build() => YoutubeAccountState(signedIn: initialSignedIn);
}

class _FakePlayer extends PlayerNotifier {
  @override
  PlayerState build() => const PlayerState();
}

class _IdleLibraryNotifier extends LibraryNotifier {
  @override
  void build() {}

  @override
  Future<void> updateLikedSongMetadata(
    String videoId, {
    String? artistId,
    String? albumId,
    String? artistsJson,
  }) async {}
}

class _FakeRepo extends Fake implements MusicRepository {
  LibraryPageResult Function(String browseId)? onLibrary;
  final List<String> mutationCalls = [];
  LikeStatus? initialSongLikeStatus;
  List<PlaylistAddTarget> addTargets = const [];
  List<VideoDetailed> playlistVideos = const [];
  Completer<List<PlaylistAddTarget>>? targetsCompleter;
  Completer<void>? addCompleter;
  Completer<PlaylistFull>? playlistCompleter;
  ArtistFull? artistOverride;

  @override
  Future<void> setArtistSubscription(
    String channelId, {
    required bool subscribed,
  }) async {
    mutationCalls.add('sub:$channelId:$subscribed');
  }

  @override
  Future<void> rateSong(String videoId, LikeStatus status) async {
    mutationCalls.add('rateSong:$videoId:${status.name}');
  }

  @override
  Future<ArtistFull> getArtist(String artistId) async =>
      artistOverride ??
      ArtistFull(
        type: 'ARTIST',
        artistId: artistId,
        name: 'Artist',
        thumbnails: const [],
        topSongs: const [],
        topAlbums: const [],
        topSingles: const [],
        topVideos: const [],
        featuredOn: const [],
        similarArtists: const [],
        isSubscribed: false,
      );

  @override
  Future<LibraryPageResult> getLibraryPage({
    String browseId = feMusicLibraryLanding,
    String? params,
    String? continuation,
  }) async {
    return onLibrary?.call(browseId) ?? LibraryPageResult(items: const []);
  }

  @override
  Future<SongFull> getSong(String videoId) async => SongFull(
    type: 'SONG',
    videoId: videoId,
    name: 'Song Title',
    artists: [ArtistBasic(name: 'Artist', artistId: 'UC_1')],
    duration: 180,
    thumbnails: const [],
    formats: const [],
    adaptiveFormats: const [],
    likeStatus: initialSongLikeStatus,
  );

  @override
  Future<List<PlaylistAddTarget>> getAddToPlaylistTargets(
    String videoId,
  ) async {
    final pending = targetsCompleter;
    if (pending != null) {
      return pending.future;
    }
    return addTargets;
  }

  @override
  Future<List<VideoDetailed>> getPlaylistVideos(String playlistId) async =>
      playlistVideos;

  @override
  Future<void> addVideosToYtmPlaylist(
    String playlistId,
    List<String> videoIds,
  ) async {
    mutationCalls.add('add:$playlistId:${videoIds.join(',')}');
    final pending = addCompleter;
    if (pending != null) {
      await pending.future;
    }
  }

  @override
  Future<void> removeVideoFromYtmPlaylist(
    String playlistId, {
    required String setVideoId,
    String? videoId,
  }) async {
    mutationCalls.add('remove:$playlistId:$setVideoId:$videoId');
  }

  @override
  Future<void> deleteYtmPlaylist(String playlistId) async {
    mutationCalls.add('delete:$playlistId');
  }

  @override
  Future<PlaylistFull> getPlaylist(String playlistId, {int limit = 100}) async {
    final pending = playlistCompleter;
    if (pending != null) {
      return pending.future;
    }
    return PlaylistFull(
      type: 'PLAYLIST',
      playlistId: playlistId,
      name: 'My Playlist',
      artists: [ArtistBasic(name: 'Me')],
      videoCount: 0,
      thumbnails: const [],
      isEditable: true,
    );
  }
}

Future<void> _pumpWithApp(
  WidgetTester tester, {
  required Widget home,
  required bool signedIn,
  bool isOffline = false,
  bool settle = true,
  _FakeRepo? repo,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final fakeRepo = repo ?? _FakeRepo();

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        isAndroidTvProvider.overrideWithValue(false),
        isOfflineProvider.overrideWithValue(isOffline),
        youtubeAccountProvider.overrideWith(
          () => _FakeYoutubeAccount(signedIn),
        ),
        musicRepositoryProvider.overrideWithValue(fakeRepo),
        libraryNotifierProvider.overrideWith(_IdleLibraryNotifier.new),
        playerStateProvider.overrideWith(_FakePlayer.new),
        allDownloadsProvider.overrideWith(
          (_) => Stream.value(const <DownloadModel>[]),
        ),
        likedSongProvider.overrideWith((_, _) => Stream.value(null)),
        likedPlaylistProvider.overrideWith((_, _) => Stream.value(null)),
        songFullProvider.overrideWith((ref, id) => fakeRepo.getSong(id)),
        artistProvider.overrideWith((ref, id) => fakeRepo.getArtist(id)),
        playlistProvider.overrideWith((ref, id) => fakeRepo.getPlaylist(id)),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

void main() {
  testWidgets(
    'YtmLibraryScreen shows guest sign-in CTA when signed out and disables it offline',
    (tester) async {
      await _pumpWithApp(
        tester,
        home: const YtmLibraryScreen(),
        signedIn: false,
        isOffline: false,
      );
      expect(find.byKey(const Key('ytm-signin-button')), findsOneWidget);
      var btn = tester.widget<FilledButton>(
        find.byKey(const Key('ytm-signin-button')),
      );
      expect(btn.onPressed, isNotNull);

      await _pumpWithApp(
        tester,
        home: const YtmLibraryScreen(),
        signedIn: false,
        isOffline: true,
      );
      btn = tester.widget<FilledButton>(
        find.byKey(const Key('ytm-signin-button')),
      );
      expect(btn.onPressed, isNull);
    },
  );

  testWidgets(
    'YtmLibraryScreen renders chips and mixed library items when signed in',
    (tester) async {
      final repo = _FakeRepo()
        ..onLibrary = (browseId) {
          if (browseId == feMusicLibraryArtists) {
            return LibraryPageResult(
              chips: [
                LibraryFilterChip(
                  title: 'Artists',
                  browseId: feMusicLibraryLanding,
                  isSelected: true,
                ),
              ],
              items: [
                ArtistDetailed(
                  type: 'ARTIST',
                  artistId: 'UC_dp',
                  name: 'Daft Punk',
                  thumbnails: const [],
                ),
              ],
            );
          }
          return LibraryPageResult(
            chips: [
              LibraryFilterChip(
                title: 'Playlists',
                browseId: feMusicLikedPlaylists,
                isSelected: false,
              ),
              LibraryFilterChip(
                title: 'Artists',
                browseId: feMusicLibraryArtists,
                isSelected: false,
              ),
            ],
            items: [
              PlaylistDetailed(
                type: 'PLAYLIST',
                playlistId: 'PL_1',
                name: 'Liked Mix',
                artists: [ArtistBasic(name: 'YouTube Music')],
                thumbnails: const [],
              ),
              SongDetailed(
                type: 'SONG',
                videoId: 'dQw4w9WgXcQ',
                name: 'Instant Crush',
                artists: [ArtistBasic(name: 'Daft Punk')],
                thumbnails: const [],
              ),
            ],
          );
        };

      await _pumpWithApp(
        tester,
        home: const YtmLibraryScreen(),
        signedIn: true,
        repo: repo,
      );

      expect(find.text('Liked Mix'), findsOneWidget);
      expect(find.text('Instant Crush'), findsOneWidget);
      expect(find.text('Playlists'), findsOneWidget);
      expect(find.text('Artists'), findsOneWidget);

      await tester.tap(find.byIcon(LucideIcons.layoutGrid));
      await tester.pumpAndSettle();
      expect(find.byType(PlaylistCard), findsOneWidget);
      expect(find.byIcon(LucideIcons.ellipsisVertical), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Artists'));
      await tester.pumpAndSettle();
      expect(find.text('Daft Punk'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Playlists'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Artists'), findsOneWidget);
    },
  );

  testWidgets(
    'YT Music library create tile opens the playlist creation dialog',
    (tester) async {
      final repo = _FakeRepo()
        ..onLibrary = (browseId) {
          if (browseId == feMusicLikedPlaylists) {
            return LibraryPageResult(
              items: [
                PlaylistDetailed(
                  type: 'PLAYLIST',
                  playlistId: '',
                  name: 'New playlist',
                  artists: const [],
                  thumbnails: const [],
                ),
                PlaylistDetailed(
                  type: 'PLAYLIST',
                  playlistId: 'PL_1',
                  name: 'Liked Mix',
                  artists: const [],
                  thumbnails: const [],
                ),
              ],
            );
          }
          return LibraryPageResult(
            chips: [
              LibraryFilterChip(
                title: 'Playlists',
                browseId: feMusicLikedPlaylists,
                isSelected: false,
              ),
            ],
            items: const [],
          );
        };

      await _pumpWithApp(
        tester,
        home: const YtmLibraryScreen(),
        signedIn: true,
        repo: repo,
        size: const Size(500, 900),
      );

      await tester.tap(find.widgetWithText(ChoiceChip, 'Playlists'));
      await tester.pumpAndSettle();

      expect(find.text('Liked Mix'), findsOneWidget);
      expect(find.text('New playlist'), findsOneWidget);

      await tester.tap(find.text('New playlist'));
      await tester.pumpAndSettle();

      expect(find.text('New YouTube Music playlist'), findsOneWidget);
    },
  );

  testWidgets(
    'Context menus hide YT Music section when signed out and show/disable it properly',
    (tester) async {
      await _pumpWithApp(
        tester,
        home: const Scaffold(
          body: SongContextMenuSheet(
            videoId: 'dQw4w9WgXcQ',
            title: 'Song',
            artist: 'Artist',
            ytmPlaylistId: 'PL_mine',
            ytmSetVideoId: 'SET_1',
          ),
        ),
        signedIn: false,
      );
      expect(find.text('YouTube Music'), findsNothing);
      expect(find.text('Remove from YT Music playlist'), findsNothing);

      await _pumpWithApp(
        tester,
        home: const Scaffold(
          body: SongContextMenuSheet(
            videoId: 'dQw4w9WgXcQ',
            title: 'Song',
            artist: 'Artist',
            ytmPlaylistId: 'PL_mine',
            ytmSetVideoId: 'SET_1',
          ),
        ),
        signedIn: true,
        size: const Size(390, 1400),
      );
      expect(find.text('YouTube Music'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);
      expect(find.text('Queue'), findsOneWidget);
      expect(find.text('Radio'), findsOneWidget);
      expect(find.text('Download'), findsOneWidget);
      expect(find.text('Like'), findsOneWidget);
      expect(find.text('Playlist'), findsOneWidget);
      expect(find.text('Remove from YT Music playlist'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('YouTube Music')).dy,
        greaterThan(tester.getTopLeft(find.text('Next')).dy),
      );
      expect(
        tester.getTopLeft(find.text('Remove from YT Music playlist')).dy,
        greaterThan(tester.getTopLeft(find.text('YouTube Music')).dy),
      );

      await _pumpWithApp(
        tester,
        home: const Scaffold(
          body: PlaylistContextMenuSheet(
            playlistId: 'PL_mine',
            name: 'Owned Playlist',
            isYtmEditable: true,
          ),
        ),
        signedIn: true,
        isOffline: true,
      );
      expect(find.text('Edit YT Music playlist'), findsOneWidget);
      expect(find.text('Delete YT Music playlist'), findsOneWidget);
      final renameTile = tester.widget<ListTile>(
        find.ancestor(
          of: find.text('Edit YT Music playlist'),
          matching: find.byType(ListTile),
        ),
      );
      expect(renameTile.enabled, isFalse);
    },
  );

  testWidgets(
    'DetailActionsBar YTM button, Player YTM buttons, and editable SongTile controls follow auth and offline state',
    (tester) async {
      final repo = _FakeRepo();

      await _pumpWithApp(
        tester,
        repo: repo,
        signedIn: false,
        home: const Scaffold(
          body: Column(
            children: [
              DetailActionsBar(
                secondary: [],
                onPlay: null,
                playLabel: 'Play',
                onShuffle: null,
                ytmControl: YtmDetailActionButton.artist(artistId: 'UC_1'),
              ),
              YtmPlayerLikeButton(videoId: 'dQw4w9WgXcQ'),
            ],
          ),
        ),
      );
      expect(find.byType(YtmLogoIcon), findsNothing);
      expect(find.byKey(const Key('player-ytm-like-button')), findsNothing);

      await _pumpWithApp(
        tester,
        repo: repo,
        signedIn: true,
        home: Scaffold(
          body: Column(
            children: [
              DetailActionsBar(
                secondary: const [],
                onPlay: () {},
                playLabel: 'Play',
                onShuffle: () {},
                ytmControl: const YtmDetailActionButton.artist(
                  artistId: 'UC_1',
                  initialSubscribed: false,
                ),
              ),
              const YtmPlayerLikeButton(videoId: 'dQw4w9WgXcQ'),
              const SongTile(
                videoId: 'dQw4w9WgXcQ',
                title: 'Editable Track',
                artist: 'Artist',
                ytmPlaylistId: 'PL_mine',
                ytmSetVideoId: 'SET_1',
                showMenuButton: true,
              ),
            ],
          ),
        ),
      );

      expect(find.byType(YtmLogoIcon), findsNWidgets(2));
      expect(find.byKey(const Key('player-ytm-like-button')), findsOneWidget);
      expect(find.byIcon(LucideIcons.trash2), findsOneWidget);
      expect(find.byIcon(LucideIcons.ellipsisVertical), findsOneWidget);

      await tester.tap(find.byType(YtmDetailActionButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('player-ytm-like-button')));
      await tester.pumpAndSettle();
      expect(
        repo.mutationCalls,
        containsAll(['sub:UC_1:true', 'rateSong:dQw4w9WgXcQ:like']),
      );
    },
  );

  testWidgets(
    'OAC artist unsubscribe sends ArtistFull.channelId from detail button and context menu',
    (tester) async {
      final repo = _FakeRepo()
        ..artistOverride = ArtistFull(
          type: 'ARTIST',
          artistId: 'UC_browse_oac',
          channelId: 'UC_channel_oac',
          name: 'OAC Artist',
          thumbnails: const [],
          topSongs: const [],
          topAlbums: const [],
          topSingles: const [],
          topVideos: const [],
          featuredOn: const [],
          similarArtists: const [],
          isSubscribed: true,
        );

      await _pumpWithApp(
        tester,
        repo: repo,
        signedIn: true,
        home: const Scaffold(
          body: YtmDetailActionButton.artist(
            artistId: 'UC_browse_oac',
            channelId: 'UC_channel_oac',
            initialSubscribed: true,
          ),
        ),
      );

      await tester.tap(find.byType(YtmDetailActionButton));
      await tester.pumpAndSettle();
      expect(repo.mutationCalls, ['sub:UC_channel_oac:false']);

      repo.mutationCalls.clear();
      await _pumpWithApp(
        tester,
        repo: repo,
        signedIn: true,
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () {
                showModalBottomSheet<void>(
                  context: context,
                  builder: (_) => const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      YtmArtistContextActions(
                        artistId: 'UC_browse_oac',
                        initialSubscribed: true,
                      ),
                    ],
                  ),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Unsubscribe on YT Music'));
      await tester.pumpAndSettle();
      expect(repo.mutationCalls, ['sub:UC_channel_oac:false']);
    },
  );

  testWidgets(
    'Shared library cards stay clean without overlay buttons, support right-click, tiles expose menu buttons, and YtmLibraryScreen uses libraryCollectionGridDelegate',
    (tester) async {
      await _pumpWithApp(
        tester,
        signedIn: true,
        home: Scaffold(
          body: ListView(
            children: const [
              SizedBox(
                height: 240,
                child: Row(
                  children: [
                    PodcastCard(
                      browseId: 'MPSP_1',
                      name: 'Podcast Show',
                      author: 'Host',
                    ),
                    SizedBox(width: 12),
                    PlaylistCard(localPlaylistId: 42, name: 'Local Mix'),
                  ],
                ),
              ),
              PlaylistTile(
                playlistId: 'PL_1',
                name: 'Playlist Row',
                artist: 'Curator',
                showMenuButton: true,
              ),
              AlbumTile(
                albumId: 'MPRE_1',
                name: 'Album Row',
                artist: 'Artist',
                year: 2024,
                showMenuButton: true,
              ),
              ArtistTile(
                artistId: 'UC_1',
                name: 'Artist Row',
                showMenuButton: true,
              ),
              PodcastTile(
                browseId: 'MPSP_1',
                name: 'Podcast Row',
                showMenuButton: true,
              ),
              EpisodeTile(
                videoId: 'dQw4w9WgXcQ',
                name: 'Episode Row',
                showMenuButton: true,
              ),
            ],
          ),
        ),
      );

      // 5 ellipsis buttons from the 5 list tiles, 0 on the 2 cards above.
      expect(find.byIcon(LucideIcons.ellipsisVertical), findsNWidgets(5));
      expect(find.byIcon(LucideIcons.chevronRight), findsNothing);

      await tester.tap(
        find.text('Podcast Show'),
        buttons: kSecondaryMouseButton,
      );
      await tester.pumpAndSettle();
      expect(find.byType(PodcastContextMenuSheet), findsOneWidget);
      Navigator.of(tester.element(find.byType(PodcastContextMenuSheet))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Album Row'), buttons: kSecondaryMouseButton);
      await tester.pumpAndSettle();
      expect(find.byType(AlbumContextMenuSheet), findsOneWidget);
      Navigator.of(tester.element(find.byType(AlbumContextMenuSheet))).pop();
      await tester.pumpAndSettle();

      final repo = _FakeRepo()
        ..onLibrary = (browseId) {
          if (browseId == feMusicLibraryArtists) {
            return LibraryPageResult(
              chips: [
                LibraryFilterChip(
                  title: 'Artists',
                  browseId: feMusicLibraryLanding,
                  isSelected: true,
                ),
              ],
              items: [
                ArtistDetailed(
                  type: 'ARTIST',
                  artistId: 'UC_dp',
                  name: 'Daft Punk',
                  thumbnails: const [],
                ),
              ],
            );
          }
          return LibraryPageResult(
            chips: [
              LibraryFilterChip(
                title: 'Artists',
                browseId: feMusicLibraryArtists,
                isSelected: false,
              ),
            ],
            items: [
              PlaylistDetailed(
                type: 'PLAYLIST',
                playlistId: 'PL_1',
                name: 'Liked Mix',
                artists: [ArtistBasic(name: 'YouTube Music')],
                thumbnails: const [],
              ),
            ],
          );
        };

      await _pumpWithApp(
        tester,
        home: const YtmLibraryScreen(),
        signedIn: true,
        repo: repo,
        size: const Size(1000, 900),
      );

      await tester.tap(find.byIcon(LucideIcons.layoutGrid));
      await tester.pumpAndSettle();

      var grid = tester.widget<SliverGrid>(find.byType(SliverGrid));
      expect(
        grid.gridDelegate,
        isA<SliverGridDelegateWithMaxCrossAxisExtent>(),
      );
      expect(
        (grid.gridDelegate as SliverGridDelegateWithMaxCrossAxisExtent)
            .maxCrossAxisExtent,
        170,
      );

      await tester.tap(find.text('Artists'));
      await tester.pumpAndSettle();

      grid = tester.widget<SliverGrid>(find.byType(SliverGrid));
      expect(
        grid.gridDelegate,
        isA<SliverGridDelegateWithMaxCrossAxisExtent>(),
      );
      expect(
        (grid.gridDelegate as SliverGridDelegateWithMaxCrossAxisExtent)
            .maxCrossAxisExtent,
        140,
      );
    },
  );

  testWidgets(
    'YtmPlayerLikeButton reads initial SongFull.likeStatus, toggles unlike, and opens toggling playlist picker on right-click',
    (tester) async {
      final repo = _FakeRepo()
        ..initialSongLikeStatus = LikeStatus.like
        ..addTargets = const [
          PlaylistAddTarget(
            playlistId: 'PL_in',
            title: 'Already Added',
            containsVideo: true,
          ),
          PlaylistAddTarget(
            playlistId: 'PL_out',
            title: 'Add Here',
            containsVideo: false,
          ),
        ]
        ..playlistVideos = [
          VideoDetailed(
            type: 'VIDEO',
            videoId: 'dQw4w9WgXcQ',
            name: 'Song Title',
            artists: const [],
            thumbnails: const [],
            setVideoId: 'SET_99',
          ),
        ];

      await _pumpWithApp(
        tester,
        repo: repo,
        signedIn: true,
        home: const Scaffold(body: YtmPlayerLikeButton(videoId: 'dQw4w9WgXcQ')),
      );
      await tester.pumpAndSettle();

      final logoIcon = tester.widget<YtmLogoIcon>(find.byType(YtmLogoIcon));
      expect(logoIcon.filled, isTrue);

      await tester.tap(find.byKey(const Key('player-ytm-like-button')));
      await tester.pumpAndSettle();
      expect(repo.mutationCalls, contains('rateSong:dQw4w9WgXcQ:indifferent'));

      await tester.tap(
        find.byKey(const Key('player-ytm-like-button')),
        buttons: kSecondaryMouseButton,
      );
      await tester.pumpAndSettle();
      expect(find.byType(YtmPlaylistPickerSheet), findsOneWidget);

      await tester.tap(find.text('Already Added'));
      await tester.pumpAndSettle();
      expect(repo.mutationCalls, contains('remove:PL_in:SET_99:dQw4w9WgXcQ'));

      await tester.tap(
        find.byKey(const Key('player-ytm-like-button')),
        buttons: kSecondaryMouseButton,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add Here'));
      await tester.pumpAndSettle();
      expect(repo.mutationCalls, contains('add:PL_out:dQw4w9WgXcQ'));
    },
  );

  testWidgets(
    'presentContextMenu isolates menu ListTileTheme from caller overrides such as SearchWideLayout zero padding',
    (tester) async {
      await _pumpWithApp(
        tester,
        signedIn: true,
        size: const Size(1280, 900),
        home: Scaffold(
          body: ListTileTheme.merge(
            contentPadding: EdgeInsets.zero,
            child: Builder(
              builder: (ctx) => TextButton(
                onPressed: () => presentContextMenu(
                  ctx,
                  ActionTile(
                    icon: LucideIcons.play,
                    label: 'Menu Row',
                    onTap: () {},
                  ),
                ),
                child: const Text('Open Menu'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Menu'));
      await tester.pumpAndSettle();

      final rowTile = find.ancestor(
        of: find.text('Menu Row'),
        matching: find.byType(ListTile),
      );
      expect(rowTile, findsOneWidget);
      final menuTheme = ListTileTheme.of(tester.element(rowTile));
      expect(menuTheme.contentPadding, isNull);
    },
  );

  testWidgets(
    'YtmPlaylistPickerSheet filters system playlists and blocks double-taps while submitting',
    (tester) async {
      final addCompleter = Completer<void>();
      final repo = _FakeRepo()
        ..addCompleter = addCompleter
        ..addTargets = const [
          PlaylistAddTarget(playlistId: 'LM', title: 'Liked Music'),
          PlaylistAddTarget(
            playlistId: 'PL_mix',
            title: 'Chill Mix',
            containsVideo: false,
          ),
        ];

      await _pumpWithApp(
        tester,
        repo: repo,
        signedIn: true,
        home: Scaffold(
          body: Builder(
            builder: (ctx) => TextButton(
              onPressed: () =>
                  showYtmPlaylistPicker(ctx, videoId: 'dQw4w9WgXcQ'),
              child: const Text('Pick'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Pick'));
      await tester.pumpAndSettle();

      expect(find.text('Liked Music'), findsNothing);
      expect(find.text('Chill Mix'), findsOneWidget);

      await tester.tap(find.text('Chill Mix'));
      await tester.pump();
      await tester.tap(find.text('Chill Mix'));
      await tester.pump();

      expect(repo.mutationCalls, ['add:PL_mix:dQw4w9WgXcQ']);

      addCompleter.complete();
      await tester.pumpAndSettle();
      expect(find.byType(YtmPlaylistPickerSheet), findsNothing);
    },
  );

  testWidgets(
    'PlaylistContextMenuSheet hides YTM actions on LM and waits for editability before showing Rename/Delete',
    (tester) async {
      await _pumpWithApp(
        tester,
        signedIn: true,
        home: const Scaffold(
          body: PlaylistContextMenuSheet(playlistId: 'LM', name: 'Liked Music'),
        ),
      );
      expect(find.text('Save playlist to YT Music library'), findsNothing);
      expect(find.text('Delete YT Music playlist'), findsNothing);

      final playlistCompleter = Completer<PlaylistFull>();
      final repo = _FakeRepo()..playlistCompleter = playlistCompleter;
      await _pumpWithApp(
        tester,
        repo: repo,
        signedIn: true,
        settle: false,
        home: const Scaffold(
          body: PlaylistContextMenuSheet(
            playlistId: 'PL_owned',
            name: 'Owned Playlist',
          ),
        ),
      );

      // While playlistProvider is loading, never flash "Save playlist".
      expect(find.text('Save playlist to YT Music library'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      playlistCompleter.complete(
        PlaylistFull(
          type: 'PLAYLIST',
          playlistId: 'PL_owned',
          name: 'Owned Playlist',
          artists: [ArtistBasic(name: 'Me')],
          videoCount: 0,
          thumbnails: const [],
          isEditable: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Edit YT Music playlist'), findsOneWidget);
      expect(find.text('Delete YT Music playlist'), findsOneWidget);
      expect(find.text('Save playlist to YT Music library'), findsNothing);
    },
  );

  testWidgets(
    'YtmPlaylistPickerSheet stays compact while loading and when empty on wide screens',
    (tester) async {
      final targetsCompleter = Completer<List<PlaylistAddTarget>>();
      final repo = _FakeRepo()..targetsCompleter = targetsCompleter;

      await _pumpWithApp(
        tester,
        repo: repo,
        signedIn: true,
        size: const Size(1280, 900),
        home: Scaffold(
          body: Builder(
            builder: (ctx) => TextButton(
              onPressed: () =>
                  showYtmPlaylistPicker(ctx, videoId: 'dQw4w9WgXcQ'),
              child: const Text('Pick'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Pick'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final loadingHeight = tester
          .getSize(find.byType(YtmPlaylistPickerSheet))
          .height;
      expect(loadingHeight, lessThan(300));

      targetsCompleter.complete(const []);
      await tester.pumpAndSettle();

      final emptyHeight = tester
          .getSize(find.byType(YtmPlaylistPickerSheet))
          .height;
      expect(emptyHeight, lessThan(420));
    },
  );

  testWidgets(
    'deleting a YTM playlist from overflow menu on detail route pops back to /ytmusic even with VL prefix mismatch',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = _FakeRepo();
      final router = GoRouter(
        initialLocation: '/ytmusic',
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (context, state, navigationShell) => navigationShell,
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/',
                    builder: (context, state) =>
                        const Scaffold(body: Text('Home Branch')),
                    routes: [
                      GoRoute(
                        path: 'playlist/:playlistId',
                        builder: (context, state) {
                          final routeId = state.pathParameters['playlistId']!;
                          return Scaffold(
                            body: Column(
                              children: [
                                Text('Playlist Detail $routeId'),
                                TextButton(
                                  onPressed: () =>
                                      ContextMenuSheet.showForPlaylist(
                                        context,
                                        playlistId: 'VL$routeId',
                                        name: 'Owned Playlist',
                                        isYtmEditable: true,
                                      ),
                                  child: const Text('Overflow'),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/ytmusic',
                    builder: (context, state) => Scaffold(
                      body: TextButton(
                        onPressed: () => context.push('/playlist/PL_owned'),
                        child: const Text('Open YTM Playlist'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            isAndroidTvProvider.overrideWithValue(false),
            isOfflineProvider.overrideWithValue(false),
            youtubeAccountProvider.overrideWith(
              () => _FakeYoutubeAccount(true),
            ),
            musicRepositoryProvider.overrideWithValue(repo),
            libraryNotifierProvider.overrideWith(_IdleLibraryNotifier.new),
            playerStateProvider.overrideWith(_FakePlayer.new),
            allDownloadsProvider.overrideWith(
              (_) => Stream.value(const <DownloadModel>[]),
            ),
            likedPlaylistProvider.overrideWith((_, _) => Stream.value(null)),
            playlistProvider.overrideWith((ref, id) => repo.getPlaylist(id)),
          ],
          child: MaterialApp.router(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open YTM Playlist'));
      await tester.pumpAndSettle();
      expect(find.text('Playlist Detail PL_owned'), findsOneWidget);

      await tester.tap(find.text('Overflow'));
      await tester.pumpAndSettle();
      expect(find.text('Go to playlist'), findsNothing);

      await tester.tap(find.text('Delete YT Music playlist'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(repo.mutationCalls, contains('delete:PL_owned'));
      expect(find.text('Playlist Detail PL_owned'), findsNothing);
      expect(find.text('Open YTM Playlist'), findsOneWidget);
    },
  );

  testWidgets(
    'deleting a YTM playlist from YtmDetailActionButton pops back to /ytmusic',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = _FakeRepo();
      final router = GoRouter(
        initialLocation: '/ytmusic',
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (context, state, navigationShell) => navigationShell,
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/',
                    builder: (context, state) =>
                        const Scaffold(body: Text('Home Branch')),
                    routes: [
                      GoRoute(
                        path: 'playlist/:playlistId',
                        builder: (context, state) {
                          final routeId = state.pathParameters['playlistId']!;
                          return Scaffold(
                            body: Column(
                              children: [
                                Text('Playlist Detail $routeId'),
                                YtmDetailActionButton.playlist(
                                  playlistId: 'VL$routeId',
                                  name: 'Owned Playlist',
                                  isEditable: true,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/ytmusic',
                    builder: (context, state) => Scaffold(
                      body: TextButton(
                        onPressed: () => context.push('/playlist/PL_owned'),
                        child: const Text('Open YTM Playlist'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            isAndroidTvProvider.overrideWithValue(false),
            isOfflineProvider.overrideWithValue(false),
            youtubeAccountProvider.overrideWith(
              () => _FakeYoutubeAccount(true),
            ),
            musicRepositoryProvider.overrideWithValue(repo),
            libraryNotifierProvider.overrideWith(_IdleLibraryNotifier.new),
            playerStateProvider.overrideWith(_FakePlayer.new),
            allDownloadsProvider.overrideWith(
              (_) => Stream.value(const <DownloadModel>[]),
            ),
            likedPlaylistProvider.overrideWith((_, _) => Stream.value(null)),
            playlistProvider.overrideWith((ref, id) => repo.getPlaylist(id)),
          ],
          child: MaterialApp.router(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open YTM Playlist'));
      await tester.pumpAndSettle();
      expect(find.text('Playlist Detail PL_owned'), findsOneWidget);

      await tester.tap(find.byType(YtmDetailActionButton));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete YT Music playlist'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(repo.mutationCalls, contains('delete:PL_owned'));
      expect(find.text('Playlist Detail PL_owned'), findsNothing);
      expect(find.text('Open YTM Playlist'), findsOneWidget);
    },
  );
}

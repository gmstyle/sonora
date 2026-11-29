import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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
import 'package:sonora/presentation/shared/widgets/card_menu_button.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/playlist_context_menu.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/song_context_menu.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/song_full_provider.dart';
import 'package:sonora/presentation/shared/widgets/detail_actions_bar.dart';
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
  Future<ArtistFull> getArtist(String artistId) async => ArtistFull(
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
  );

  @override
  Future<PlaylistFull> getPlaylist(
    String playlistId, {
    int limit = 100,
  }) async => PlaylistFull(
    type: 'PLAYLIST',
    playlistId: playlistId,
    name: 'My Playlist',
    artists: [ArtistBasic(name: 'Me')],
    videoCount: 0,
    thumbnails: const [],
    isEditable: true,
  );
}

Future<void> _pumpWithApp(
  WidgetTester tester, {
  required Widget home,
  required bool signedIn,
  bool isOffline = false,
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
  await tester.pumpAndSettle();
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
      expect(find.byType(CardMenuButton), findsWidgets);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Artists'));
      await tester.pumpAndSettle();
      expect(find.text('Daft Punk'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Playlists'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Artists'), findsOneWidget);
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
      expect(find.text('Like on YT Music'), findsNothing);
      expect(find.text('Add to YT Music playlist'), findsNothing);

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
      expect(find.text('Like on YT Music'), findsOneWidget);
      expect(find.text('Add to YT Music playlist'), findsOneWidget);
      expect(find.text('Remove from YT Music playlist'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Like on YT Music')).dy,
        lessThan(tester.getTopLeft(find.text('Play Now')).dy),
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
      expect(find.text('Rename YT Music playlist'), findsOneWidget);
      expect(find.text('Delete YT Music playlist'), findsOneWidget);
      final renameTile = tester.widget<ListTile>(
        find.ancestor(
          of: find.text('Rename YT Music playlist'),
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
              YtmPlayerPlaylistButton(videoId: 'dQw4w9WgXcQ'),
            ],
          ),
        ),
      );
      expect(find.byType(YtmLogoIcon), findsNothing);
      expect(find.byKey(const Key('player-ytm-like-button')), findsNothing);
      expect(find.byKey(const Key('player-ytm-playlist-button')), findsNothing);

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
              const YtmPlayerPlaylistButton(videoId: 'dQw4w9WgXcQ'),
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
      expect(
        find.byKey(const Key('player-ytm-playlist-button')),
        findsOneWidget,
      );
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
}

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sonora/domain/models/library_models.dart';
import 'package:sonora/domain/repositories/music_repository.dart';
import 'package:sonora/l10n/app_localizations.dart';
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
import 'package:sonora/presentation/shared/widgets/context_menu/playlist_context_menu.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/song_context_menu.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/song_full_provider.dart';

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

      await tester.tap(find.text('Artists'));
      await tester.pumpAndSettle();
      expect(find.text('Daft Punk'), findsOneWidget);
      expect(find.text('Playlists'), findsOneWidget);
      expect(find.text('Artists'), findsOneWidget);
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
}

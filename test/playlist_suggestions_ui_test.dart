import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sonora/domain/models/library_models.dart';
import 'package:sonora/domain/repositories/library_repository.dart';
import 'package:sonora/domain/repositories/music_repository.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/presentation/features/playlist/providers/playlist_provider.dart';
import 'package:sonora/presentation/features/tv/screens/entity/tv_playlist_screen.dart';
import 'package:sonora/presentation/providers/android_tv_provider.dart';
import 'package:sonora/presentation/providers/connectivity_provider.dart';
import 'package:sonora/presentation/providers/download_provider.dart';
import 'package:sonora/presentation/providers/library_notifier.dart';
import 'package:sonora/presentation/providers/library_repository_provider.dart';
import 'package:sonora/presentation/providers/music_repository_provider.dart';
import 'package:sonora/presentation/providers/player_provider.dart';
import 'package:sonora/presentation/providers/settings_provider.dart';
import 'package:sonora/presentation/providers/youtube_account_provider.dart';
import 'package:sonora/presentation/shared/widgets/playlist_suggestions_section.dart';
import 'package:sonora/presentation/shared/widgets/shimmer_loading.dart';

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

class _RecordingLibraryNotifier extends LibraryNotifier {
  final List<String> addedEntries = [];

  @override
  void build() {}

  @override
  Future<void> addEntryToPlaylist(
    int playlistId,
    String videoId, {
    String? title,
    String? artist,
    String? artistsJson,
    String? thumbnailUrl,
    int? duration,
    bool isVideo = false,
    bool isExplicit = false,
  }) async {
    addedEntries.add('$playlistId:$videoId:$title');
  }
}

class _FakeLibraryRepo extends Fake implements LibraryRepository {
  List<LikedSongModel> liked = const [];
  List<HistoryModel> history = const [];

  @override
  Future<List<LikedSongModel>> getAllLikedSongs() async => liked;

  @override
  Future<List<HistoryModel>> getRecentHistory({int limit = 50}) async =>
      history;
}

class _FakeMusicRepo extends Fake implements MusicRepository {
  final List<String> calls = [];
  PlaylistSuggestionsResult Function(String playlistId, String? continuation)?
  onSuggestions;
  PlaylistFull? playlist;
  List<VideoDetailed> videos = const [];

  @override
  Future<PlaylistFull> getPlaylist(String playlistId, {int limit = 100}) async {
    return playlist ??
        PlaylistFull(
          type: 'PLAYLIST',
          playlistId: playlistId,
          name: 'Empty YTM Playlist',
          artists: [ArtistBasic(name: 'Me')],
          videoCount: videos.length,
          thumbnails: const [],
          tracks: videos,
          isEditable: true,
          suggestionsContinuation: 'init_tok',
        );
  }

  @override
  Future<List<VideoDetailed>> getPlaylistVideos(String playlistId) async =>
      videos;

  @override
  Future<PlaylistSuggestionsResult> getPlaylistSuggestions(
    String playlistId, {
    String? continuation,
  }) async {
    calls.add('suggestions:$playlistId:${continuation ?? ''}');
    if (onSuggestions != null) {
      return onSuggestions!(playlistId, continuation);
    }
    return const PlaylistSuggestionsResult(tracks: []);
  }

  @override
  Future<void> addVideosToYtmPlaylist(
    String playlistId,
    List<String> videoIds,
  ) async {
    calls.add('add:$playlistId:${videoIds.join(',')}');
  }
}

VideoDetailed _video(String id, String name) => VideoDetailed(
  type: 'SONG',
  videoId: id,
  name: name,
  artists: [ArtistBasic(name: 'Artist $id')],
  duration: 185,
  thumbnails: const [],
);

Future<void> _pumpApp(
  WidgetTester tester, {
  required Widget home,
  required _FakeMusicRepo musicRepo,
  _FakeLibraryRepo? libraryRepo,
  _RecordingLibraryNotifier? libraryNotifier,
  bool signedIn = true,
  bool isOffline = false,
  bool isTv = false,
  Size size = const Size(420, 860),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final libRepo = libraryRepo ?? _FakeLibraryRepo();

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        isAndroidTvProvider.overrideWithValue(isTv),
        isOfflineProvider.overrideWithValue(isOffline),
        youtubeAccountProvider.overrideWith(
          () => _FakeYoutubeAccount(signedIn),
        ),
        musicRepositoryProvider.overrideWithValue(musicRepo),
        libraryRepositoryProvider.overrideWithValue(libRepo),
        libraryNotifierProvider.overrideWith(
          () => libraryNotifier ?? _RecordingLibraryNotifier(),
        ),
        playerStateProvider.overrideWith(_FakePlayer.new),
        allDownloadsProvider.overrideWith(
          (_) => Stream.value(const <DownloadModel>[]),
        ),
        likedSongProvider.overrideWith((_, _) => Stream.value(null)),
        likedPlaylistProvider.overrideWith((_, _) => Stream.value(null)),
        playlistProvider.overrideWith((ref, id) => musicRepo.getPlaylist(id)),
        playlistVideosProvider.overrideWith(
          (ref, id) => musicRepo.getPlaylistVideos(id),
        ),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'PlaylistSuggestionsSection.ytm loads native suggestions, adds with +, and refreshes using continuation',
    (tester) async {
      final music = _FakeMusicRepo()
        ..onSuggestions = (pid, cont) {
          if (cont == 'reload_1') {
            return PlaylistSuggestionsResult(
              tracks: [_video('sug3', 'Fresh Track')],
              continuation: 'reload_2',
            );
          }
          return PlaylistSuggestionsResult(
            tracks: [
              _video('sug1', 'First Suggestion'),
              _video('sug2', 'Second Suggestion'),
            ],
            continuation: 'reload_1',
          );
        };

      await _pumpApp(
        tester,
        musicRepo: music,
        home: Scaffold(
          body: SingleChildScrollView(
            child: PlaylistSuggestionsSection.ytm(
              playlistId: 'PL_1',
              playlistName: 'My Playlist',
              initialContinuation: 'init_tok',
              existingVideoIds: const {},
            ),
          ),
        ),
      );

      expect(find.text('Suggested songs'), findsOneWidget);
      expect(find.text('First Suggestion'), findsOneWidget);
      expect(find.text('Second Suggestion'), findsOneWidget);
      expect(music.calls, contains('suggestions:PL_1:init_tok'));

      // Tap + on First Suggestion -> calls addVideosToYtmPlaylist & removes row.
      await tester.tap(find.byKey(const Key('playlist-suggestion-add-sug1')));
      await tester.pumpAndSettle();

      expect(music.calls, contains('add:PL_1:sug1'));
      expect(find.text('First Suggestion'), findsNothing);
      expect(find.text('Second Suggestion'), findsOneWidget);

      // Tap Refresh -> passes reload_1 continuation and shows Fresh Track.
      await tester.tap(find.byKey(const Key('playlist-suggestions-refresh')));
      await tester.pumpAndSettle();

      expect(music.calls, contains('suggestions:PL_1:reload_1'));
      expect(find.text('Fresh Track'), findsOneWidget);
    },
  );

  testWidgets(
    'PlaylistSuggestionsSection.local works offline and adds tracks via LibraryNotifier',
    (tester) async {
      final music = _FakeMusicRepo();
      final libRepo = _FakeLibraryRepo()
        ..liked = [
          LikedSongModel(
            videoId: 'loc1',
            title: 'Local Favorite',
            artist: 'Local Artist',
            addedAt: DateTime(2026),
          ),
        ];
      final libNotifier = _RecordingLibraryNotifier();
      var onAddedCalls = 0;

      await _pumpApp(
        tester,
        musicRepo: music,
        libraryRepo: libRepo,
        libraryNotifier: libNotifier,
        isOffline: true,
        home: Scaffold(
          body: SingleChildScrollView(
            child: PlaylistSuggestionsSection.local(
              localPlaylistId: 42,
              playlistName: 'Offline Mix',
              existingVideoIds: const {},
              onAdded: () => onAddedCalls++,
            ),
          ),
        ),
      );

      expect(find.text('Suggested songs'), findsOneWidget);
      expect(find.text('Local Favorite'), findsOneWidget);

      await tester.tap(find.byKey(const Key('playlist-suggestion-add-loc1')));
      await tester.pumpAndSettle();

      expect(libNotifier.addedEntries, ['42:loc1:Local Favorite']);
      expect(onAddedCalls, 1);
      expect(find.text('Local Favorite'), findsNothing);
    },
  );

  testWidgets(
    'TvPlaylistScreen shows TV-native suggestions for editable YTM playlists and adds on select',
    (tester) async {
      final music = _FakeMusicRepo()
        ..onSuggestions = (pid, cont) => PlaylistSuggestionsResult(
          tracks: [_video('tv_sug_1', 'TV Suggested Song')],
          continuation: 'tv_reload_1',
        );

      await _pumpApp(
        tester,
        musicRepo: music,
        isTv: true,
        size: const Size(1280, 720),
        home: const TvPlaylistScreen(playlistId: 'PL_TV'),
      );

      expect(find.text('SUGGESTED SONGS'), findsOneWidget);
      expect(find.text('TV Suggested Song'), findsOneWidget);

      await tester.tap(find.text('TV Suggested Song'));
      await tester.pumpAndSettle();

      expect(music.calls, contains('add:PL_TV:tv_sug_1'));
      expect(find.text('TV Suggested Song'), findsNothing);
    },
  );

  testWidgets(
    'TvPlaylistScreen hides suggestions when offline or playlist is not editable',
    (tester) async {
      final music = _FakeMusicRepo()
        ..playlist = PlaylistFull(
          type: 'PLAYLIST',
          playlistId: 'PL_RO',
          name: 'Read Only Playlist',
          artists: [ArtistBasic(name: 'Curator')],
          videoCount: 0,
          thumbnails: const [],
          isEditable: false,
        );

      await _pumpApp(
        tester,
        musicRepo: music,
        isTv: true,
        size: const Size(1280, 720),
        home: const TvPlaylistScreen(playlistId: 'PL_RO'),
      );

      expect(find.text('SUGGESTED SONGS'), findsNothing);
      expect(music.calls, isEmpty);
    },
  );

  testWidgets(
    'PlaylistSuggestionsSection shows shimmer on frame 1 instead of flashing empty state',
    (tester) async {
      final music = _FakeMusicRepo()
        ..onSuggestions = (_, _) => const PlaylistSuggestionsResult(tracks: []);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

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
            musicRepositoryProvider.overrideWithValue(music),
            libraryRepositoryProvider.overrideWithValue(_FakeLibraryRepo()),
            libraryNotifierProvider.overrideWith(_RecordingLibraryNotifier.new),
            playerStateProvider.overrideWith(_FakePlayer.new),
            allDownloadsProvider.overrideWith(
              (_) => Stream.value(const <DownloadModel>[]),
            ),
            likedSongProvider.overrideWith((_, _) => Stream.value(null)),
            likedPlaylistProvider.overrideWith((_, _) => Stream.value(null)),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: PlaylistSuggestionsSection.ytm(
                  playlistId: 'PL_FRAME1',
                  playlistName: 'Frame 1',
                  existingVideoIds: const {},
                ),
              ),
            ),
          ),
        ),
      );

      // Frame 1 before post-frame callback runs: must show shimmer, never empty copy.
      expect(find.byType(ShimmerLoading), findsWidgets);
      expect(find.text('No suggestions available right now'), findsNothing);

      await tester.pumpAndSettle();
    },
  );
}

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sonora/domain/models/library_models.dart';
import 'package:sonora/domain/repositories/library_repository.dart';
import 'package:sonora/domain/repositories/music_repository.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/presentation/features/playlist/playlist_screen.dart';
import 'package:sonora/presentation/features/playlist/providers/playlist_provider.dart';
import 'package:sonora/presentation/features/ytm_library/widgets/create_ytm_playlist_dialog.dart';
import 'package:sonora/presentation/features/ytm_library/ytm_library_screen.dart';
import 'package:sonora/presentation/providers/android_tv_provider.dart';
import 'package:sonora/presentation/providers/connectivity_provider.dart';
import 'package:sonora/presentation/providers/download_provider.dart';
import 'package:sonora/presentation/providers/library_notifier.dart';
import 'package:sonora/presentation/providers/library_repository_provider.dart';
import 'package:sonora/presentation/providers/music_repository_provider.dart';
import 'package:sonora/presentation/providers/player_provider.dart';
import 'package:sonora/presentation/providers/settings_provider.dart';
import 'package:sonora/presentation/providers/youtube_account_provider.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/action_tiles.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/song_full_provider.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/ytm_context_actions.dart';

class _FakeYoutubeAccount extends YoutubeAccountNotifier {
  _FakeYoutubeAccount(this.initialSignedIn);

  final bool initialSignedIn;

  @override
  YoutubeAccountState build() => YoutubeAccountState(signedIn: initialSignedIn);
}

class _FakeLibraryRepo extends Fake implements LibraryRepository {}

class _FakePlayer extends PlayerNotifier {
  @override
  PlayerState build() => const PlayerState();
}

class _FakeRepo extends Fake implements MusicRepository {
  final List<String> calls = [];
  bool failMove = false;
  PlaylistFull? playlist;
  List<VideoDetailed> videos = const [];

  @override
  Future<LibraryPageResult> getLibraryPage({
    String browseId = feMusicLibraryLanding,
    String? params,
    String? continuation,
  }) async {
    if (browseId == feMusicHistory) {
      return LibraryPageResult(
        items: [
          SongDetailed(
            type: 'SONG',
            videoId: 'hist1111111',
            name: 'History Track',
            artists: [ArtistBasic(name: 'Artist A')],
            thumbnails: const [],
            feedbackToken: 'tok_hist_ui',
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
  }

  @override
  Future<PlaylistFull> getPlaylist(String playlistId, {int limit = 100}) async {
    return playlist!;
  }

  @override
  Future<List<VideoDetailed>> getPlaylistVideos(String playlistId) async {
    return videos;
  }

  @override
  Future<void> editYtmPlaylist(
    String playlistId, {
    String? title,
    String? description,
    PlaylistPrivacy? privacy,
  }) async {
    calls.add('edit:$playlistId:$title:$description:${privacy?.wireValue}');
  }

  @override
  Future<void> moveYtmPlaylistVideo(
    String playlistId, {
    required String setVideoId,
    String? beforeSetVideoId,
  }) async {
    calls.add('move:$playlistId:$setVideoId:$beforeSetVideoId');
    if (failMove) throw StateError('move failed');
  }

  @override
  Future<void> removeYtmHistoryItem(String feedbackToken) async {
    calls.add('removeHistory:$feedbackToken');
  }

  @override
  Future<PlaylistSuggestionsResult> getPlaylistSuggestions(
    String playlistId, {
    String? continuation,
  }) async {
    return const PlaylistSuggestionsResult(tracks: []);
  }

  @override
  Future<List<SongDetailed>> searchSongs(String query, {int limit = 20}) async {
    return const [];
  }
}

void main() {
  testWidgets(
    'CreateYtmPlaylistDialog.showEdit submits changed title, description, and privacy',
    (tester) async {
      final repo = _FakeRepo();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            musicRepositoryProvider.overrideWithValue(repo),
            youtubeAccountProvider.overrideWith(
              () => _FakeYoutubeAccount(true),
            ),
            isOfflineProvider.overrideWithValue(false),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => CreateYtmPlaylistDialog.showEdit(
                    context,
                    playlistId: 'PL_1',
                    initialTitle: 'Old Title',
                    initialDescription: 'Old Desc',
                    initialPrivacy: PlaylistPrivacy.private,
                  ),
                  child: const Text('Open Edit'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Edit'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'New Title');
      await tester.enterText(fields.at(1), 'New Desc');
      await tester.tap(find.text('Unlisted'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(repo.calls, ['edit:PL_1:New Title:New Desc:UNLISTED']);
    },
  );

  testWidgets(
    'YtmSongContextActions shows remove from history only with token and respects offline',
    (tester) async {
      final repo = _FakeRepo();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            musicRepositoryProvider.overrideWithValue(repo),
            youtubeAccountProvider.overrideWith(
              () => _FakeYoutubeAccount(true),
            ),
            isOfflineProvider.overrideWithValue(false),
            isAndroidTvProvider.overrideWithValue(false),
            songFullProvider('vid11111111')
                .overrideWith((_) => throw UnimplementedError()),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    builder: (_) => const YtmSongContextActions(
                      videoId: 'vid11111111',
                      ytmHistoryFeedbackToken: 'tok_remove_1',
                    ),
                  ),
                  child: const Text('Open Menu'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Menu'));
      await tester.pumpAndSettle();

      expect(find.text('Remove from YT Music history'), findsOneWidget);
      await tester.tap(find.text('Remove from YT Music history'));
      await tester.pumpAndSettle();

      expect(repo.calls, ['removeHistory:tok_remove_1']);

      // Offline disables the tile.
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('offline-scope'),
          overrides: [
            musicRepositoryProvider.overrideWithValue(repo),
            youtubeAccountProvider.overrideWith(
              () => _FakeYoutubeAccount(true),
            ),
            isOfflineProvider.overrideWithValue(true),
            isAndroidTvProvider.overrideWithValue(false),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(
              body: YtmSongContextActions(
                videoId: 'vid11111111',
                ytmHistoryFeedbackToken: 'tok_remove_2',
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final tile = tester.widget<ActionTile>(
        find.widgetWithText(ActionTile, 'Remove from YT Music history'),
      );
      expect(tile.enabled, isFalse);

      // Without token, action is hidden.
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('no-token-scope'),
          overrides: [
            musicRepositoryProvider.overrideWithValue(repo),
            youtubeAccountProvider.overrideWith(
              () => _FakeYoutubeAccount(true),
            ),
            isOfflineProvider.overrideWithValue(false),
            isAndroidTvProvider.overrideWithValue(false),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(
              body: YtmSongContextActions(videoId: 'vid11111111'),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Remove from YT Music history'), findsNothing);
    },
  );

  testWidgets('YtmLibraryScreen exposes History chip and loads history feed', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = _FakeRepo();
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          musicRepositoryProvider.overrideWithValue(repo),
          youtubeAccountProvider.overrideWith(() => _FakeYoutubeAccount(true)),
          isOfflineProvider.overrideWithValue(false),
          isAndroidTvProvider.overrideWithValue(false),
          downloadedIdsProvider.overrideWithValue(const <String>{}),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: YtmLibraryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('History'), findsOneWidget);
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();

    expect(find.text('History Track'), findsOneWidget);
  });

  testWidgets(
    'PlaylistScreen renders drag handles on editable YTM playlist when online',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = _FakeRepo()
        ..playlist = PlaylistFull(
          type: 'PLAYLIST',
          playlistId: 'PL_EDIT',
          name: 'My Mix',
          artists: const [],
          videoCount: 2,
          thumbnails: const [],
          isEditable: true,
          privacy: PlaylistPrivacy.private,
        )
        ..videos = [
          VideoDetailed(
            type: 'SONG',
            videoId: 'vid11111111',
            name: 'Track 1',
            artists: [ArtistBasic(name: 'Artist 1')],
            thumbnails: const [],
            setVideoId: 'SET_1',
          ),
          VideoDetailed(
            type: 'SONG',
            videoId: 'vid22222222',
            name: 'Track 2',
            artists: [ArtistBasic(name: 'Artist 2')],
            thumbnails: const [],
            setVideoId: 'SET_2',
          ),
        ];

      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            musicRepositoryProvider.overrideWithValue(repo),
            libraryRepositoryProvider.overrideWithValue(_FakeLibraryRepo()),
            playerStateProvider.overrideWith(_FakePlayer.new),
            youtubeAccountProvider.overrideWith(
              () => _FakeYoutubeAccount(true),
            ),
            isOfflineProvider.overrideWithValue(false),
            isAndroidTvProvider.overrideWithValue(false),
            allDownloadsProvider.overrideWith(
              (_) => Stream.value(const <DownloadModel>[]),
            ),
            likedSongProvider.overrideWith((_, _) => Stream.value(null)),
            downloadedIdsProvider.overrideWithValue(const <String>{}),
            likedPlaylistProvider('PL_EDIT')
                .overrideWith((_) => Stream.value(null)),
            playlistProvider('PL_EDIT')
                .overrideWith((_) async => repo.playlist!),
            playlistVideosProvider('PL_EDIT')
                .overrideWith((_) async => repo.videos),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: PlaylistScreen(playlistId: 'PL_EDIT'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ReorderableDragStartListener), findsNWidgets(2));

      final list = tester.widget<ReorderableListView>(
        find.byType(ReorderableListView),
      );
      // Move track 2 (index 1) before track 1 (index 0).
      list.onReorderItem!(1, 0);
      await tester.pumpAndSettle();
      expect(repo.calls, ['move:PL_EDIT:SET_2:SET_1']);

      // Move track 1 (index 0) to end (index 1).
      repo.calls.clear();
      final list2 = tester.widget<ReorderableListView>(
        find.byType(ReorderableListView),
      );
      list2.onReorderItem!(0, 1);
      await tester.pumpAndSettle();
      expect(repo.calls, ['move:PL_EDIT:SET_1:null']);

      // Failed move rolls back and keeps original order.
      repo.failMove = true;
      repo.calls.clear();
      final list3 = tester.widget<ReorderableListView>(
        find.byType(ReorderableListView),
      );
      list3.onReorderItem!(1, 0);
      await tester.pumpAndSettle();
      expect(repo.calls, ['move:PL_EDIT:SET_2:SET_1']);
      expect(
        tester.getTopLeft(find.text('Track 1')).dy,
        lessThan(tester.getTopLeft(find.text('Track 2')).dy),
      );
    },
  );
}

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonora/domain/models/library_models.dart';
import 'package:sonora/domain/repositories/music_repository.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/presentation/features/search/library_matches.dart';
import 'package:sonora/presentation/features/search/providers/library_matches_provider.dart';
import 'package:sonora/presentation/features/search/providers/search_provider.dart';
import 'package:sonora/presentation/features/search/search_screen.dart';
import 'package:sonora/presentation/providers/android_tv_provider.dart';
import 'package:sonora/presentation/providers/connectivity_provider.dart';
import 'package:sonora/presentation/providers/download_provider.dart';
import 'package:sonora/presentation/providers/library_notifier.dart';
import 'package:sonora/presentation/providers/music_repository_provider.dart';
import 'package:sonora/presentation/providers/player_provider.dart';
import 'package:sonora/presentation/shared/widgets/artist_tile.dart';
import 'package:sonora/presentation/shared/widgets/song_tile.dart';

class _RecordingPlayerNotifier extends PlayerNotifier {
  final List<({String videoId, bool? isVideo, bool? isExplicit})> played = [];

  @override
  PlayerState build() => const PlayerState();

  @override
  Future<void> playVideoId(
    String videoId, {
    bool? isVideo,
    bool? isExplicit,
  }) async {
    played.add((videoId: videoId, isVideo: isVideo, isExplicit: isExplicit));
  }
}

class _FakeMusicRepository extends Fake implements MusicRepository {
  SearchSuggestionsResult result = const SearchSuggestionsResult();
  final List<String> queriesRequested = [];

  @override
  Future<SearchSuggestionsResult> getRichSearchSuggestions(String query) async {
    queriesRequested.add(query);
    return result;
  }

  @override
  Future<SearchResults> searchWithTopResult(
    String query, {
    int limit = 20,
  }) async => SearchResults(results: await search(query, limit: limit));

  @override
  Future<List<SearchResult>> search(String query, {int limit = 20}) async =>
      const [];
}

class _NoopLibraryNotifier extends LibraryNotifier {
  @override
  Future<void> build() async {}

  @override
  Future<void> insertSearchEntry(String query) async {}
}

SearchSuggestionsResult _sampleRichResult() => SearchSuggestionsResult(
  queries: const ['daft punk', 'daft punk one more time'],
  items: [
    ArtistDetailed(
      type: 'ARTIST',
      artistId: 'UC_daft_artist',
      name: 'Daft Punk',
      thumbnails: const [],
      monthlyListeners: '22M monthly audience',
    ),
    SongDetailed(
      type: 'SONG',
      videoId: 'FGBhQbmPwH8',
      name: 'One More Time',
      artists: [ArtistBasic(artistId: 'UC_daft_artist', name: 'Daft Punk')],
      album: AlbumBasic(albumId: 'MPREb_discovery', name: 'Discovery'),
      duration: 320,
      thumbnails: const [],
      isExplicit: true,
    ),
    AlbumDetailed(
      type: 'ALBUM',
      albumId: 'MPREb_ram',
      playlistId: 'OLAK5uy_ram',
      artists: [ArtistBasic(artistId: 'UC_daft_artist', name: 'Daft Punk')],
      name: 'Random Access Memories',
      year: 2013,
      thumbnails: const [],
    ),
    VideoDetailed(
      type: 'VIDEO',
      videoId: '5NV6Rdv1a3I',
      name: 'Get Lucky (Official Video)',
      artists: [ArtistBasic(artistId: 'UC_daft_artist', name: 'Daft Punk')],
      duration: 248,
      thumbnails: const [],
    ),
  ],
);

Widget _buildRouterApp({
  required _FakeMusicRepository repo,
  required _RecordingPlayerNotifier player,
  bool isOffline = false,
  bool isTv = false,
  LibraryMatches libraryMatches = LibraryMatches.empty,
  List<String>? pushedRoutes,
}) {
  final routes = pushedRoutes ?? <String>[];
  final router = GoRouter(
    initialLocation: '/search',
    routes: [
      GoRoute(
        path: '/search',
        builder: (_, _) => const Scaffold(body: SearchScreen()),
      ),
      GoRoute(
        path: '/artist/:id',
        builder: (_, state) {
          final path = '/artist/${state.pathParameters['id']}';
          routes.add(path);
          return Scaffold(body: Text('Artist route: $path'));
        },
      ),
      GoRoute(
        path: '/album/:id',
        builder: (_, state) {
          final path = '/album/${state.pathParameters['id']}';
          routes.add(path);
          return Scaffold(body: Text('Album route: $path'));
        },
      ),
    ],
  );

  return ProviderScope(
    retry: (_, _) => null,
    overrides: [
      isAndroidTvProvider.overrideWithValue(isTv),
      isOfflineProvider.overrideWithValue(isOffline),
      musicRepositoryProvider.overrideWithValue(repo),
      playerStateProvider.overrideWith(() => player),
      downloadedIdsProvider.overrideWithValue(const <String>{}),
      recentSearchesProvider.overrideWith((ref) async => const []),
      libraryMatchesProvider.overrideWith((ref, query) => libraryMatches),
    ],
    child: MaterialApp.router(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    ),
  );
}

SearchSuggestionsResult _manyQueriesRichResult() => SearchSuggestionsResult(
  queries: const [
    'daft query 1',
    'daft query 2',
    'daft query 3',
    'daft query 4',
    'daft query 5',
    'daft query 6',
  ],
  items: _sampleRichResult().items,
);

LibraryMatches _sampleLibraryMatches() => LibraryMatches(
  songs: [
    LikedSongModel(
      videoId: 'FGBhQbmPwH8',
      title: 'One More Time',
      artist: 'Daft Punk',
      addedAt: DateTime(2025),
    ),
    LikedSongModel(
      videoId: 'local_song_1',
      title: 'Around the World',
      artist: 'Daft Punk',
      addedAt: DateTime(2025),
    ),
    LikedSongModel(
      videoId: 'local_song_2',
      title: 'Harder Better Faster',
      artist: 'Daft Punk',
      addedAt: DateTime(2025),
    ),
    LikedSongModel(
      videoId: 'local_song_3',
      title: 'Digital Love',
      artist: 'Daft Punk',
      addedAt: DateTime(2025),
    ),
  ],
  artists: [
    FollowedArtistModel(
      artistId: 'UC_daft_artist',
      name: 'Daft Punk',
      addedAt: DateTime(2025),
    ),
  ],
  playlists: [
    LocalPlaylistModel(
      id: 42,
      name: 'Daft Favorites Mix',
      createdAt: DateTime(2025),
    ),
  ],
  albums: [
    LikedAlbumModel(
      albumId: 'local_album_1',
      name: 'Alive 2007',
      artistName: 'Daft Punk',
      addedAt: DateTime(2025),
    ),
  ],
  history: [
    HistoryModel(
      id: 99,
      videoId: 'hist_only_1',
      title: 'Voyager',
      artist: 'Daft Punk',
      playedAt: DateTime(2025),
      playCount: 1,
    ),
  ],
);

void main() {
  group('richSearchSuggestionsProvider', () {
    test('skips repository call when query is shorter than 2 chars', () async {
      final repo = _FakeMusicRepository()..result = _sampleRichResult();
      final container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          isOfflineProvider.overrideWithValue(false),
          musicRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      container.read(searchQueryProvider.notifier).update(' a ');
      final result = await container.read(richSearchSuggestionsProvider.future);

      expect(result.queries, isEmpty);
      expect(result.items, isEmpty);
      expect(repo.queriesRequested, isEmpty);
    });

    test('skips repository call when offline', () async {
      final repo = _FakeMusicRepository()..result = _sampleRichResult();
      final container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          isOfflineProvider.overrideWithValue(true),
          musicRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      container.read(searchQueryProvider.notifier).update('daft');
      final result = await container.read(richSearchSuggestionsProvider.future);

      expect(result.queries, isEmpty);
      expect(result.items, isEmpty);
      expect(repo.queriesRequested, isEmpty);
    });

    test('delegates to repository when online with valid query', () async {
      final repo = _FakeMusicRepository()..result = _sampleRichResult();
      final container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          isOfflineProvider.overrideWithValue(false),
          musicRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      container.read(searchQueryProvider.notifier).update('  daft  ');
      final result = await container.read(richSearchSuggestionsProvider.future);

      expect(repo.queriesRequested, ['daft']);
      expect(result.queries, ['daft punk', 'daft punk one more time']);
      expect(result.items, hasLength(4));
    });
  });

  group('SearchScreen rich suggestions', () {
    testWidgets('renders query suggestions and quick match entity tiles', (
      tester,
    ) async {
      final repo = _FakeMusicRepository()..result = _sampleRichResult();
      final player = _RecordingPlayerNotifier();

      await tester.pumpWidget(_buildRouterApp(repo: repo, player: player));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'daft');
      await tester.pumpAndSettle();

      expect(find.text('daft punk'), findsOneWidget);
      expect(find.text('daft punk one more time'), findsOneWidget);
      expect(find.text('Quick matches'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ArtistTile),
          matching: find.text('Daft Punk'),
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('One More Time', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Random Access Memories'), findsOneWidget);
      expect(
        find.textContaining('Get Lucky (Official Video)', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('tapping artist rich suggestion navigates to artist route', (
      tester,
    ) async {
      final repo = _FakeMusicRepository()..result = _sampleRichResult();
      final player = _RecordingPlayerNotifier();
      final routes = <String>[];

      await tester.pumpWidget(
        _buildRouterApp(repo: repo, player: player, pushedRoutes: routes),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'daft');
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(ArtistTile),
          matching: find.text('Daft Punk'),
        ),
      );
      await tester.pumpAndSettle();

      expect(routes, ['/artist/UC_daft_artist']);
    });

    testWidgets('tapping album rich suggestion navigates to album route', (
      tester,
    ) async {
      final repo = _FakeMusicRepository()..result = _sampleRichResult();
      final player = _RecordingPlayerNotifier();
      final routes = <String>[];

      await tester.pumpWidget(
        _buildRouterApp(repo: repo, player: player, pushedRoutes: routes),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'daft');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Random Access Memories'));
      await tester.pumpAndSettle();

      expect(routes, ['/album/MPREb_ram']);
    });

    testWidgets('tapping song rich suggestion starts playback', (tester) async {
      final repo = _FakeMusicRepository()..result = _sampleRichResult();
      final player = _RecordingPlayerNotifier();

      await tester.pumpWidget(_buildRouterApp(repo: repo, player: player));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'daft');
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(SongTile),
          matching: find.textContaining('One More Time', findRichText: true),
        ),
      );
      await tester.pumpAndSettle();

      expect(player.played, [
        (videoId: 'FGBhQbmPwH8', isVideo: false, isExplicit: true),
      ]);
    });

    testWidgets('hides Quick matches header when only text queries exist', (
      tester,
    ) async {
      final repo = _FakeMusicRepository()
        ..result = const SearchSuggestionsResult(queries: ['daft punk']);
      final player = _RecordingPlayerNotifier();

      await tester.pumpWidget(_buildRouterApp(repo: repo, player: player));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'daft');
      await tester.pumpAndSettle();

      expect(find.text('daft punk'), findsOneWidget);
      expect(find.text('Quick matches'), findsNothing);
    });

    testWidgets('hides remote suggestions and skips fetch when offline', (
      tester,
    ) async {
      final repo = _FakeMusicRepository()..result = _sampleRichResult();
      final player = _RecordingPlayerNotifier();

      await tester.pumpWidget(
        _buildRouterApp(repo: repo, player: player, isOffline: true),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'daft');
      await tester.pumpAndSettle();

      expect(repo.queriesRequested, isEmpty);
      expect(find.text('daft punk'), findsNothing);
      expect(find.text('Quick matches'), findsNothing);
      expect(find.text('Daft Punk'), findsNothing);
    });

    testWidgets(
      'mobile uses Option A order, caps queries to 4, deduplicates and flattens library',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final repo = _FakeMusicRepository()..result = _manyQueriesRichResult();
        final player = _RecordingPlayerNotifier();

        await tester.pumpWidget(
          _buildRouterApp(
            repo: repo,
            player: player,
            libraryMatches: _sampleLibraryMatches(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'daft');
        await tester.pumpAndSettle();

        expect(find.text('daft query 1'), findsOneWidget);
        expect(find.text('daft query 4'), findsOneWidget);
        expect(find.text('daft query 5'), findsNothing);

        final queryTop = tester.getTopLeft(find.text('daft query 1')).dy;
        final quickTop = tester.getTopLeft(find.text('Quick matches')).dy;
        final libraryTop = tester.getTopLeft(find.text('Your library')).dy;
        expect(queryTop, lessThan(quickTop));
        expect(quickTop, lessThan(libraryTop));

        // Flat library: no nested group headers inside typeahead.
        expect(find.text('Favorites'), findsNothing);
        expect(find.text('History'), findsNothing);

        // Library items duplicated in Quick matches are excluded.
        expect(
          find.textContaining('One More Time', findRichText: true),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(ArtistTile),
            matching: find.text('Daft Punk'),
          ),
          findsOneWidget,
        );

        // Non-duplicate library matches & Show more action remain accessible.
        expect(find.text('Daft Favorites Mix'), findsOneWidget);
        expect(find.text('Alive 2007'), findsOneWidget);
        expect(find.text('Show more'), findsOneWidget);
      },
    );

    testWidgets('tablet caps text queries to 5 when entities exist', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final repo = _FakeMusicRepository()..result = _manyQueriesRichResult();
      final player = _RecordingPlayerNotifier();

      await tester.pumpWidget(
        _buildRouterApp(
          repo: repo,
          player: player,
          libraryMatches: _sampleLibraryMatches(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'daft');
      await tester.pumpAndSettle();

      expect(find.text('daft query 5'), findsOneWidget);
      expect(find.text('daft query 6'), findsNothing);
      expect(find.text('Quick matches'), findsOneWidget);
      expect(find.text('Your library'), findsOneWidget);
    });

    testWidgets('wide renders 2-column Suggestions and entity pane', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final repo = _FakeMusicRepository()..result = _manyQueriesRichResult();
      final player = _RecordingPlayerNotifier();

      await tester.pumpWidget(
        _buildRouterApp(
          repo: repo,
          player: player,
          libraryMatches: _sampleLibraryMatches(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'daft');
      await tester.pumpAndSettle();

      final suggestionsDx = tester.getTopLeft(find.text('Suggestions')).dx;
      final quickDx = tester.getTopLeft(find.text('Quick matches')).dx;
      final libraryDx = tester.getTopLeft(find.text('Your library')).dx;

      expect(suggestionsDx, lessThan(quickDx));
      expect(libraryDx, greaterThanOrEqualTo(quickDx));
      expect(find.text('daft query 6'), findsOneWidget);
    });

    testWidgets(
      'offline promotes full LibraryMatchSection with group headers',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final repo = _FakeMusicRepository()..result = _manyQueriesRichResult();
        final player = _RecordingPlayerNotifier();

        await tester.pumpWidget(
          _buildRouterApp(
            repo: repo,
            player: player,
            isOffline: true,
            libraryMatches: _sampleLibraryMatches(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'daft');
        await tester.pumpAndSettle();

        expect(repo.queriesRequested, isEmpty);
        expect(find.text('Quick matches'), findsNothing);
        expect(find.text('daft query 1'), findsNothing);
        expect(find.text('Your library'), findsOneWidget);
        expect(find.text('Favorites'), findsOneWidget);
      },
    );
  });

  group('TvSearchScreen typeahead (Option A)', () {
    testWidgets(
      'renders query pills, QUICK MATCHES shelf, and compact YOUR LIBRARY shelf',
      (tester) async {
        tester.view.physicalSize = const Size(960, 540);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final repo = _FakeMusicRepository()..result = _sampleRichResult();
        final player = _RecordingPlayerNotifier();

        await tester.pumpWidget(
          _buildRouterApp(
            repo: repo,
            player: player,
            isTv: true,
            libraryMatches: _sampleLibraryMatches(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'daft');
        await tester.pumpAndSettle();

        expect(find.text('daft punk'), findsOneWidget);
        expect(find.text('QUICK MATCHES'), findsOneWidget);
        expect(find.text('YOUR LIBRARY'), findsOneWidget);
        expect(find.text('Daft Favorites Mix'), findsOneWidget);
      },
    );

    testWidgets('selecting a query pill submits active search query on TV', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(960, 540);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final repo = _FakeMusicRepository()..result = _sampleRichResult();
      final player = _RecordingPlayerNotifier();
      final container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          isAndroidTvProvider.overrideWithValue(true),
          isOfflineProvider.overrideWithValue(false),
          musicRepositoryProvider.overrideWithValue(repo),
          playerStateProvider.overrideWith(() => player),
          libraryNotifierProvider.overrideWith(_NoopLibraryNotifier.new),
          downloadedIdsProvider.overrideWithValue(const <String>{}),
          recentSearchesProvider.overrideWith((ref) async => const []),
          libraryMatchesProvider.overrideWith(
            (ref, query) => _sampleLibraryMatches(),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: GoRouter(
              initialLocation: '/search',
              routes: [
                GoRoute(
                  path: '/search',
                  builder: (_, _) => const Scaffold(body: SearchScreen()),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'daft');
      await tester.pumpAndSettle();

      await tester.tap(find.text('daft punk one more time'));
      await tester.pump();

      expect(
        container.read(activeSearchQueryProvider),
        'daft punk one more time',
      );
    });

    testWidgets('offline on TV hides remote pills and shows library shelves', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(960, 540);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final repo = _FakeMusicRepository()..result = _sampleRichResult();
      final player = _RecordingPlayerNotifier();

      await tester.pumpWidget(
        _buildRouterApp(
          repo: repo,
          player: player,
          isTv: true,
          isOffline: true,
          libraryMatches: _sampleLibraryMatches(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'daft');
      await tester.pumpAndSettle();

      expect(repo.queriesRequested, isEmpty);
      expect(find.text('QUICK MATCHES'), findsNothing);
      expect(find.text('daft punk one more time'), findsNothing);
      expect(find.text('YOUR LIBRARY'), findsOneWidget);
    });
  });
}

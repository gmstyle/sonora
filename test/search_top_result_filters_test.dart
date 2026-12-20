import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonora/domain/repositories/music_repository.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/presentation/features/search/library_matches.dart';
import 'package:sonora/presentation/features/search/providers/library_matches_provider.dart';
import 'package:sonora/presentation/features/search/providers/search_provider.dart';
import 'package:sonora/presentation/features/search/search_screen.dart';
import 'package:sonora/presentation/providers/android_tv_provider.dart';
import 'package:sonora/presentation/providers/connectivity_provider.dart';
import 'package:sonora/presentation/providers/download_provider.dart';
import 'package:sonora/presentation/providers/music_repository_provider.dart';
import 'package:sonora/presentation/providers/player_provider.dart';

class _FakeMusicRepository extends Fake implements MusicRepository {
  SearchResults topResults = const SearchResults();
  List<PlaylistDetailed> community = const [];
  List<PlaylistDetailed> featured = const [];
  final List<String> topQueries = [];
  final List<String> communityQueries = [];
  final List<String> featuredQueries = [];

  @override
  Future<SearchResults> searchWithTopResult(
    String query, {
    int limit = 20,
  }) async {
    topQueries.add(query);
    return topResults;
  }

  @override
  Future<List<PlaylistDetailed>> searchCommunityPlaylists(
    String query, {
    int limit = 20,
  }) async {
    communityQueries.add(query);
    return community;
  }

  @override
  Future<List<PlaylistDetailed>> searchFeaturedPlaylists(
    String query, {
    int limit = 20,
  }) async {
    featuredQueries.add(query);
    return featured;
  }
}

class _IdlePlayer extends PlayerNotifier {
  int playVideoIdCalls = 0;

  @override
  PlayerState build() => const PlayerState();

  @override
  Future<void> playVideoId(
    String videoId, {
    bool? isVideo,
    bool? isExplicit,
  }) async {
    playVideoIdCalls++;
  }
}

PlaylistDetailed _playlist(String id, String name, {bool isExplicit = false}) {
  return PlaylistDetailed(
    type: 'PLAYLIST',
    playlistId: id,
    name: name,
    artists: [ArtistBasic(name: 'Creator', artistId: 'UC_creator')],
    thumbnails: const [],
    isExplicit: isExplicit,
  );
}

SearchResults _sampleTopResults() {
  return SearchResults(
    topResult: SearchTopResult(
      result: ArtistDetailed(
        artistId: 'UC_daft',
        name: 'Daft Punk',
        type: 'ARTIST',
        thumbnails: const [],
        monthlyListeners: '75.3M monthly audience',
      ),
      subtitle: 'Artist • 75.3M monthly audience',
      items: [
        SongDetailed(
          type: 'SONG',
          videoId: 'khnokW3Mw24',
          name: 'Instant Crush',
          artists: [ArtistBasic(artistId: 'UC_daft', name: 'Daft Punk')],
          duration: 338,
          thumbnails: const [],
        ),
      ],
    ),
    results: [_playlist('PL_1', 'Best Of Daft Punk')],
  );
}

void main() {
  group('searchResultsProvider top result and playlist filters', () {
    test('All filter uses top result search', () async {
      final repo = _FakeMusicRepository()..topResults = _sampleTopResults();
      final container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          isOfflineProvider.overrideWithValue(false),
          musicRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      container.read(activeSearchQueryProvider.notifier).update('daft punk');
      final result = await container.read(searchResultsProvider.future);

      expect(repo.topQueries, ['daft punk']);
      expect(result.topResult?.result, isA<ArtistDetailed>());
      expect(result.results, hasLength(1));
    });

    test(
      'Community and Featured playlist filters delegate separately',
      () async {
        final repo = _FakeMusicRepository()
          ..community = [_playlist('PL_C', 'Community pick')]
          ..featured = [_playlist('PL_F', 'Featured pick', isExplicit: true)];
        final container = ProviderContainer(
          retry: (_, _) => null,
          overrides: [
            isOfflineProvider.overrideWithValue(false),
            musicRepositoryProvider.overrideWithValue(repo),
          ],
        );
        addTearDown(container.dispose);

        container.read(activeSearchQueryProvider.notifier).update('daft');
        container.read(searchFilterProvider.notifier).update(8);
        final community = await container.read(searchResultsProvider.future);
        expect(repo.communityQueries, ['daft']);
        expect(
          (community.results.single as PlaylistDetailed).name,
          'Community pick',
        );

        container.read(searchFilterProvider.notifier).update(9);
        final featured = await container.read(searchResultsProvider.future);
        expect(repo.featuredQueries, ['daft']);
        expect(
          (featured.results.single as PlaylistDetailed).name,
          'Featured pick',
        );
        expect(featured.topResult, isNull);
      },
    );
  });

  testWidgets('SearchScreen renders the hero top result and playlist filters', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repo = _FakeMusicRepository()..topResults = _sampleTopResults();
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        isAndroidTvProvider.overrideWithValue(false),
        isOfflineProvider.overrideWithValue(false),
        musicRepositoryProvider.overrideWithValue(repo),
        playerStateProvider.overrideWith(_IdlePlayer.new),
        downloadedIdsProvider.overrideWithValue(const <String>{}),
        recentSearchesProvider.overrideWith((ref) async => const []),
        libraryMatchesProvider.overrideWith(
          (ref, query) => LibraryMatches.empty,
        ),
      ],
    );
    addTearDown(container.dispose);

    container.read(activeSearchQueryProvider.notifier).update('daft punk');
    container.read(searchFilterProvider.notifier).update(0);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: SearchScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Top Result'), findsOneWidget);
    expect(find.text('Artist • 75.3M monthly audience'), findsOneWidget);
    expect(
      find.textContaining('Instant Crush', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Best Of Daft Punk'), findsOneWidget);
    expect(find.text('Community playlists'), findsOneWidget);
    expect(find.text('Featured playlists'), findsOneWidget);
  });

  testWidgets('SearchScreen dims and disables unplayable song top result', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final player = _IdlePlayer();
    final repo = _FakeMusicRepository()
      ..topResults = SearchResults(
        topResult: SearchTopResult(
          result: SongDetailed(
            type: 'SONG',
            videoId: 'unplayable1',
            name: 'Unavailable Track',
            artists: [ArtistBasic(name: 'Artist', artistId: 'UC_a')],
            thumbnails: const [],
            isPlayable: false,
          ),
          subtitle: 'Song • Artist',
        ),
      );
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        isAndroidTvProvider.overrideWithValue(false),
        isOfflineProvider.overrideWithValue(false),
        musicRepositoryProvider.overrideWithValue(repo),
        playerStateProvider.overrideWith(() => player),
        downloadedIdsProvider.overrideWithValue(const <String>{}),
        recentSearchesProvider.overrideWith((ref) async => const []),
        libraryMatchesProvider.overrideWith(
          (ref, query) => LibraryMatches.empty,
        ),
      ],
    );
    addTearDown(container.dispose);

    container.read(activeSearchQueryProvider.notifier).update('unavailable');
    container.read(searchFilterProvider.notifier).update(0);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: SearchScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(LucideIcons.ban), findsOneWidget);
    final opacity = tester.widget<Opacity>(
      find
          .ancestor(
            of: find.text('Unavailable Track'),
            matching: find.byType(Opacity),
          )
          .first,
    );
    expect(opacity.opacity, lessThan(1.0));

    await tester.tap(find.text('Unavailable Track'));
    await tester.pump();
    expect(player.playVideoIdCalls, 0);
  });
}

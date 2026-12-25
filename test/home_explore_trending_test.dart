import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sonora/domain/models/library_models.dart';
import 'package:sonora/domain/repositories/music_repository.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/presentation/features/explore/providers/explore_provider.dart';
import 'package:sonora/presentation/features/home/layouts/home_feed_layout.dart';
import 'package:sonora/presentation/features/home/layouts/home_layout_metrics.dart';
import 'package:sonora/presentation/features/home/providers/home_provider.dart';
import 'package:sonora/presentation/features/home/widgets/home_section_renderer.dart';
import 'package:sonora/presentation/features/tv/screens/tv_home_screen.dart';
import 'package:sonora/presentation/providers/connectivity_provider.dart';
import 'package:sonora/presentation/providers/music_repository_provider.dart';
import 'package:sonora/presentation/providers/settings_provider.dart';
import 'package:sonora/presentation/providers/stats_provider.dart';
import 'package:sonora/presentation/providers/youtube_account_provider.dart';

class _FakeYoutubeAccountNotifier extends YoutubeAccountNotifier {
  @override
  YoutubeAccountState build() => const YoutubeAccountState(signedIn: false);
}

class _CountingMusicRepository extends Fake implements MusicRepository {
  int exploreCalls = 0;
  int newReleasesCalls = 0;
  ExploreResult exploreResult = const ExploreResult();
  NewReleasesResult newReleasesResult = NewReleasesResult(
    albums: const [],
    videos: const [],
  );

  @override
  Future<ExploreResult> getExplore() async {
    exploreCalls++;
    return exploreResult;
  }

  @override
  Future<NewReleasesResult> getNewReleases() async {
    newReleasesCalls++;
    return newReleasesResult;
  }
}

SongDetailed _sampleSong(String id, String name) => SongDetailed(
  type: 'SONG',
  videoId: id,
  name: name,
  artists: [ArtistBasic(artistId: 'UC1', name: 'Artist One')],
  thumbnails: const [],
);

AlbumDetailed _sampleAlbum(String id, String name) => AlbumDetailed(
  type: 'ALBUM',
  albumId: id,
  playlistId: 'OLAK_$id',
  artists: [ArtistBasic(artistId: 'UC1', name: 'Artist One')],
  name: name,
  thumbnails: const [],
);

VideoDetailed _sampleVideo(String id, String name) => VideoDetailed(
  type: 'VIDEO',
  videoId: id,
  name: name,
  artists: [ArtistBasic(artistId: 'UC1', name: 'Artist One')],
  thumbnails: const [],
);

void main() {
  group('hasTrendingSection', () {
    test('matches by playlistId (with or without VL prefix)', () {
      final sections = [
        HomeSection(
          title: 'Hot Hits',
          browseId: 'VLOLAK5uy_trending123',
          contents: [_sampleSong('v1', 'Track 1')],
        ),
      ];
      expect(
        hasTrendingSection(sections, trendingPlaylistId: 'OLAK5uy_trending123'),
        isTrue,
      );
      expect(
        hasTrendingSection(
          sections,
          trendingPlaylistId: 'VLOLAK5uy_trending123',
        ),
        isTrue,
      );
    });

    test('matches by English, Italian, and custom localized title', () {
      expect(
        hasTrendingSection([
          HomeSection(
            title: 'Trending',
            contents: [_sampleSong('v1', 'Track 1')],
          ),
        ]),
        isTrue,
      );
      expect(
        hasTrendingSection([
          HomeSection(
            title: 'Di tendenza',
            contents: [_sampleSong('v1', 'Track 1')],
          ),
        ]),
        isTrue,
      );
      expect(
        hasTrendingSection([
          HomeSection(
            title: 'Tendencias',
            contents: [_sampleSong('v1', 'Track 1')],
          ),
        ], localizedTitle: 'Tendencias'),
        isTrue,
      );
    });

    test('returns false for empty section or unrelated title', () {
      expect(
        hasTrendingSection([
          HomeSection(title: 'Trending', contents: const []),
        ]),
        isFalse,
      );
      expect(
        hasTrendingSection([
          HomeSection(
            title: 'Quick picks',
            contents: [_sampleSong('v1', 'Track 1')],
          ),
        ]),
        isFalse,
      );
    });
  });

  group('homeExploreProvider consolidation', () {
    test(
      'returns empty ExploreResult offline without calling repository',
      () async {
        final repo = _CountingMusicRepository();
        final container = ProviderContainer(
          overrides: [
            isOfflineProvider.overrideWithValue(true),
            youtubeAccountProvider.overrideWith(
              _FakeYoutubeAccountNotifier.new,
            ),
            musicRepositoryProvider.overrideWithValue(repo),
          ],
        );
        addTearDown(container.dispose);

        final result = await container.read(homeExploreProvider.future);
        expect(result.newReleases, isEmpty);
        expect(result.trending, isEmpty);
        expect(repo.exploreCalls, 0);
      },
    );

    test('single getExplore call powers homeNewReleases, homeTrending, and exploreNewReleases', () async {
      final repo = _CountingMusicRepository()
        ..exploreResult = ExploreResult(
          newReleases: [_sampleAlbum('MPREb_1', 'New Album')],
          newVideos: [_sampleVideo('vid12345678', 'New Video')],
          trending: [_sampleSong('trd12345678', 'Trending Hit')],
          trendingPlaylistId: 'OLAK5uy_trend',
          trendingTitle: 'Trending',
        );
      final container = ProviderContainer(
        overrides: [
          isOfflineProvider.overrideWithValue(false),
          youtubeAccountProvider.overrideWith(_FakeYoutubeAccountNotifier.new),
          musicRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      final albums = await container.read(homeNewReleasesProvider.future);
      final trending = await container.read(homeTrendingProvider.future);
      final exploreReleases = await container.read(
        exploreNewReleasesProvider.future,
      );

      expect(repo.exploreCalls, 1);
      expect(repo.newReleasesCalls, 0);
      expect(albums.map((a) => a.albumId), ['MPREb_1']);
      expect(trending.map((s) => s.videoId), ['trd12345678']);
      expect(exploreReleases.albums.map((a) => a.albumId), ['MPREb_1']);
      expect(exploreReleases.videos.map((v) => v.videoId), ['vid12345678']);
    });
  });

  group('HomeExplore & HomeTrending widgets', () {
    testWidgets(
      'HomeExplore renders Trending chip only when trendingPlaylistId is set',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: HomeExplore()),
          ),
        );
        expect(find.text('Charts'), findsOneWidget);
        expect(find.text('Moods & genres'), findsOneWidget);
        expect(find.text('New releases'), findsOneWidget);
        expect(find.text('Trending'), findsNothing);

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(
              body: HomeExplore(trendingPlaylistId: 'OLAK5uy_trend'),
            ),
          ),
        );
        expect(find.text('Trending'), findsOneWidget);
      },
    );

    testWidgets('HomeTrending renders title, song card, and Show all action', (
      tester,
    ) async {
      final pushed = <String>[];
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(
              body: HomeTrending(
                AsyncValue.data([_sampleSong('trd12345678', 'Trending Hit')]),
                title: 'Trending',
                playlistId: 'OLAK5uy_trend',
              ),
            ),
          ),
          GoRoute(
            path: '/playlist/:id',
            builder: (_, state) {
              pushed.add('/playlist/${state.pathParameters['id']}');
              return const Scaffold(body: Text('Playlist'));
            },
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Trending'), findsOneWidget);
      expect(find.text('Trending Hit'), findsOneWidget);
      expect(find.text('Show all'), findsOneWidget);

      await tester.tap(find.text('Show all'));
      await tester.pumpAndSettle();
      expect(pushed, ['/playlist/OLAK5uy_trend']);
    });

    testWidgets(
      'HomeNewReleases renders Show all and navigates to /new-releases',
      (tester) async {
        final pushed = <String>[];
        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => Scaffold(
                body: HomeNewReleases(
                  AsyncValue.data([_sampleAlbum('MPREb_1', 'New Album')]),
                ),
              ),
            ),
            GoRoute(
              path: '/new-releases',
              builder: (_, _) {
                pushed.add('/new-releases');
                return const Scaffold(body: Text('New Releases Screen'));
              },
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp.router(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('New releases'), findsWidgets);
        expect(find.text('Show all'), findsOneWidget);
        await tester.tap(find.text('Show all'));
        await tester.pumpAndSettle();
        expect(pushed, ['/new-releases']);
      },
    );
  });

  group('HomeFeedLayout 4-zone reorganization', () {
    Future<void> pumpHomeLayout(
      WidgetTester tester, {
      required Size viewport,
      required HomeLayoutSize layoutSize,
    }) async {
      tester.view.physicalSize = viewport;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final trending = [_sampleSong('trd12345678', 'Trending Hit')];
      final newReleases = [_sampleAlbum('MPREb_1', 'Fresh Album')];
      final explore = ExploreResult(
        newReleases: newReleases,
        trending: trending,
        trendingTitle: 'Trending',
        trendingPlaylistId: 'OLAK5uy_trend',
      );
      final baseSections = [
        HomeSection(
          title: 'Quick picks',
          contents: [_sampleSong('qp1', 'Quick Song')],
        ),
        HomeSection(title: 'Trending', contents: trending),
        HomeSection(title: 'New releases', contents: newReleases),
        HomeSection(
          title: 'Editorial Picks',
          contents: [_sampleSong('ed1', 'Editorial Song')],
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            isOfflineProvider.overrideWithValue(false),
            activeWrappedYearProvider.overrideWithValue(null),
            recentHistoryProvider.overrideWith(
              (ref) => Stream.value(<HistoryModel>[]),
            ),
            homeRandomPlaylistsProvider.overrideWith((ref) async => const []),
            homeRandomArtistsProvider.overrideWith(
              (ref) async => [
                FollowedArtistModel(
                  artistId: 'UC_fav',
                  name: 'Fav Artist',
                  addedAt: DateTime(2025),
                ),
              ],
            ),
            homeRandomAlbumsProvider.overrideWith((ref) async => const []),
            homeExploreProvider.overrideWith((ref) async => explore),
            homeNewReleasesProvider.overrideWith((ref) async => newReleases),
            homeRandomNewReleasesProvider.overrideWith(
              (ref) async => newReleases,
            ),
            homeTrendingProvider.overrideWith((ref) async => trending),
            homeDiscoverProvider.overrideWith(
              (ref) async => [
                UpNextsDetails(
                  type: 'SONG',
                  videoId: 'disc1',
                  title: 'Picked Song',
                  artists: [ArtistBasic(artistId: 'UC1', name: 'Artist One')],
                  duration: 180,
                  thumbnails: const [],
                ),
              ],
            ),
            homeSimilarArtistsProvider.overrideWith(
              (ref) async => [
                ArtistDetailed(
                  type: 'ARTIST',
                  artistId: 'UC_sim',
                  name: 'Similar Artist',
                  thumbnails: const [],
                ),
              ],
            ),
            homeBaseResultProvider.overrideWith(
              (ref) async =>
                  BrowseHomeResult(chips: const [], sections: baseSections),
            ),
            homeBaseSectionsProvider.overrideWith((ref) async => baseSections),
            homeEditorialSectionsProvider.overrideWith(
              (ref) async => baseSections.sublist(1),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: HomeFeedLayout(
              metrics: HomeLayoutMetrics(
                layoutSize,
                contentWidth: viewport.width,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      'mobile orders Your music -> Explore -> For you and deduplicates Trending/New releases',
      (tester) async {
        await pumpHomeLayout(
          tester,
          viewport: const Size(400, 3200),
          layoutSize: HomeLayoutSize.mobile,
        );

        final yourMusicDy = tester.getTopLeft(find.text('Your music')).dy;
        final exploreDy = tester.getTopLeft(find.text('Explore')).dy;
        final forYouDy = tester.getTopLeft(find.text('For you')).dy;
        final pickedDy = tester.getTopLeft(find.text('Picked for you')).dy;
        final similarDy = tester.getTopLeft(find.text('Similar artists')).dy;

        expect(yourMusicDy, lessThan(exploreDy));
        expect(exploreDy, lessThan(forYouDy));
        expect(forYouDy, lessThan(pickedDy));
        expect(pickedDy, lessThan(similarDy));

        // Zone header "Explore" appears once (HomeExplore uses showTitle: false).
        expect(find.text('Explore'), findsOneWidget);
        // Editorial duplicates of Trending / New releases are suppressed
        // (horizontal chips beyond the 400px fold are offscreen, so only the
        // single Explore shelf title is mounted).
        expect(find.text('Editorial Picks'), findsOneWidget);
        expect(find.text('New releases'), findsOneWidget);
        expect(find.text('Trending'), findsOneWidget);
      },
    );

    testWidgets(
      'wide keeps Your artists and Similar artists side-by-side inside Your music',
      (tester) async {
        await pumpHomeLayout(
          tester,
          viewport: const Size(1440, 2600),
          layoutSize: HomeLayoutSize.wide,
        );

        final yourArtistsPos = tester.getTopLeft(find.text('Your artists'));
        final similarPos = tester.getTopLeft(find.text('Similar artists'));
        final exploreDy = tester.getTopLeft(find.text('Explore')).dy;

        expect((yourArtistsPos.dy - similarPos.dy).abs(), lessThan(4));
        expect(yourArtistsPos.dx, lessThan(similarPos.dx));
        expect(similarPos.dy, lessThan(exploreDy));
      },
    );
  });

  group('TvHomeScreen Trending shelf', () {
    testWidgets(
      'renders deduplicated TRENDING shelf only when base feed lacks it',
      (tester) async {
        tester.view.physicalSize = const Size(960, 540);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final trending = [_sampleSong('trd12345678', 'Trending Hit')];
        final explore = ExploreResult(
          trending: trending,
          trendingTitle: 'Trending',
          trendingPlaylistId: 'OLAK5uy_trend',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              isOfflineProvider.overrideWithValue(false),
              recentHistoryProvider.overrideWith(
                (ref) => Stream.value(<HistoryModel>[]),
              ),
              homeRandomPlaylistsProvider.overrideWith((ref) async => const []),
              homeRandomNewReleasesProvider.overrideWith(
                (ref) async => const [],
              ),
              homeExploreProvider.overrideWith((ref) async => explore),
              homeTrendingProvider.overrideWith((ref) async => trending),
              homeBaseResultProvider.overrideWith(
                (ref) async => BrowseHomeResult(
                  chips: const [],
                  sections: [
                    HomeSection(
                      title: 'Quick picks',
                      contents: [_sampleSong('qp1', 'Quick Song')],
                    ),
                  ],
                ),
              ),
              homeEditorialSectionsProvider.overrideWith(
                (ref) async => const [],
              ),
            ],
            child: const MaterialApp(
              locale: Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(body: TvHomeScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('TRENDING'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('TRENDING'), findsOneWidget);

        // When the base feed already includes Trending, do not duplicate it.
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              isOfflineProvider.overrideWithValue(false),
              recentHistoryProvider.overrideWith(
                (ref) => Stream.value(<HistoryModel>[]),
              ),
              homeRandomPlaylistsProvider.overrideWith((ref) async => const []),
              homeRandomNewReleasesProvider.overrideWith(
                (ref) async => const [],
              ),
              homeExploreProvider.overrideWith((ref) async => explore),
              homeTrendingProvider.overrideWith((ref) async => trending),
              homeBaseResultProvider.overrideWith(
                (ref) async => BrowseHomeResult(
                  chips: const [],
                  sections: [
                    HomeSection(
                      title: 'Quick picks',
                      contents: [_sampleSong('qp1', 'Quick Song')],
                    ),
                    HomeSection(title: 'Trending', contents: trending),
                  ],
                ),
              ),
              homeEditorialSectionsProvider.overrideWith(
                (ref) async => [
                  HomeSection(title: 'Trending', contents: trending),
                ],
              ),
            ],
            child: const MaterialApp(
              locale: Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(body: TvHomeScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('TRENDING'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('TRENDING'), findsOneWidget);
      },
    );
  });
}

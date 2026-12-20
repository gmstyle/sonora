import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonora/core/theme/app_theme.dart';
import 'package:sonora/domain/repositories/music_repository.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/presentation/features/artist/artist_featured_screen.dart';
import 'package:sonora/presentation/features/artist/artist_releases_screen.dart';
import 'package:sonora/presentation/features/artist/artist_screen.dart';
import 'package:sonora/presentation/features/artist/artist_sections.dart';
import 'package:sonora/presentation/features/artist/artist_videos_screen.dart';
import 'package:sonora/presentation/features/artist/providers/artist_provider.dart';
import 'package:sonora/presentation/features/artist/providers/artist_releases_provider.dart';
import 'package:sonora/presentation/features/browse_section/browse_section_screen.dart';
import 'package:sonora/presentation/features/browse_section/providers/browse_section_provider.dart';
import 'package:sonora/presentation/features/tv/widgets/tv_poster_card.dart';
import 'package:sonora/presentation/providers/android_tv_provider.dart';
import 'package:sonora/presentation/providers/connectivity_provider.dart';
import 'package:sonora/presentation/providers/download_provider.dart';
import 'package:sonora/presentation/providers/library_notifier.dart';
import 'package:sonora/presentation/providers/music_repository_provider.dart';
import 'package:sonora/presentation/providers/player_provider.dart';
import 'package:sonora/presentation/providers/youtube_account_provider.dart';

class _GuestAccount extends YoutubeAccountNotifier {
  @override
  YoutubeAccountState build() => const YoutubeAccountState(signedIn: false);
}

class _IdlePlayer extends PlayerNotifier {
  @override
  PlayerState build() => const PlayerState();
}

VideoDetailed _video(String id, String name) {
  return VideoDetailed(
    type: 'VIDEO',
    videoId: id,
    name: name,
    thumbnails: const [],
  );
}

PlaylistDetailed _playlist(String id, String name) {
  return PlaylistDetailed(
    type: 'PLAYLIST',
    playlistId: id,
    name: name,
    thumbnails: const [],
  );
}

ArtistFull _artist({
  List<VideoDetailed> topVideos = const [],
  List<VideoDetailed> livePerformances = const [],
  List<PlaylistDetailed> featuredOn = const [],
  List<PlaylistDetailed> playlistsByArtist = const [],
  ArtistBrowseMore? videosMore,
}) {
  return ArtistFull(
    artistId: 'UC1',
    name: 'Artist',
    type: 'ARTIST',
    thumbnails: const [],
    topSongs: const [],
    topAlbums: const [],
    topSingles: const [],
    topVideos: topVideos,
    livePerformances: livePerformances,
    featuredOn: featuredOn,
    playlistsByArtist: playlistsByArtist,
    similarArtists: const [],
    videosMore: videosMore,
  );
}

class _FakeMusicRepository extends Fake implements MusicRepository {
  late ArtistFull artist;
  BrowseHomeResult? morePage;
  List<VideoDetailed> legacyVideos = const [];
  final List<({String? browseId, String? params})> homeCalls = [];
  int legacyVideoCalls = 0;

  @override
  Future<ArtistFull> getArtist(String artistId) async => artist;

  @override
  Future<BrowseHomeResult> getHome({String? params, String? browseId}) async {
    homeCalls.add((browseId: browseId, params: params));
    return morePage ?? BrowseHomeResult(chips: const [], sections: const []);
  }

  @override
  Future<List<VideoDetailed>> getArtistVideos(String artistId) async {
    legacyVideoCalls++;
    return legacyVideos;
  }
}

void main() {
  test('artistVideosOnly removes live performances from topVideos', () {
    final artist = _artist(
      topVideos: [_video('v1', 'Official video'), _video('l1', 'Live 1')],
      livePerformances: [_video('l1', 'Live 1')],
    );

    expect(artistVideosOnly(artist).map((v) => v.videoId), ['v1']);
  });

  test('artistVideosOnly keeps legacy topVideos when live is absent', () {
    final artist = _artist(topVideos: [_video('v1', 'Official video')]);

    expect(artistVideosOnly(artist).map((v) => v.videoId), ['v1']);
  });

  test('artistFeaturedOnOnly removes playlists by artist', () {
    final artist = _artist(
      featuredOn: [_playlist('p1', 'Featured'), _playlist('p2', 'By artist')],
      playlistsByArtist: [_playlist('p2', 'By artist')],
    );

    expect(artistFeaturedOnOnly(artist).map((p) => p.playlistId), ['p1']);
  });

  test('artistFeaturedOnOnly keeps legacy featuredOn when split is absent', () {
    final artist = _artist(featuredOn: [_playlist('p1', 'Featured')]);

    expect(artistFeaturedOnOnly(artist).map((p) => p.playlistId), ['p1']);
  });

  test('artistBrowseMoreLocation encodes title and params', () {
    final location = artistBrowseMoreLocation(
      const ArtistBrowseMore(
        title: 'Live performances',
        browseId: 'MPAD123',
        params: 'ggMIegYIARoCAQI%3D',
      ),
    );

    expect(location, isNotNull);
    final uri = Uri.parse(location!);
    expect(uri.path, '/browse-section/MPAD123');
    expect(uri.queryParameters['title'], 'Live performances');
    expect(uri.queryParameters['params'], 'ggMIegYIARoCAQI%3D');
    expect(artistBrowseMoreLocation(null), isNull);
  });

  test('videosFromBrowseHome maps songs and videos with deduplication', () {
    final page = BrowseHomeResult(
      chips: const [],
      sections: [
        HomeSection(
          title: 'Videos',
          contents: [
            SongDetailed(
              type: 'VIDEO',
              videoId: 'v1',
              name: 'Song row',
              artists: [ArtistBasic(name: 'Artist')],
              duration: 200,
              playCount: '1M views',
              thumbnails: const [],
            ),
            _video('v2', 'Video row'),
            _video('v1', 'Duplicate'),
          ],
        ),
      ],
    );

    final videos = videosFromBrowseHome(page);
    expect(videos.map((v) => v.videoId), ['v1', 'v2']);
    expect(videos.first.name, 'Song row');
    expect(videos.first.viewCount, '1M views');
  });

  group('artistVideosProvider', () {
    test('uses videosMore browse target when available', () async {
      final repo = _FakeMusicRepository()
        ..artist = _artist(
          videosMore: const ArtistBrowseMore(
            title: 'Videos',
            browseId: 'VLPL_videos',
            params: 'ggM%3D',
          ),
        )
        ..morePage = BrowseHomeResult(
          chips: const [],
          sections: [
            HomeSection(
              title: 'Videos',
              contents: [_video('v1', 'Full video')],
            ),
          ],
        );
      final container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [musicRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final videos = await container.read(artistVideosProvider('UC1').future);

      expect(repo.homeCalls, [(browseId: 'VLPL_videos', params: 'ggM%3D')]);
      expect(repo.legacyVideoCalls, 0);
      expect(videos.map((v) => v.videoId), ['v1']);
    });

    test('falls back to legacy videos endpoint without more target', () async {
      final repo = _FakeMusicRepository()
        ..artist = _artist()
        ..legacyVideos = [_video('legacy', 'Legacy video')];
      final container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [musicRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final videos = await container.read(artistVideosProvider('UC1').future);

      expect(repo.homeCalls, isEmpty);
      expect(repo.legacyVideoCalls, 1);
      expect(videos.map((v) => v.videoId), ['legacy']);
    });
  });

  testWidgets('ArtistScreen renders dedicated live and playlist sections', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final artist = _artist(
      topVideos: [_video('v1', 'Official Video'), _video('l1', 'Live Take')],
      livePerformances: [_video('l1', 'Live Take')],
      featuredOn: [
        _playlist('p1', 'Featured Pick'),
        _playlist('p2', 'By Artist Pick'),
      ],
      playlistsByArtist: [_playlist('p2', 'By Artist Pick')],
    );

    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          isAndroidTvProvider.overrideWithValue(false),
          isOfflineProvider.overrideWithValue(false),
          youtubeAccountProvider.overrideWith(_GuestAccount.new),
          playerStateProvider.overrideWith(_IdlePlayer.new),
          downloadedIdsProvider.overrideWithValue(const <String>{}),
          followedArtistProvider.overrideWith((ref, _) => Stream.value(null)),
          artistProvider.overrideWith((ref, id) async => artist),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ArtistScreen(artistId: 'UC1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Live performances'), findsOneWidget);
    expect(find.text('Playlists by Artist'), findsOneWidget);
    expect(find.text('Featured On'), findsOneWidget);
    expect(find.text('Official Video'), findsOneWidget);
    expect(find.text('Live Take'), findsOneWidget);
    expect(find.text('By Artist Pick'), findsOneWidget);
    expect(find.text('Featured Pick'), findsOneWidget);
  });

  group('Android TV collection screen dispatch', () {
    Future<void> pumpTvScreen(
      WidgetTester tester, {
      required Widget child,
      required List<dynamic> overrides,
    }) async {
      tester.view.physicalSize = const Size(960, 540);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [
            isAndroidTvProvider.overrideWithValue(true),
            isOfflineProvider.overrideWithValue(false),
            playerStateProvider.overrideWith(_IdlePlayer.new),
            ...overrides.cast(),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: child,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('BrowseSectionScreen dispatches to TV grid', (tester) async {
      final album = AlbumDetailed(
        type: 'ALBUM',
        albumId: 'MPREb_1',
        playlistId: 'OLAK_1',
        name: 'TV Album',
        artists: [ArtistBasic(name: 'Artist', artistId: 'UC1')],
        thumbnails: const [],
        year: 2024,
      );
      await pumpTvScreen(
        tester,
        child: const BrowseSectionScreen(
          browseId: 'MPAD1',
          params: 'p1',
          title: 'Albums',
        ),
        overrides: [
          browseSectionProvider((browseId: 'MPAD1', params: 'p1')).overrideWith(
            (ref) async => BrowseHomeResult(
              chips: const [],
              sections: [
                HomeSection(title: 'Studio', contents: [album]),
              ],
            ),
          ),
        ],
      );

      expect(find.byType(AppBar), findsNothing);
      expect(find.byType(TvPosterCard), findsOneWidget);
      expect(find.text('TV Album'), findsOneWidget);
    });

    testWidgets('BrowseSectionScreen localizes TV empty state', (tester) async {
      await pumpTvScreen(
        tester,
        child: const BrowseSectionScreen(browseId: 'MPAD_EMPTY', title: 'More'),
        overrides: [
          browseSectionProvider((browseId: 'MPAD_EMPTY', params: null))
              .overrideWith(
                (ref) async =>
                    BrowseHomeResult(chips: const [], sections: const []),
              ),
        ],
      );

      expect(find.byType(AppBar), findsNothing);
      expect(find.text('No content available'), findsOneWidget);
    });

    testWidgets('ArtistReleasesScreen dispatches to TV grid', (tester) async {
      final album = AlbumDetailed(
        type: 'ALBUM',
        albumId: 'MPREb_rel',
        playlistId: 'OLAK_rel',
        name: 'Release One',
        artists: [ArtistBasic(name: 'Artist', artistId: 'UC1')],
        thumbnails: const [],
        year: 2023,
      );
      await pumpTvScreen(
        tester,
        child: const ArtistReleasesScreen(
          artistId: 'UC1',
          kind: ArtistReleaseKind.albums,
          artistName: 'Artist',
        ),
        overrides: [
          artistReleasesProvider((
            artistId: 'UC1',
            kind: ArtistReleaseKind.albums,
          )).overrideWith((ref) async => [album]),
        ],
      );

      expect(find.byType(AppBar), findsNothing);
      expect(find.byType(TvPosterCard), findsOneWidget);
      expect(find.text('Release One'), findsOneWidget);
    });

    testWidgets('ArtistVideosScreen dispatches to TV grid', (tester) async {
      await pumpTvScreen(
        tester,
        child: const ArtistVideosScreen(artistId: 'UC1', artistName: 'Artist'),
        overrides: [
          artistVideosProvider('UC1')
              .overrideWith((ref) async => [_video('vid1', 'TV Music Video')]),
        ],
      );

      expect(find.byType(AppBar), findsNothing);
      expect(find.byType(TvPosterCard), findsOneWidget);
      expect(find.text('TV Music Video'), findsOneWidget);
    });

    testWidgets('ArtistFeaturedScreen dispatches to TV grid', (tester) async {
      final artist = _artist(
        featuredOn: [
          _playlist('p1', 'TV Featured Playlist'),
          _playlist('p2', 'By Artist'),
        ],
        playlistsByArtist: [_playlist('p2', 'By Artist')],
      );
      await pumpTvScreen(
        tester,
        child: const ArtistFeaturedScreen(
          artistId: 'UC1',
          artistName: 'Artist',
        ),
        overrides: [artistProvider('UC1').overrideWith((ref) async => artist)],
      );

      expect(find.byType(AppBar), findsNothing);
      expect(find.byType(TvPosterCard), findsOneWidget);
      expect(find.text('TV Featured Playlist'), findsOneWidget);
      expect(find.text('By Artist'), findsNothing);
    });
  });
}

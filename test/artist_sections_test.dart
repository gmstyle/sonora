import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonora/domain/repositories/music_repository.dart';
import 'package:sonora/presentation/features/artist/artist_sections.dart';
import 'package:sonora/presentation/features/artist/providers/artist_provider.dart';
import 'package:sonora/presentation/providers/music_repository_provider.dart';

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
}

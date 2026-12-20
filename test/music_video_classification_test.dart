import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonora/domain/models/media_quality.dart';
import 'package:sonora/domain/models/queue_track.dart';
import 'package:sonora/domain/repositories/music_repository.dart';
import 'package:sonora/domain/usecases/player/play_album_use_case.dart';
import 'package:sonora/domain/usecases/player/play_playlist_use_case.dart';
import 'package:sonora/domain/usecases/player/play_video_id_use_case.dart';
import 'package:sonora/domain/usecases/player/start_radio_use_case.dart';

class _FakeMusicRepository extends Fake implements MusicRepository {
  WatchPlaylistResult? watchResult;
  SongFull Function(String videoId)? onGetSong;
  VideoFull Function(String videoId)? onGetVideo;

  @override
  Future<String> getStreamUrl(String videoId, {MediaQuality? quality}) async =>
      'https://example.com/stream/$videoId';

  @override
  Future<WatchPlaylistResult> getWatchPlaylist({
    String? videoId,
    String? playlistId,
    bool radio = false,
    bool shuffle = false,
    String? params,
  }) async {
    return watchResult ?? WatchPlaylistResult(tracks: const []);
  }

  @override
  Future<SongFull> getSong(String videoId) async {
    if (onGetSong != null) return onGetSong!(videoId);
    throw Exception('getSong unavailable');
  }

  @override
  Future<VideoFull> getVideo(String videoId) async {
    if (onGetVideo != null) return onGetVideo!(videoId);
    throw Exception('getVideo unavailable');
  }
}

class _StubPlayVideoIdUseCase extends PlayVideoIdUseCase {
  _StubPlayVideoIdUseCase(MusicRepository repo)
    : super(repo, null, () => false, () async => false);

  @override
  Future<String> resolveUrl(String videoId) async =>
      'https://example.com/stream/$videoId';
}

void main() {
  group('Music video vs song classification', () {
    test(
      'PlayPlaylistUseCase preserves SONG vs VIDEO from VideoDetailed.type',
      () async {
        final repo = _FakeMusicRepository();
        final useCase = PlayPlaylistUseCase(_StubPlayVideoIdUseCase(repo));

        final items = await useCase.execute([
          VideoDetailed(
            type: 'SONG',
            videoId: 'song1111111',
            name: 'Audio Track',
            artists: [ArtistBasic(name: 'Artist')],
            duration: 200,
            thumbnails: const [],
            musicVideoType: 'MUSIC_VIDEO_TYPE_ATV',
          ),
          VideoDetailed(
            type: 'VIDEO',
            videoId: 'vid11111111',
            name: 'Official MV',
            artists: [ArtistBasic(name: 'Artist')],
            duration: 210,
            thumbnails: const [],
            musicVideoType: 'MUSIC_VIDEO_TYPE_OMV',
          ),
        ], playIndex: -1);

        expect(items, hasLength(2));
        expect(QueueTrack.fromMediaItem(items[0]).isVideo, isFalse);
        expect(QueueTrack.fromMediaItem(items[1]).isVideo, isTrue);
      },
    );

    test(
      'PlayAlbumUseCase preserves VIDEO for OMV tracks and SONG for ATV tracks',
      () async {
        final repo = _FakeMusicRepository();
        final useCase = PlayAlbumUseCase(_StubPlayVideoIdUseCase(repo));

        final items = await useCase.execute([
          SongDetailed(
            type: 'SONG',
            videoId: 'song2222222',
            name: 'Album Song',
            artists: [ArtistBasic(name: 'Artist')],
            duration: 180,
            thumbnails: const [],
            musicVideoType: 'MUSIC_VIDEO_TYPE_ATV',
          ),
          SongDetailed(
            type: 'VIDEO',
            videoId: 'vid22222222',
            name: 'Album OMV',
            artists: [ArtistBasic(name: 'Artist')],
            duration: 195,
            thumbnails: const [],
            musicVideoType: 'MUSIC_VIDEO_TYPE_OMV',
          ),
        ], playIndex: -1);

        expect(items, hasLength(2));
        expect(QueueTrack.fromMediaItem(items[0]).isVideo, isFalse);
        expect(QueueTrack.fromMediaItem(items[1]).isVideo, isTrue);
      },
    );

    test(
      'StartRadioUseCase maps WatchTrack musicVideoType into isVideo',
      () async {
        final repo = _FakeMusicRepository()
          ..watchResult = WatchPlaylistResult(
            tracks: [
              WatchTrack(
                videoId: 'seed1111111',
                title: 'Seed',
                artists: [ArtistBasic(name: 'Artist')],
                duration: 180,
                thumbnails: const [],
                musicVideoType: 'MUSIC_VIDEO_TYPE_ATV',
              ),
              WatchTrack(
                videoId: 'omv11111111',
                title: 'Radio Video',
                artists: [ArtistBasic(name: 'Artist')],
                duration: 200,
                thumbnails: const [],
                musicVideoType: 'MUSIC_VIDEO_TYPE_OMV',
              ),
              WatchTrack(
                videoId: 'atv11111111',
                title: 'Radio Song',
                artists: [ArtistBasic(name: 'Artist')],
                duration: 190,
                thumbnails: const [],
                musicVideoType: 'MUSIC_VIDEO_TYPE_ATV',
              ),
            ],
          );
        final useCase = StartRadioUseCase(repo, _StubPlayVideoIdUseCase(repo));

        final result = await useCase.execute(
          'seed1111111',
          resolveFirstUrl: false,
        );

        expect(QueueTrack.fromMediaItem(result.firstItem).isVideo, isTrue);
        expect(result.remaining, hasLength(1));
        expect(result.remaining.first.type, 'SONG');
        expect(result.remaining.first.musicVideoType, 'MUSIC_VIDEO_TYPE_ATV');
        final pending = useCase.toPendingItems(result.remaining);
        expect(QueueTrack.fromMediaItem(pending.first).isVideo, isFalse);
      },
    );

    test('PlayVideoIdUseCase respects song.type and video.type when hint is omitted', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final repo = _FakeMusicRepository()
        ..onGetSong = (id) {
          if (id == 'omvSong1111') {
            return SongFull(
              type: 'VIDEO',
              videoId: id,
              name: 'Official MV',
              artists: [ArtistBasic(name: 'Artist')],
              duration: 200,
              thumbnails: const [],
              formats: const [],
              adaptiveFormats: const [],
              musicVideoType: 'MUSIC_VIDEO_TYPE_OMV',
            );
          }
          throw Exception('fallback to getVideo');
        }
        ..onGetVideo = (id) => VideoFull(
          type: 'SONG',
          videoId: id,
          name: 'Audio Fallback',
          artists: [ArtistBasic(name: 'Artist')],
          duration: 180,
          thumbnails: const [],
          unlisted: false,
          familySafe: true,
          paid: false,
          tags: const [],
          musicVideoType: 'MUSIC_VIDEO_TYPE_ATV',
        );

      final useCase = _StubPlayVideoIdUseCase(repo);

      final omvItem = await useCase.execute('omvSong1111');
      expect(QueueTrack.fromMediaItem(omvItem).isVideo, isTrue);

      final atvFallbackItem = await useCase.execute('atvVid11111');
      expect(QueueTrack.fromMediaItem(atvFallbackItem).isVideo, isFalse);
    });
  });
}

import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sonora/domain/models/queue_playback_meta.dart';
import 'package:sonora/domain/models/queue_section.dart';
import 'package:sonora/domain/models/queue_track.dart';
import 'package:sonora/domain/models/restored_queue_entry.dart';
import 'package:sonora/domain/repositories/queue_repository.dart';
import 'package:sonora/domain/usecases/player/play_video_id_use_case.dart';
import 'package:sonora/presentation/features/player/playback_engine.dart';
import 'package:sonora/presentation/features/player/playback_restore_controller.dart';
import 'package:sonora/presentation/features/player/playback_state_publisher.dart';
import 'package:sonora/presentation/features/player/queue_controller.dart';
import 'package:sonora/presentation/features/player/track_url_resolver.dart';

import 'helpers/fake_playback_engine.dart';

class _ThrowingOpenEngine extends FakePlaybackEngine {
  @override
  Future<void> open(
    List<EngineMedia> medias, {
    int index = 0,
    bool play = true,
    Duration position = Duration.zero,
  }) async {
    throw TimeoutException('open timed out');
  }
}

class _FakeRestoreQueueRepo extends Fake implements QueueRepository {
  final List<RestoredQueueEntry> entries;
  final QueuePlaybackMeta meta;

  _FakeRestoreQueueRepo(this.entries, this.meta);

  @override
  Future<List<RestoredQueueEntry>> restoreQueueWithSections() async => entries;

  @override
  Future<QueuePlaybackMeta> restoreMeta() async => meta;
}

class _FakePlayVideoIdUseCase extends Fake implements PlayVideoIdUseCase {
  @override
  Future<String> resolveUrl(String videoId) async =>
      'http://127.0.0.1:9999/stream?videoId=$videoId';
}

class _FakeUrlResolver extends Fake implements TrackUrlResolver {
  int lookaheadCalls = 0;

  @override
  Future<void> resolvePendingItems(int currentIndex) async {
    lookaheadCalls++;
  }
}

void main() {
  group('PlaybackRestoreController.keepLocalUrlOnRestore', () {
    test('rejects muxed media-cache files (audio-only restore)', () async {
      final cacheDir = Directory(
        '${Directory.systemTemp.path}/sonora_media_cache',
      );
      await cacheDir.create(recursive: true);
      final file = File('${cacheDir.path}/vid_restore_test.mp4');
      await file.writeAsBytes(const [1, 2, 3]);
      addTearDown(() async {
        if (await file.exists()) await file.delete();
      });

      final track = QueueTrack(
        videoId: 'vid',
        title: 'Video',
        isVideo: true,
        url: file.uri.toString(),
      );
      expect(PlaybackRestoreController.keepLocalUrlOnRestore(track), isFalse);
    });

    test('keeps audio webm media-cache for catalog video tracks', () async {
      final cacheDir = Directory(
        '${Directory.systemTemp.path}/sonora_media_cache',
      );
      await cacheDir.create(recursive: true);
      final file = File('${cacheDir.path}/vid_audio_restore.webm');
      await file.writeAsBytes(const [1, 2, 3]);
      addTearDown(() async {
        if (await file.exists()) await file.delete();
      });

      final track = QueueTrack(
        videoId: 'vid',
        title: 'Video',
        isVideo: true,
        url: file.uri.toString(),
      );
      expect(PlaybackRestoreController.keepLocalUrlOnRestore(track), isTrue);
    });

    test('keeps media-cache files for audio tracks', () async {
      final cacheDir = Directory(
        '${Directory.systemTemp.path}/sonora_media_cache',
      );
      await cacheDir.create(recursive: true);
      final file = File('${cacheDir.path}/song_restore_test.webm');
      await file.writeAsBytes(const [1, 2, 3]);
      addTearDown(() async {
        if (await file.exists()) await file.delete();
      });

      final track = QueueTrack(
        videoId: 'song',
        title: 'Song',
        url: file.uri.toString(),
      );
      expect(PlaybackRestoreController.keepLocalUrlOnRestore(track), isTrue);
    });

    test('rejects video-only cache even when sibling audio exists', () async {
      final cacheDir = Directory(
        '${Directory.systemTemp.path}/sonora_media_cache',
      );
      await cacheDir.create(recursive: true);
      final video = File('${cacheDir.path}/vid_pair_restore.v.mp4');
      final audio = File('${cacheDir.path}/vid_pair_restore.webm');
      await video.writeAsBytes(const [1, 2, 3]);
      await audio.writeAsBytes(const [4, 5, 6]);
      addTearDown(() async {
        if (await video.exists()) await video.delete();
        if (await audio.exists()) await audio.delete();
      });

      final track = QueueTrack(
        videoId: 'vid',
        title: 'Video',
        isVideo: true,
        url: video.uri.toString(),
      );
      expect(PlaybackRestoreController.keepLocalUrlOnRestore(track), isFalse);
    });

    test('rejects video-only cache without sibling audio', () {
      const track = QueueTrack(
        videoId: 'vid',
        title: 'Video',
        isVideo: true,
        url: 'file:///tmp/sonora_media_cache/vid_orphan.v.mp4',
      );
      expect(PlaybackRestoreController.keepLocalUrlOnRestore(track), isFalse);
    });

    test('rejects non-file URLs', () {
      const track = QueueTrack(
        videoId: 'vid',
        title: 'Remote',
        url: 'https://googlevideo.com/v',
      );
      expect(PlaybackRestoreController.keepLocalUrlOnRestore(track), isFalse);
    });
  });

  group('PlaybackRestoreController.ensureReady', () {
    test('returns to RestoreStatus.ready and skips lookahead when engine.open fails', () async {
      SharedPreferences.setMockInitialValues({
        'post_queue_split_done': true,
        'restore_queue': true,
      });
      final prefs = await SharedPreferences.getInstance();
      final engine = _ThrowingOpenEngine();
      final queueRepo = _FakeRestoreQueueRepo(
        [
          const RestoredQueueEntry(
            track: QueueTrack(videoId: 'vid12345678', title: 'Track 1'),
            section: QueueSection.user,
          ),
        ],
        const QueuePlaybackMeta(
          currentIndex: 0,
          currentVideoId: 'vid12345678',
          position: Duration(seconds: 12),
        ),
      );
      var playbackState = PlaybackState();
      final queueController = QueueController(
        engine: engine,
        queueRepo: queueRepo,
        getQueue: () => const [],
        getShuffleMode: () => AudioServiceShuffleMode.none,
        getRepeatMode: () => AudioServiceRepeatMode.none,
        updateQueueStream: (_) {},
      );
      final statePublisher = PlaybackStatePublisher(
        engine: engine,
        getPlaybackState: () => playbackState,
        setPlaybackState: (s) => playbackState = s,
        isRestoring: () => false,
        isResolving: () => queueController.isResolvingItem,
        savedPosition: () => Duration.zero,
        isLiked: () => false,
        onBecameReady: () {},
      );
      final urlResolver = _FakeUrlResolver();
      final statuses = <RestoreStatus>[];

      final controller = PlaybackRestoreController(
        engine: engine,
        prefs: prefs,
        queueRepo: queueRepo,
        queueController: queueController,
        urlResolver: urlResolver,
        statePublisher: statePublisher,
        playVideoIdUseCase: _FakePlayVideoIdUseCase(),
        setUserWantsPlaying: (_) {},
        emitMediaItem: (_) {},
        applyShuffleMode: (_) async {},
        applyRepeatMode: (_) async {},
        updateQueueStream: (_) {},
        setIsStopping: (_) {},
      );
      addTearDown(controller.dispose);
      final sub = controller.restoreStatusStream.listen(statuses.add);
      addTearDown(sub.cancel);

      await controller.ensureReady();
      await Future<void>.delayed(Duration.zero);

      expect(controller.currentRestoreStatus, RestoreStatus.ready);
      expect(controller.isRestoring, isFalse);
      expect(queueController.isResolvingItem, isFalse);
      expect(statuses, [RestoreStatus.restoring, RestoreStatus.ready]);
      expect(urlResolver.lookaheadCalls, 0);
    });
  });
}

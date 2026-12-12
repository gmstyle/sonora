import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonora/data/services/media_cache_service.dart';

void main() {
  late Directory cacheDir;
  final cache = MediaCacheService.instance;

  setUp(() async {
    cacheDir = await Directory.systemTemp.createTemp('sonora_cache_test_');
    cache.debugCacheDir = cacheDir;
    cache.debugMaxCacheSizeBytes = null;
  });

  tearDown(() async {
    cache.debugCacheDir = null;
    cache.debugMaxCacheSizeBytes = null;
    cache.maxCacheSizeBytes = 1024 * 1024 * 1024;
    if (await cacheDir.exists()) {
      await cacheDir.delete(recursive: true);
    }
  });

  Future<File> writeCache(String name, {int bytes = 8}) async {
    final file = File('${cacheDir.path}/$name');
    await file.writeAsBytes(List<int>.filled(bytes, 1));
    return file;
  }

  group('getCachedHit / getCachedFileUri', () {
    test('returns only audio-only, never .v.* or muxed', () async {
      await writeCache('vid.webm');
      await writeCache('vid.v.mp4');
      await writeCache('vid.mp4');

      final hit = await cache.getCachedHit('vid');
      expect(hit, isNotNull);
      expect(hit!.primaryUri, contains('vid.webm'));

      final uri = await cache.getCachedFileUri('vid');
      expect(uri, contains('vid.webm'));
      expect(uri, isNot(contains('.v.')));
      expect(uri, isNot(contains('vid.mp4')));
    });

    test('is a miss when only muxed or video-only exist', () async {
      await writeCache('vid.v.mp4');
      await writeCache('vid.mp4');

      expect(await cache.getCachedHit('vid'), isNull);
      expect(await cache.getCachedFileUri('vid'), isNull);
    });

    test('pair leftovers still yield the audio-only sibling', () async {
      await writeCache('vid.v.mp4');
      await writeCache('vid.webm');

      final hit = await cache.getCachedHit('vid');
      expect(hit!.primaryUri, contains('vid.webm'));
      expect(await cache.getCachedFileUri('vid'), contains('vid.webm'));
    });

    test('audio-only exists without video is still an audio hit', () async {
      await writeCache('song.webm');

      final hit = await cache.getCachedHit('song');
      expect(hit!.primaryUri, contains('song.webm'));
    });

    test(
      'deletes poisoned playlist file and falls back to valid mp3 sibling',
      () async {
        final poisoned = File('${cacheDir.path}/pois.webm');
        await poisoned.writeAsString('#EXTM3U\n#EXT-X-VERSION:3\n');
        await writeCache('pois.mp3');

        final hit = await cache.getCachedHit('pois');
        expect(await poisoned.exists(), isFalse);
        expect(hit, isNotNull);
        expect(hit!.primaryUri, contains('pois.mp3'));
      },
    );

    test(
      'rejects invalid videoId containing path separators or traversal',
      () async {
        await writeCache('safe.webm');
        expect(await cache.getCachedHit('../safe'), isNull);
        expect(await cache.getCachedHit('a/b'), isNull);
        expect(await cache.getCachedHit(r'a\b'), isNull);
        expect(await cache.getCachedHit(''), isNull);
      },
    );
  });

  group('LRU sibling rules', () {
    test('evicting audio-only also deletes the video-only sibling', () async {
      final audio = await writeCache('old.webm', bytes: 100);
      final video = await writeCache('old.v.mp4', bytes: 100);
      final other = await writeCache('keep.mp3', bytes: 100);
      final old = DateTime.now().subtract(const Duration(hours: 2));
      final mid = DateTime.now().subtract(const Duration(hours: 1));
      final recent = DateTime.now();
      await audio.setLastModified(old);
      await video.setLastModified(mid);
      await other.setLastModified(recent);

      cache.debugMaxCacheSizeBytes = 150;
      await cache.debugEnforceSizeLimit();

      expect(await audio.exists(), isFalse);
      expect(await video.exists(), isFalse);
      expect(await other.exists(), isTrue);
    });

    test('evicting video-only leaves the audio-only sibling', () async {
      final video = await writeCache('clip.v.mp4', bytes: 100);
      final audio = await writeCache('clip.webm', bytes: 100);
      final other = await writeCache('other.mp3', bytes: 100);
      final old = DateTime.now().subtract(const Duration(hours: 2));
      final mid = DateTime.now().subtract(const Duration(hours: 1));
      final recent = DateTime.now();
      await video.setLastModified(old);
      await audio.setLastModified(mid);
      await other.setLastModified(recent);

      cache.debugMaxCacheSizeBytes = 250;
      await cache.debugEnforceSizeLimit();

      expect(await video.exists(), isFalse);
      expect(await audio.exists(), isTrue);
      expect(await other.exists(), isTrue);
    });

    test('evicting muxed mp4 deletes only that file', () async {
      final muxed = await writeCache('mix.mp4', bytes: 100);
      final audio = await writeCache('mix.webm', bytes: 100);
      final old = DateTime.now().subtract(const Duration(hours: 2));
      final recent = DateTime.now();
      await muxed.setLastModified(old);
      await audio.setLastModified(recent);

      cache.debugMaxCacheSizeBytes = 150;
      await cache.debugEnforceSizeLimit();

      expect(await muxed.exists(), isFalse);
      expect(await audio.exists(), isTrue);
    });

    test(
      'setMaxCacheSizeBytes lowers the cap and evicts without wipe',
      () async {
        final old = await writeCache('old.webm', bytes: 100);
        final keep = await writeCache('keep.webm', bytes: 100);
        await old.setLastModified(
          DateTime.now().subtract(const Duration(hours: 2)),
        );
        await keep.setLastModified(DateTime.now());

        await cache.setMaxCacheSizeBytes(150);

        expect(await old.exists(), isFalse);
        expect(await keep.exists(), isTrue);
        expect(cache.maxCacheSizeBytes, 150);
      },
    );
  });

  group('concurrency & cancellation', () {
    test(
      'deduplicates concurrent downloadAudioToCache calls for same videoId',
      () async {
        final gate = Completer<void>();
        var writeCalls = 0;

        final first = cache.downloadAudioToCache(
          videoId: 'race1',
          extension: 'webm',
          write: (tempPath, token) async {
            writeCalls++;
            await gate.future;
            await File(tempPath).writeAsBytes([1, 2, 3, 4]);
          },
        );

        // Registered synchronously before any await.
        expect(cache.inFlightDownloads, contains('race1'));

        final second = cache.downloadAudioToCache(
          videoId: 'race1',
          extension: 'webm',
          write: (tempPath, token) async {
            writeCalls++;
            await File(tempPath).writeAsBytes([9, 9, 9, 9]);
          },
        );

        await second;
        gate.complete();
        await first;

        expect(writeCalls, 1);
        expect(cache.inFlightDownloads, isNot(contains('race1')));
        final finalFile = File('${cacheDir.path}/race1.webm');
        expect(await finalFile.exists(), isTrue);
        expect(await finalFile.readAsBytes(), orderedEquals([1, 2, 3, 4]));
      },
    );

    test(
      'cancelDownload cancels original download even after duplicate attempt',
      () async {
        final started = Completer<void>();
        final gate = Completer<void>();
        CancelToken? observedToken;

        final first = cache.downloadAudioToCache(
          videoId: 'cancel1',
          extension: 'webm',
          write: (tempPath, token) async {
            observedToken = token;
            await File(tempPath).writeAsBytes([5, 6]);
            started.complete();
            await gate.future;
          },
        );

        // Duplicate call must not overwrite the original cancel token.
        await cache.downloadAudioToCache(
          videoId: 'cancel1',
          extension: 'webm',
          write: (_, _) async {},
        );

        await started.future;
        cache.cancelDownload('cancel1');
        expect(observedToken?.isCancelled, isTrue);

        gate.complete();
        await first;

        expect(await File('${cacheDir.path}/cancel1.webm').exists(), isFalse);
        final leftovers = cacheDir
            .listSync()
            .whereType<File>()
            .where((f) => f.path.contains('cancel1'))
            .toList();
        expect(leftovers, isEmpty);
      },
    );

    test('promoteFileToCache guards against concurrent promotions and downloads', () async {
      final sourceDir = await Directory.systemTemp.createTemp('sonora_src_');
      addTearDown(() async {
        if (await sourceDir.exists()) await sourceDir.delete(recursive: true);
      });
      final source1 = File('${sourceDir.path}/s1.webm');
      final source2 = File('${sourceDir.path}/s2.webm');
      await source1.writeAsBytes([10, 20, 30]);
      await source2.writeAsBytes([99, 99, 99]);

      // Two concurrent promoteFileToCache calls: first registers synchronously.
      final p1 = cache.promoteFileToCache(
        videoId: 'promo1',
        extension: 'webm',
        sourceFile: source1,
      );
      expect(cache.inFlightDownloads, contains('promo1'));

      final p2 = cache.promoteFileToCache(
        videoId: 'promo1',
        extension: 'webm',
        sourceFile: source2,
      );
      var downloadCalled = false;
      final dl = cache.downloadAudioToCache(
        videoId: 'promo1',
        extension: 'webm',
        write: (_, _) async {
          downloadCalled = true;
        },
      );

      await Future.wait([p1, p2, dl]);
      expect(downloadCalled, isFalse);
      expect(cache.inFlightDownloads, isNot(contains('promo1')));
      final finalFile = File('${cacheDir.path}/promo1.webm');
      expect(await finalFile.exists(), isTrue);
      expect(await finalFile.readAsBytes(), orderedEquals([10, 20, 30]));
    });

    test(
      'clearCache cancels in-flight download without breaking a subsequent one',
      () async {
        final firstStarted = Completer<void>();
        final firstRelease = Completer<void>();
        final secondStarted = Completer<void>();
        final secondRelease = Completer<void>();

        final first = cache.downloadAudioToCache(
          videoId: 'clear1',
          extension: 'webm',
          write: (tempPath, token) async {
            await File(tempPath).writeAsBytes([1, 1, 1]);
            firstStarted.complete();
            await firstRelease.future;
          },
        );

        await firstStarted.future;
        await cache.clearCache();

        // Start a fresh download for the same videoId while the cancelled one
        // has not yet exited its finally block.
        final second = cache.downloadAudioToCache(
          videoId: 'clear1',
          extension: 'webm',
          write: (tempPath, token) async {
            secondStarted.complete();
            await secondRelease.future;
            await File(tempPath).writeAsBytes([2, 2, 2, 2]);
          },
        );

        await secondStarted.future;
        firstRelease.complete();
        await first;

        // Old finally must NOT have removed the new download's entry.
        expect(cache.inFlightDownloads, contains('clear1'));

        secondRelease.complete();
        await second;

        expect(cache.inFlightDownloads, isNot(contains('clear1')));
        final finalFile = File('${cacheDir.path}/clear1.webm');
        expect(await finalFile.exists(), isTrue);
        expect(await finalFile.readAsBytes(), orderedEquals([2, 2, 2, 2]));
      },
    );
  });
}

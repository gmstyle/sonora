import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:http_parser/http_parser.dart';
import 'package:sonora/data/datasources/remote/stream_datasource.dart';
import 'package:sonora/data/services/local_audio_proxy_server.dart';
import 'package:sonora/data/services/media_cache_service.dart';
import 'package:sonora/domain/models/media_quality.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

SabrAudioStreamInfo _makeSabrStream({
  required String videoId,
  required int clientNameId,
  required int totalBytes,
  String url = 'https://rr1.googlevideo.com/videoplayback?id=1',
}) {
  final bootstrap = SabrBootstrap(
    videoId: videoId,
    serverAbrStreamingUrl: url,
    videoPlaybackUstreamerConfig: Uint8List.fromList([1, 2, 3]),
    clientNameId: clientNameId,
    clientVersion: '1.0',
    audioFormat: const SabrFormatId(251, lastModified: 1700000),
    discardVideoFormat: const SabrFormatId(160, lastModified: 1700000),
    discardVideoHeight: 144,
    durationMs: 10000,
    contentLengthBytes: totalBytes,
    mimeType: 'audio/webm',
  );
  return SabrAudioStreamInfo(
    VideoId(videoId),
    251,
    Uri.parse(url),
    StreamContainer.webM,
    FileSize(totalBytes),
    Bitrate(128000),
    'opus',
    'medium',
    const [],
    MediaType('audio', 'webm'),
    null,
    bootstrap,
    const Duration(seconds: 10),
  );
}

class _FakeSabrStream extends Fake implements SabrStream {
  final Stream<SabrChunk> Function() _chunksFactory;

  _FakeSabrStream(this._chunksFactory);

  @override
  Stream<SabrChunk> chunks() => _chunksFactory();
}

class MockStreamDatasource extends StreamDatasource {
  bool invalidateCalled = false;
  int invalidatePoTokenCalls = 0;
  MediaQuality? lastAudioQuality;

  final List<
    ({bool bypassCache, bool skipWebRemix, bool skipSabr, bool refreshPoToken})
  >
  selectionCalls = [];
  Future<PlaybackUrlPlan> Function(
    String videoId, {
    MediaQuality? audioQuality,
    bool bypassCache,
    bool skipWebRemix,
    bool skipSabr,
  })?
  onEnsureSelection;
  SabrStream Function(SabrAudioStreamInfo stream)? onOpenSabrStream;

  @override
  Future<PlaybackUrlPlan> ensurePlaybackSelection(
    String videoId, {
    MediaQuality? audioQuality,
    bool bypassCache = false,
    bool skipWebRemix = false,
    bool skipSabr = false,
    bool refreshPoToken = false,
    int attempt = 1,
  }) async {
    lastAudioQuality = audioQuality;
    selectionCalls.add((
      bypassCache: bypassCache,
      skipWebRemix: skipWebRemix,
      skipSabr: skipSabr,
      refreshPoToken: refreshPoToken,
    ));
    if (onEnsureSelection != null) {
      return onEnsureSelection!(
        videoId,
        audioQuality: audioQuality,
        bypassCache: bypassCache,
        skipWebRemix: skipWebRemix,
        skipSabr: skipSabr,
      );
    }
    return const PlaybackUrlPlan(
      primaryUrl: 'http://example.com/test_stream.mp3',
    );
  }

  @override
  Future<String> getStreamUrl(
    String videoId, {
    MediaQuality? audioQuality,
    bool bypassCache = false,
  }) async {
    final plan = await ensurePlaybackSelection(
      videoId,
      audioQuality: audioQuality,
      bypassCache: bypassCache,
    );
    return plan.primaryUrl;
  }

  @override
  SabrAudioStreamInfo? cachedSabrStream(
    String videoId, {
    MediaQuality? audioQuality,
  }) => null;

  @override
  SabrStream openSabrStream(
    SabrAudioStreamInfo stream, {
    int initialPlayerTimeMs = 0,
    int Function()? playbackPositionMs,
  }) {
    if (onOpenSabrStream != null) {
      return onOpenSabrStream!(stream);
    }
    return super.openSabrStream(
      stream,
      initialPlayerTimeMs: initialPlayerTimeMs,
      playbackPositionMs: playbackPositionMs,
    );
  }

  @override
  void invalidatePoTokenSession() {
    invalidatePoTokenCalls++;
    super.invalidatePoTokenSession();
  }

  @override
  void invalidateCache(String videoId) {
    invalidateCalled = true;
    super.invalidateCache(videoId);
  }
}

class _SabrCapableMockStreamDatasource extends MockStreamDatasource {
  SabrAudioStreamInfo? activeSabr;

  @override
  Future<PlaybackUrlPlan> ensurePlaybackSelection(
    String videoId, {
    MediaQuality? audioQuality,
    bool bypassCache = false,
    bool skipWebRemix = false,
    bool skipSabr = false,
    bool refreshPoToken = false,
    int attempt = 1,
  }) async {
    final plan = await super.ensurePlaybackSelection(
      videoId,
      audioQuality: audioQuality,
      bypassCache: bypassCache,
      skipWebRemix: skipWebRemix,
      skipSabr: skipSabr,
      refreshPoToken: refreshPoToken,
      attempt: attempt,
    );
    activeSabr = plan.sabrStream;
    return plan;
  }

  @override
  SabrAudioStreamInfo? cachedSabrStream(
    String videoId, {
    MediaQuality? audioQuality,
  }) => activeSabr;
}

void main() {
  group('LocalAudioProxyServer', () {
    late MockStreamDatasource mockStreamDs;
    late LocalAudioProxyServer proxyServer;
    late HttpClient httpClient;

    setUp(() async {
      mockStreamDs = MockStreamDatasource();
      proxyServer = LocalAudioProxyServer(streamDatasource: mockStreamDs);
      await proxyServer.start();
      httpClient = HttpClient();
    });

    tearDown(() async {
      httpClient.close();
      await proxyServer.stop();
    });

    test('Server starts on ephemeral loopback port with LAN cast disabled', () {
      expect(proxyServer.isRunning, isTrue);
      expect(proxyServer.port, greaterThan(0));
      expect(proxyServer.isLanCastEnabled, isFalse);
      expect(proxyServer.castPort, 0);
      expect(
        proxyServer.streamBaseUrl,
        equals('http://127.0.0.1:${proxyServer.port}'),
      );
    });

    test('getStreamUrlForVideo generates signed local URL', () {
      final videoId = 'test_vid_123';
      final url = proxyServer.getStreamUrlForVideo(videoId);
      final uri = Uri.parse(url);
      expect(uri.scheme, 'http');
      expect(uri.host, '127.0.0.1');
      expect(uri.port, proxyServer.port);
      expect(uri.path, '/stream');
      expect(uri.queryParameters['videoId'], videoId);
      expect(uri.queryParameters['qa'], 'high');
      expect(uri.queryParameters['sig'], isNotEmpty);
      expect(url, contains('/stream?videoId=$videoId&qa=high&sig='));
    });

    test('getStreamUrlForVideo includes audio quality and signature only', () {
      final url = proxyServer.getStreamUrlForVideo(
        'vid',
        audioQuality: MediaQuality.mid,
      );
      final uri = Uri.parse(url);
      expect(uri.queryParameters['videoId'], 'vid');
      expect(uri.queryParameters['qa'], 'mid');
      expect(uri.queryParameters['sig'], isNotEmpty);
      expect(url, isNot(contains('v=')));
      expect(url, isNot(contains('qv=')));
      expect(url, isNot(contains('kind=')));
    });

    test('legacy q query maps to audio quality when signed', () async {
      final sig = proxyServer.signStreamParams(
        'vid',
        audioQuality: MediaQuality.mid,
      );
      final req = await httpClient.getUrl(
        Uri.parse(
          'http://127.0.0.1:${proxyServer.port}/stream?videoId=vid&q=mid&sig=$sig',
        ),
      );
      final res = await req.close();
      await res.drain();
      expect(res.statusCode, isNot(400));
      expect(res.statusCode, isNot(403));
      expect(mockStreamDs.lastAudioQuality, MediaQuality.mid);
    });

    test('Missing videoId returns 400 Bad Request', () async {
      final req = await httpClient.getUrl(
        Uri.parse('http://127.0.0.1:${proxyServer.port}/stream'),
      );
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      expect(res.statusCode, equals(400));
      expect(body, contains('Missing videoId parameter'));
    });

    test('Unsigned or tampered stream requests return 403 without touching YouTube or cache', () async {
      final tempDir = await Directory.systemTemp.createTemp('sonora_sig_');
      MediaCacheService.instance.debugCacheDir = tempDir;
      addTearDown(() async {
        MediaCacheService.instance.debugCacheDir = null;
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });
      await File('${tempDir.path}/cachedVid.webm').writeAsBytes([1, 2, 3, 4]);

      final validSig = proxyServer.signStreamParams(
        'cachedVid',
        audioQuality: MediaQuality.high,
      );
      final invalidUris = [
        // Missing signature
        Uri.parse(
          'http://127.0.0.1:${proxyServer.port}/stream?videoId=cachedVid&qa=high',
        ),
        // Wrong signature
        Uri.parse(
          'http://127.0.0.1:${proxyServer.port}/stream?videoId=cachedVid&qa=high&sig=bad-signature',
        ),
        // Valid signature for cachedVid reused with another videoId
        Uri.parse(
          'http://127.0.0.1:${proxyServer.port}/stream?videoId=otherVid&qa=high&sig=$validSig',
        ),
        // Valid signature for high quality reused with low quality
        Uri.parse(
          'http://127.0.0.1:${proxyServer.port}/stream?videoId=cachedVid&qa=low&sig=$validSig',
        ),
      ];

      for (final uri in invalidUris) {
        final req = await httpClient.getUrl(uri);
        final res = await req.close();
        await res.drain<void>();
        expect(res.statusCode, HttpStatus.forbidden, reason: 'URI: $uri');
      }
      expect(mockStreamDs.lastAudioQuality, isNull);
    });

    test('enableLanCast and disableLanCast manage the LAN cast listener independently', () async {
      final tempDir = await Directory.systemTemp.createTemp('sonora_cast_');
      MediaCacheService.instance.debugCacheDir = tempDir;
      addTearDown(() async {
        MediaCacheService.instance.debugCacheDir = null;
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });
      final payload = [9, 8, 7, 6];
      await File('${tempDir.path}/castVid.webm').writeAsBytes(payload);

      expect(proxyServer.isLanCastEnabled, isFalse);
      await proxyServer.enableLanCast();
      expect(proxyServer.isLanCastEnabled, isTrue);
      expect(proxyServer.castPort, greaterThan(0));
      expect(proxyServer.castPort, isNot(proxyServer.port));

      // Signed request on the cast port serves the cached file.
      final signedLoopback = Uri.parse(
        proxyServer.getStreamUrlForVideo('castVid'),
      );
      final castUri = signedLoopback.replace(port: proxyServer.castPort);
      final okReq = await httpClient.getUrl(castUri);
      final okRes = await okReq.close();
      expect(okRes.statusCode, HttpStatus.ok);
      expect(await okRes.expand((e) => e).toList(), orderedEquals(payload));

      // Unsigned request on the cast port is still rejected with 403.
      final unsignedCast = Uri.parse(
        'http://127.0.0.1:${proxyServer.castPort}/stream?videoId=castVid&qa=high',
      );
      final deniedReq = await httpClient.getUrl(unsignedCast);
      final deniedRes = await deniedReq.close();
      await deniedRes.drain<void>();
      expect(deniedRes.statusCode, HttpStatus.forbidden);

      // Disabling LAN cast closes castPort while loopback stays active.
      await proxyServer.disableLanCast();
      expect(proxyServer.isLanCastEnabled, isFalse);
      expect(proxyServer.castPort, 0);

      final loopbackReq = await httpClient.getUrl(signedLoopback);
      final loopbackRes = await loopbackReq.close();
      expect(loopbackRes.statusCode, HttpStatus.ok);
      expect(
        await loopbackRes.expand((e) => e).toList(),
        orderedEquals(payload),
      );
    });

    test(
      'offline mode refuses remote stream without contacting YouTube',
      () async {
        await proxyServer.stop();
        proxyServer = LocalAudioProxyServer(
          streamDatasource: mockStreamDs,
          isForcedOffline: () => true,
        );
        await proxyServer.start();

        final req = await httpClient.getUrl(
          Uri.parse(proxyServer.getStreamUrlForVideo('offlineVid')),
        );
        final res = await req.close();
        final body = await res.transform(utf8.decoder).join();

        expect(res.statusCode, equals(HttpStatus.serviceUnavailable));
        expect(body, contains('Offline'));
        expect(mockStreamDs.lastAudioQuality, isNull);
      },
    );

    group('SABR priming and 403 recovery', () {
      late Directory tempDir;
      late _SabrCapableMockStreamDatasource sabrDs;
      late LocalAudioProxyServer sabrProxy;

      setUp(() async {
        tempDir = await Directory.systemTemp.createTemp('sonora_proxy_sabr_');
        MediaCacheService.instance.debugCacheDir = tempDir;
        sabrDs = _SabrCapableMockStreamDatasource();
        sabrProxy = LocalAudioProxyServer(
          streamDatasource: sabrDs,
          sabrTempDir: tempDir,
        );
        await sabrProxy.start();
      });

      tearDown(() async {
        await sabrProxy.stop();
        MediaCacheService.instance.debugCacheDir = null;
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      test(
        'refreshes PO token inline when WEB_REMIX SABR fails with HTTP 403',
        () async {
          final payload = Uint8List.fromList([10, 20, 30, 40, 50, 60]);
          final stream1 = _makeSabrStream(
            videoId: 'sabr403Vid1',
            clientNameId: 67, // WEB_REMIX
            totalBytes: payload.length,
            url: 'https://rr1.googlevideo.com/videoplayback?id=attempt1',
          );
          final stream2 = _makeSabrStream(
            videoId: 'sabr403Vid1',
            clientNameId: 67,
            totalBytes: payload.length,
            url: 'https://rr1.googlevideo.com/videoplayback?id=attempt2',
          );
          var resolveCount = 0;
          sabrDs.onEnsureSelection =
              (
                videoId, {
                audioQuality,
                bypassCache = false,
                skipWebRemix = false,
                skipSabr = false,
              }) async {
                resolveCount++;
                final s = resolveCount == 1 ? stream1 : stream2;
                return PlaybackUrlPlan(
                  primaryUrl: s.url.toString(),
                  sabrStream: s,
                );
              };
          sabrDs.onOpenSabrStream = (stream) {
            if (stream == stream1) {
              return _FakeSabrStream(
                () => Stream.error(
                  SabrProtocolException(
                    'SABR request failed with HTTP 403',
                    kind: SabrFailureKind.attestationRequired,
                    httpStatusCode: 403,
                  ),
                ),
              );
            }
            return _FakeSabrStream(
              () => Stream.fromIterable([
                SabrChunk(data: payload, startRange: 0, isInitialization: true),
              ]),
            );
          };

          final req = await httpClient.getUrl(
            Uri.parse(sabrProxy.getStreamUrlForVideo('sabr403Vid1')),
          );
          final res = await req.close();
          final body = await res.expand((e) => e).toList();

          expect(res.statusCode, 200);
          expect(body, orderedEquals(payload));
          expect(sabrDs.invalidatePoTokenCalls, 1);
          expect(sabrDs.selectionCalls.length, 2);
          expect(sabrDs.selectionCalls[1].bypassCache, isTrue);
          expect(sabrDs.selectionCalls[1].refreshPoToken, isTrue);
          expect(sabrDs.selectionCalls[1].skipWebRemix, isFalse);
        },
      );

      test('falls back to skipWebRemix when WEB_REMIX keeps returning 403 after PO refresh', () async {
        final payload = Uint8List.fromList([1, 3, 5, 7, 9]);
        final webRemix1 = _makeSabrStream(
          videoId: 'sabr403Vid2',
          clientNameId: 67,
          totalBytes: payload.length,
          url: 'https://rr1.googlevideo.com/videoplayback?id=wr1',
        );
        final webRemix2 = _makeSabrStream(
          videoId: 'sabr403Vid2',
          clientNameId: 67,
          totalBytes: payload.length,
          url: 'https://rr1.googlevideo.com/videoplayback?id=wr2',
        );
        final visionOsSabr = _makeSabrStream(
          videoId: 'sabr403Vid2',
          clientNameId: 101,
          totalBytes: payload.length,
          url: 'https://rr1.googlevideo.com/videoplayback?id=vos',
        );

        var resolveCount = 0;
        sabrDs.onEnsureSelection =
            (
              videoId, {
              audioQuality,
              bypassCache = false,
              skipWebRemix = false,
              skipSabr = false,
            }) async {
              resolveCount++;
              final s = skipWebRemix
                  ? visionOsSabr
                  : (resolveCount == 1 ? webRemix1 : webRemix2);
              return PlaybackUrlPlan(
                primaryUrl: s.url.toString(),
                sabrStream: s,
              );
            };
        sabrDs.onOpenSabrStream = (stream) {
          if (stream == visionOsSabr) {
            return _FakeSabrStream(
              () => Stream.fromIterable([
                SabrChunk(data: payload, startRange: 0, isInitialization: true),
              ]),
            );
          }
          return _FakeSabrStream(
            () => Stream.error(
              SabrProtocolException(
                'SABR request failed with HTTP 403',
                kind: SabrFailureKind.attestationRequired,
                httpStatusCode: 403,
              ),
            ),
          );
        };

        final req = await httpClient.getUrl(
          Uri.parse(sabrProxy.getStreamUrlForVideo('sabr403Vid2')),
        );
        final res = await req.close();
        final body = await res.expand((e) => e).toList();

        expect(res.statusCode, 200);
        expect(body, orderedEquals(payload));
        expect(sabrDs.selectionCalls.length, 3);
        expect(sabrDs.selectionCalls.last.skipWebRemix, isTrue);
        expect(sabrDs.selectionCalls.last.skipSabr, isFalse);
      });

      test('falls back to direct HTTP stream when all SABR attempts fail, or 502 if none work', () async {
        final directBytes = utf8.encode('direct-audio-bytes');
        final upstream = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => upstream.close(force: true));
        upstream.listen((req) {
          req.response
            ..statusCode = HttpStatus.ok
            ..headers.contentType = ContentType('audio', 'mp4')
            ..headers.contentLength = directBytes.length
            ..add(directBytes);
          req.response.close();
        });

        final visionOsSabr = _makeSabrStream(
          videoId: 'sabrFail001',
          clientNameId: 101,
          totalBytes: 64,
        );
        sabrDs.onEnsureSelection =
            (
              videoId, {
              audioQuality,
              bypassCache = false,
              skipWebRemix = false,
              skipSabr = false,
            }) async {
              if (skipSabr) {
                return PlaybackUrlPlan(
                  primaryUrl: 'http://127.0.0.1:${upstream.port}/audio.m4a',
                );
              }
              return PlaybackUrlPlan(
                primaryUrl: visionOsSabr.url.toString(),
                sabrStream: visionOsSabr,
              );
            };
        sabrDs.onOpenSabrStream = (_) => _FakeSabrStream(
          () => Stream.error(
            SabrProtocolException(
              'SABR request failed with HTTP 403',
              kind: SabrFailureKind.attestationRequired,
              httpStatusCode: 403,
            ),
          ),
        );

        final req = await httpClient.getUrl(
          Uri.parse(sabrProxy.getStreamUrlForVideo('sabrFail001')),
        );
        final res = await req.close();
        final body = await res.expand((e) => e).toList();
        expect(res.statusCode, 200);
        expect(body, orderedEquals(directBytes));

        // When even direct fallback has no streams, returns clean 502 (not 0-byte 200).
        sabrDs.onEnsureSelection =
            (
              videoId, {
              audioQuality,
              bypassCache = false,
              skipWebRemix = false,
              skipSabr = false,
            }) async {
              if (skipSabr) {
                throw StateError('No direct streams');
              }
              return PlaybackUrlPlan(
                primaryUrl: visionOsSabr.url.toString(),
                sabrStream: visionOsSabr,
              );
            };
        final failReq = await httpClient.getUrl(
          Uri.parse(sabrProxy.getStreamUrlForVideo('sabrFail002')),
        );
        final failRes = await failReq.close();
        await failRes.drain<void>();
        expect(failRes.statusCode, HttpStatus.badGateway);
      });

      test(
        'coalesces concurrent SABR requests while prime is in flight',
        () async {
          final payload = Uint8List.fromList([7, 8, 9, 10, 11, 12]);
          final stream = _makeSabrStream(
            videoId: 'sabrCoales1',
            clientNameId: 101,
            totalBytes: payload.length,
          );
          var openCalls = 0;
          final controller = StreamController<SabrChunk>();

          sabrDs.onEnsureSelection =
              (
                videoId, {
                audioQuality,
                bypassCache = false,
                skipWebRemix = false,
                skipSabr = false,
              }) async {
                return PlaybackUrlPlan(
                  primaryUrl: stream.url.toString(),
                  sabrStream: stream,
                );
              };
          sabrDs.onOpenSabrStream = (_) {
            openCalls++;
            return _FakeSabrStream(() => controller.stream);
          };

          final req1 = await httpClient.getUrl(
            Uri.parse(sabrProxy.getStreamUrlForVideo('sabrCoales1')),
          );
          final res1Future = req1.close();
          // Wait until first request has started openSabrStream and is priming.
          await Future<void>.delayed(const Duration(milliseconds: 25));

          final req2 = await httpClient.getUrl(
            Uri.parse(sabrProxy.getStreamUrlForVideo('sabrCoales1')),
          );
          final res2Future = req2.close();
          await Future<void>.delayed(const Duration(milliseconds: 25));

          controller.add(
            SabrChunk(data: payload, startRange: 0, isInitialization: true),
          );
          await controller.close();

          final res1 = await res1Future;
          final res2 = await res2Future;
          expect(res1.statusCode, 200);
          expect(res2.statusCode, 200);
          expect(await res1.expand((e) => e).toList(), orderedEquals(payload));
          expect(await res2.expand((e) => e).toList(), orderedEquals(payload));
          expect(openCalls, 1);
        },
      );
    });
  });
}

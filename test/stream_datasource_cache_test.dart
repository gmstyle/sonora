import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:http_parser/http_parser.dart';
import 'package:sonora/data/datasources/remote/stream_datasource.dart';
import 'package:sonora/data/datasources/remote/youtube_request_scheduler.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class _FakeStreamClient extends Fake implements StreamClient {
  final Map<String, int> fetchCounts = {};
  final Map<String, int> expireSecondsByVideo = {};

  @override
  Future<StreamManifest> getManifest(
    dynamic videoId, {
    bool fullManifest = false,
    List<YoutubeApiClient>? ytClients,
    bool requireWatchPage = true,
  }) async {
    final id = videoId.toString();
    fetchCounts[id] = (fetchCounts[id] ?? 0) + 1;
    final exp =
        expireSecondsByVideo[id] ??
        (DateTime.now().add(const Duration(hours: 2)).millisecondsSinceEpoch ~/
            1000);
    return StreamManifest([
      AudioOnlyStreamInfo(
        VideoId(id),
        140,
        Uri.parse('https://example.com/$id.m4a?expire=$exp'),
        StreamContainer.mp4,
        FileSize(1024),
        Bitrate(128000),
        'mp4a.40.2',
        '128kbps',
        const [],
        MediaType('audio', 'mp4'),
        null,
      ),
    ]);
  }
}

class _FakeVideoClient extends Fake implements VideoClient {
  _FakeVideoClient(this.streamsClient);

  @override
  final StreamClient streamsClient;
}

class _FakeYoutubeExplode extends Fake implements YoutubeExplode {
  _FakeYoutubeExplode(this._videos);

  final VideoClient _videos;

  @override
  VideoClient get videos => _videos;

  @override
  void close() {}
}

void main() {
  const vidA = 'abcdefghij1';
  const vidB = 'abcdefghij2';
  const vidC = 'abcdefghij3';

  late _FakeStreamClient fakeStreams;
  late StreamDatasource ds;

  setUp(() {
    fakeStreams = _FakeStreamClient();
    ds = StreamDatasource(
      youtubeExplode: _FakeYoutubeExplode(_FakeVideoClient(fakeStreams)),
      isSignedIn: () async => false,
      scheduler: YoutubeRequestScheduler(
        maxConcurrent: 4,
        minSpacing: Duration.zero,
      ),
      maxPlaybackCacheEntries: 2,
    );
  });

  tearDown(() => ds.dispose());

  test(
    'evicts least-recently-used entry when playback cache exceeds cap',
    () async {
      await ds.ensurePlaybackSelection(vidA);
      await ds.ensurePlaybackSelection(vidB);
      expect(ds.playbackCacheLength, 2);
      expect(fakeStreams.fetchCounts[vidA], 1);
      expect(fakeStreams.fetchCounts[vidB], 1);

      // Inserting vidC exceeds cap=2 and evicts vidA (oldest).
      await ds.ensurePlaybackSelection(vidC);
      expect(ds.playbackCacheLength, 2);

      // vidB and vidC still hit cache; vidA requires a fresh manifest fetch.
      await ds.ensurePlaybackSelection(vidB);
      await ds.ensurePlaybackSelection(vidC);
      expect(fakeStreams.fetchCounts[vidB], 1);
      expect(fakeStreams.fetchCounts[vidC], 1);

      await ds.ensurePlaybackSelection(vidA);
      expect(fakeStreams.fetchCounts[vidA], 2);
    },
  );

  test(
    'cache hit refreshes LRU recency so older untouched entry is evicted',
    () async {
      await ds.ensurePlaybackSelection(vidA);
      await ds.ensurePlaybackSelection(vidB);

      // Touch vidA so vidB becomes least-recently-used.
      await ds.ensurePlaybackSelection(vidA);
      expect(fakeStreams.fetchCounts[vidA], 1);

      // Inserting vidC should evict vidB and keep vidA.
      await ds.ensurePlaybackSelection(vidC);
      expect(ds.playbackCacheLength, 2);

      await ds.ensurePlaybackSelection(vidA);
      expect(fakeStreams.fetchCounts[vidA], 1);

      await ds.ensurePlaybackSelection(vidB);
      expect(fakeStreams.fetchCounts[vidB], 2);
    },
  );

  test(
    'prunes stale entries before evicting fresh ones and on stale read',
    () async {
      final expired =
          DateTime.now()
              .subtract(const Duration(minutes: 5))
              .millisecondsSinceEpoch ~/
          1000;
      fakeStreams.expireSecondsByVideo[vidA] = expired;

      await ds.ensurePlaybackSelection(vidA);
      await ds.ensurePlaybackSelection(vidB);
      expect(ds.playbackCacheLength, 2);

      // Inserting vidC prunes stale vidA while keeping fresh vidB.
      await ds.ensurePlaybackSelection(vidC);
      expect(ds.playbackCacheLength, 2);

      await ds.ensurePlaybackSelection(vidB);
      expect(fakeStreams.fetchCounts[vidB], 1);
    },
  );
}

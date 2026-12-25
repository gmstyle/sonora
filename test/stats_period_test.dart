import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonora/core/utils/stats_period.dart';
import 'package:sonora/data/datasources/local/daos/history_dao.dart';
import 'package:sonora/data/datasources/local/database.dart';
import 'package:sonora/presentation/providers/database_provider.dart';
import 'package:sonora/presentation/providers/stats_provider.dart';

PlayEvent _ev({
  required int id,
  required String videoId,
  required String title,
  required String artist,
  required DateTime playedAt,
  int playCount = 1,
  int? duration = 180,
  String contentType = 'song',
}) => PlayEvent(
  id: id,
  videoId: videoId,
  title: title,
  artist: artist,
  thumbnailUrl: null,
  playedAt: playedAt,
  playCount: playCount,
  isVideo: false,
  duration: duration,
  isExplicit: false,
  contentType: contentType,
  podcastBrowseId: null,
);

void main() {
  group('StatsPeriod.boundsFor', () {
    final now = DateTime(2026, 12, 25, 14, 30);

    test('computes half-open inclusive bounds for every period kind', () {
      expect(const StatsPeriod.last7Days().boundsFor(now), (
        start: DateTime(2026, 12, 19),
        end: DateTime(2026, 12, 26),
      ));
      expect(const StatsPeriod.last30Days().boundsFor(now), (
        start: DateTime(2026, 11, 26),
        end: DateTime(2026, 12, 26),
      ));
      expect(const StatsPeriod.thisYear().boundsFor(now), (
        start: DateTime(2026, 1, 1),
        end: DateTime(2027, 1, 1),
      ));
      expect(const StatsPeriod.year(2025).boundsFor(now), (
        start: DateTime(2025, 1, 1),
        end: DateTime(2026, 1, 1),
      ));
      expect(const StatsPeriod.allTime().boundsFor(now), isNull);
    });
  });

  group('aggregatePlayEventsToStats KPIs and trends', () {
    final now = DateTime(2026, 12, 25, 14, 30);

    test('computes KPI totals and daily 7-day trend buckets', () {
      final stats = aggregatePlayEventsToStats(
        [
          _ev(
            id: 1,
            videoId: 's1',
            title: 'Song 1',
            artist: 'Artist A',
            playedAt: DateTime(2026, 12, 19, 9),
            duration: 180,
          ),
          _ev(
            id: 2,
            videoId: 's1',
            title: 'Song 1',
            artist: 'Artist A',
            playedAt: DateTime(2026, 12, 25, 21),
            duration: 180,
          ),
          _ev(
            id: 3,
            videoId: 's2',
            title: 'Song 2',
            artist: 'Artist B',
            playedAt: DateTime(2026, 12, 25, 22),
            duration: 240,
          ),
          _ev(
            id: 4,
            videoId: 'ep1',
            title: 'Ep 1',
            artist: 'Pod Show',
            playedAt: DateTime(2026, 12, 25, 10),
            duration: 600,
            contentType: 'episode',
          ),
        ],
        computeWrappedAvailability: false,
        period: const StatsPeriod.last7Days(),
        now: now,
      );

      expect(stats.totalPlays, 4);
      expect(stats.uniqueTracksCount, 3);
      expect(stats.uniqueArtistsCount, 2); // music artists only
      expect(stats.activeDaysCount, 2);
      expect(stats.activityGranularity, ActivityBucketGranularity.daily);
      expect(stats.activityTrend, hasLength(7));
      expect(stats.activityTrend.first.date, DateTime(2026, 12, 19));
      expect(stats.activityTrend.first.plays, 1);
      expect(stats.activityTrend.first.minutes, 3);
      expect(stats.activityTrend.last.date, DateTime(2026, 12, 25));
      expect(stats.activityTrend.last.plays, 3);
      expect(stats.activityTrend.last.minutes, 17);
      // Individual event hours preserved:
      expect(stats.hourlyDistribution[9], 1);
      expect(stats.hourlyDistribution[10], 1);
      expect(stats.hourlyDistribution[21], 1);
      expect(stats.hourlyDistribution[22], 1);
    });

    test('computes monthly 12-bucket trend for year and allTime', () {
      final events = [
        _ev(
          id: 1,
          videoId: 's1',
          title: 'Jan Song',
          artist: 'Artist A',
          playedAt: DateTime(2026, 1, 10),
          duration: 300,
        ),
        _ev(
          id: 2,
          videoId: 's2',
          title: 'Dec Song',
          artist: 'Artist B',
          playedAt: DateTime(2026, 12, 5),
          duration: 180,
          playCount: 2,
        ),
      ];

      final yearStats = aggregatePlayEventsToStats(
        events,
        computeWrappedAvailability: false,
        period: const StatsPeriod.year(2026),
        now: now,
      );
      expect(yearStats.activityGranularity, ActivityBucketGranularity.monthly);
      expect(yearStats.activityTrend, hasLength(12));
      expect(yearStats.activityTrend[0].date, DateTime(2026, 1, 1));
      expect(yearStats.activityTrend[0].plays, 1);
      expect(yearStats.activityTrend[0].minutes, 5);
      expect(yearStats.activityTrend[11].date, DateTime(2026, 12, 1));
      expect(yearStats.activityTrend[11].plays, 2);
      expect(yearStats.activityTrend[11].minutes, 6);

      final allTimeStats = aggregatePlayEventsToStats(
        events,
        computeWrappedAvailability: false,
        period: const StatsPeriod.allTime(),
        now: now,
      );
      expect(
        allTimeStats.activityGranularity,
        ActivityBucketGranularity.monthly,
      );
      expect(allTimeStats.activityTrend, hasLength(12));
      expect(allTimeStats.activityTrend.first.date, DateTime(2026, 1, 1));
      expect(allTimeStats.activityTrend.last.date, DateTime(2026, 12, 1));
    });
  });

  group('statsProvider reactive period switching', () {
    test('defaults to last30Days and filters play_events across periods and past years', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final dao = HistoryDao(db);

      // 2025 play
      await dao.insertPlayEventRaw(
        'y2025',
        'Old Track',
        'Artist 2025',
        playedAt: DateTime(2025, 8, 12, 15),
        duration: 180,
      );
      // Earlier in 2026 (outside 30d)
      await dao.insertPlayEventRaw(
        'y2026_old',
        'Summer Track',
        'Artist Summer',
        playedAt: DateTime(2026, 7, 1, 11),
        duration: 180,
      );
      // Within 30d, outside 7d
      await dao.insertPlayEventRaw(
        'd20',
        'Recent Track',
        'Artist Recent',
        playedAt: DateTime(2026, 12, 5, 19),
        duration: 180,
      );
      // Within 7d (same track played twice at different hours!)
      await dao.insertPlayEventRaw(
        'd2',
        'Hot Track',
        'Artist Hot',
        playedAt: DateTime(2026, 12, 23, 8),
        duration: 180,
      );
      await dao.insertPlayEventRaw(
        'd2',
        'Hot Track',
        'Artist Hot',
        playedAt: DateTime(2026, 12, 24, 22),
        duration: 180,
      );

      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          wrappedClockProvider.overrideWithValue(
            () => DateTime(2026, 12, 25, 12),
          ),
        ],
      );
      addTearDown(container.dispose);

      container.listen(statsProvider, (_, _) {});
      container.listen(statsAvailableYearsProvider, (_, _) {});
      await Future<void>.delayed(const Duration(milliseconds: 100));
      final years = container.read(statsAvailableYearsProvider).value;
      expect(years, [2026, 2025]);
      expect(
        container.read(statsPeriodProvider),
        const StatsPeriod.last30Days(),
      );
      var state = container.read(statsProvider);
      expect(state.totalPlays, 3);
      expect(state.topSongs.map((s) => s.videoId), ['d2', 'd20']);

      // Switch to 7 days: preserves distinct hours 8 and 22 for same track!
      container
          .read(statsPeriodProvider.notifier)
          .select(const StatsPeriod.last7Days());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      state = container.read(statsProvider);
      expect(state.totalPlays, 2);
      expect(state.hourlyDistribution[8], 1);
      expect(state.hourlyDistribution[22], 1);

      // Switch to past year 2025
      container
          .read(statsPeriodProvider.notifier)
          .select(const StatsPeriod.year(2025));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      state = container.read(statsProvider);
      expect(state.totalPlays, 1);
      expect(state.topArtists.single.name, 'Artist 2025');

      // Switch to allTime
      container
          .read(statsPeriodProvider.notifier)
          .select(const StatsPeriod.allTime());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      state = container.read(statsProvider);
      expect(state.totalPlays, 5);
      expect(state.uniqueTracksCount, 4);
    });
  });
}

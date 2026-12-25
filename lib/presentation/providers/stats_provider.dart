import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/stats_period.dart';
import '../../core/utils/wrapped_window.dart';
import '../../data/datasources/local/daos/history_dao.dart';
import '../../data/datasources/local/database.dart';
import 'database_provider.dart';
import 'settings_provider.dart';

class ArtistStats {
  final String name;
  final int playCount;
  final String? thumbnailUrl;

  ArtistStats({required this.name, required this.playCount, this.thumbnailUrl});
}

class PodcastStats {
  final String name;
  final int playCount;
  final String? thumbnailUrl;
  final String? podcastBrowseId;

  PodcastStats({
    required this.name,
    required this.playCount,
    this.thumbnailUrl,
    this.podcastBrowseId,
  });
}

enum ActivityBucketGranularity { daily, monthly }

class ActivityBucket {
  final DateTime date;
  final int plays;
  final int minutes;

  const ActivityBucket({
    required this.date,
    required this.plays,
    required this.minutes,
  });
}

class StatsState {
  final bool isLoading;
  final int totalDurationMinutes;
  final int podcastDurationMinutes;
  final int totalPlays;
  final int uniqueTracksCount;
  final int uniqueArtistsCount;
  final int activeDaysCount;
  final List<HistoryData> topSongs;
  final List<ArtistStats> topArtists;
  final List<HistoryData> topEpisodes;
  final List<PodcastStats> topPodcasts;
  final List<int> hourlyDistribution;
  final List<int> weeklyDistribution;
  final List<ActivityBucket> activityTrend;
  final ActivityBucketGranularity activityGranularity;
  final bool isWrappedAvailable;
  final int? wrappedYear;

  StatsState({
    this.isLoading = true,
    this.totalDurationMinutes = 0,
    this.podcastDurationMinutes = 0,
    this.totalPlays = 0,
    this.uniqueTracksCount = 0,
    this.uniqueArtistsCount = 0,
    this.activeDaysCount = 0,
    this.topSongs = const [],
    this.topArtists = const [],
    this.topEpisodes = const [],
    this.topPodcasts = const [],
    this.hourlyDistribution = const [],
    this.weeklyDistribution = const [],
    this.activityTrend = const [],
    this.activityGranularity = ActivityBucketGranularity.daily,
    this.isWrappedAvailable = false,
    this.wrappedYear,
  });

  StatsState copyWith({
    bool? isLoading,
    int? totalDurationMinutes,
    int? podcastDurationMinutes,
    int? totalPlays,
    int? uniqueTracksCount,
    int? uniqueArtistsCount,
    int? activeDaysCount,
    List<HistoryData>? topSongs,
    List<ArtistStats>? topArtists,
    List<HistoryData>? topEpisodes,
    List<PodcastStats>? topPodcasts,
    List<int>? hourlyDistribution,
    List<int>? weeklyDistribution,
    List<ActivityBucket>? activityTrend,
    ActivityBucketGranularity? activityGranularity,
    bool? isWrappedAvailable,
    int? wrappedYear,
  }) {
    return StatsState(
      isLoading: isLoading ?? this.isLoading,
      totalDurationMinutes: totalDurationMinutes ?? this.totalDurationMinutes,
      podcastDurationMinutes:
          podcastDurationMinutes ?? this.podcastDurationMinutes,
      totalPlays: totalPlays ?? this.totalPlays,
      uniqueTracksCount: uniqueTracksCount ?? this.uniqueTracksCount,
      uniqueArtistsCount: uniqueArtistsCount ?? this.uniqueArtistsCount,
      activeDaysCount: activeDaysCount ?? this.activeDaysCount,
      topSongs: topSongs ?? this.topSongs,
      topArtists: topArtists ?? this.topArtists,
      topEpisodes: topEpisodes ?? this.topEpisodes,
      topPodcasts: topPodcasts ?? this.topPodcasts,
      hourlyDistribution: hourlyDistribution ?? this.hourlyDistribution,
      weeklyDistribution: weeklyDistribution ?? this.weeklyDistribution,
      activityTrend: activityTrend ?? this.activityTrend,
      activityGranularity: activityGranularity ?? this.activityGranularity,
      isWrappedAvailable: isWrappedAvailable ?? this.isWrappedAvailable,
      wrappedYear: wrappedYear ?? this.wrappedYear,
    );
  }
}

StatsState _aggregateHistoryRows(
  List<HistoryData> rows, {
  List<int>? hourlyDistributionOverride,
  List<int>? weeklyDistributionOverride,
  required bool computeWrappedAvailability,
  int? wrappedYear,
}) {
  if (rows.isEmpty) {
    return StatsState(
      isLoading: false,
      wrappedYear: wrappedYear,
      isWrappedAvailable: false,
    );
  }

  // Split rows into music (songs/videos) and podcast episodes.
  final musicRows = rows.where((r) => r.contentType != 'episode').toList();
  final episodeRows = rows.where((r) => r.contentType == 'episode').toList();

  // 1. Calculate total duration (in minutes) — across all rows.
  // If duration is null, assume an average track length of 3.5 minutes
  // (210s) for music, or 30 minutes (1800s) for podcast episodes.
  double totalSeconds = 0;
  for (final row in rows) {
    final isEpisode = row.contentType == 'episode';
    final trackDuration = row.duration ?? (isEpisode ? 1800 : 210);
    totalSeconds += trackDuration * row.playCount;
  }
  final totalMinutes = (totalSeconds / 60).round();

  // Podcast-only listening time.
  double podcastSeconds = 0;
  for (final row in episodeRows) {
    final trackDuration = row.duration ?? 1800;
    podcastSeconds += trackDuration * row.playCount;
  }
  final podcastMinutes = (podcastSeconds / 60).round();

  // 2. Calculate Top Songs (sorted by playCount descending) — music only.
  final sortedSongs = List<HistoryData>.from(musicRows)
    ..sort((a, b) {
      final byCount = b.playCount.compareTo(a.playCount);
      if (byCount != 0) return byCount;
      return b.playedAt.compareTo(a.playedAt);
    });
  final topSongs = sortedSongs.take(5).toList();

  // 3. Calculate Top Artists — music only.
  final artistPlays = <String, int>{};
  final artistThumbnails = <String, String?>{};
  for (final row in musicRows) {
    artistPlays[row.artist] = (artistPlays[row.artist] ?? 0) + row.playCount;
    // Keep the latest available thumbnail for the artist
    if (row.thumbnailUrl != null) {
      artistThumbnails[row.artist] = row.thumbnailUrl;
    }
  }

  final topArtists =
      artistPlays.entries
          .map(
            (entry) => ArtistStats(
              name: entry.key,
              playCount: entry.value,
              thumbnailUrl: artistThumbnails[entry.key],
            ),
          )
          .toList()
        ..sort((a, b) => b.playCount.compareTo(a.playCount));

  final top5Artists = topArtists.take(5).toList();

  // 4. Calculate Top Episodes (sorted by playCount descending).
  final sortedEpisodes = List<HistoryData>.from(episodeRows)
    ..sort((a, b) {
      final byCount = b.playCount.compareTo(a.playCount);
      if (byCount != 0) return byCount;
      return b.playedAt.compareTo(a.playedAt);
    });
  final topEpisodes = sortedEpisodes.take(5).toList();

  // 5. Calculate Top Podcasts — aggregate episodes by podcastBrowseId
  // (falling back to the artist/podcast name when browseId is missing).
  final podcastPlays = <String, int>{};
  final podcastNames = <String, String>{};
  final podcastThumbnails = <String, String?>{};
  final podcastBrowseIds = <String, String?>{};
  for (final row in episodeRows) {
    final key = row.podcastBrowseId ?? row.artist;
    podcastPlays[key] = (podcastPlays[key] ?? 0) + row.playCount;
    podcastNames[key] = row.artist;
    podcastBrowseIds[key] = row.podcastBrowseId;
    if (row.thumbnailUrl != null) {
      podcastThumbnails[key] = row.thumbnailUrl;
    }
  }

  final topPodcasts =
      podcastPlays.entries
          .map(
            (entry) => PodcastStats(
              name: podcastNames[entry.key] ?? entry.key,
              playCount: entry.value,
              thumbnailUrl: podcastThumbnails[entry.key],
              podcastBrowseId: podcastBrowseIds[entry.key],
            ),
          )
          .toList()
        ..sort((a, b) => b.playCount.compareTo(a.playCount));
  final top5Podcasts = topPodcasts.take(5).toList();

  // 6. Hourly distribution (24 bins).
  final hourlyDist =
      hourlyDistributionOverride ??
      (() {
        final dist = List<int>.filled(24, 0);
        for (final row in rows) {
          final hour = row.playedAt.hour;
          if (hour >= 0 && hour < 24) {
            dist[hour] = dist[hour] + row.playCount;
          }
        }
        return dist;
      })();

  // 7. Weekly distribution (7 bins, 0 = Monday, 6 = Sunday).
  final weeklyDist =
      weeklyDistributionOverride ??
      (() {
        final dist = List<int>.filled(7, 0);
        for (final row in rows) {
          final weekday = row.playedAt.weekday;
          if (weekday >= 1 && weekday <= 7) {
            dist[weekday - 1] = dist[weekday - 1] + row.playCount;
          }
        }
        return dist;
      })();

  // 8. Wrapped availability guard: >= 3 unique songs and >= 5 minutes.
  final uniqueSongsCount = musicRows.map((r) => r.videoId).toSet().length;
  final isWrappedAvailable =
      computeWrappedAvailability && uniqueSongsCount >= 3 && totalMinutes >= 5;

  return StatsState(
    isLoading: false,
    totalDurationMinutes: totalMinutes,
    podcastDurationMinutes: podcastMinutes,
    topSongs: topSongs,
    topArtists: top5Artists,
    topEpisodes: topEpisodes,
    topPodcasts: top5Podcasts,
    hourlyDistribution: hourlyDist,
    weeklyDistribution: weeklyDist,
    isWrappedAvailable: isWrappedAvailable,
    wrappedYear: wrappedYear,
  );
}

/// Pure aggregation of raw [PlayEvent] rows for either an annual Wrapped
/// snapshot or a dashboard [StatsPeriod].
///
/// Computes hourly/weekly distributions, KPI counts, and activity trend buckets
/// directly from individual event timestamps before grouping rows by `videoId`
/// for rankings and durations.
StatsState aggregatePlayEventsToStats(
  List<PlayEvent> events, {
  int? wrappedYear,
  bool computeWrappedAvailability = true,
  StatsPeriod? period,
  DateTime? now,
}) {
  final granularity = switch (period?.kind) {
    StatsPeriodKind.thisYear ||
    StatsPeriodKind.year ||
    StatsPeriodKind.allTime => ActivityBucketGranularity.monthly,
    _ => ActivityBucketGranularity.daily,
  };

  if (events.isEmpty) {
    return StatsState(
      isLoading: false,
      wrappedYear: wrappedYear,
      activityGranularity: granularity,
      isWrappedAvailable: false,
    );
  }

  final hourlyDist = List<int>.filled(24, 0);
  final weeklyDist = List<int>.filled(7, 0);
  var totalPlays = 0;
  final uniqueTracks = <String>{};
  final uniqueArtists = <String>{};
  final activeDays = <DateTime>{};

  // Order newest-first so the first seen metadata for each videoId is newest.
  final ordered = List<PlayEvent>.from(events)
    ..sort((a, b) {
      final byTime = b.playedAt.compareTo(a.playedAt);
      if (byTime != 0) return byTime;
      return b.id.compareTo(a.id);
    });

  final grouped = <String, HistoryData>{};
  for (final event in ordered) {
    final weight = event.playCount > 0 ? event.playCount : 1;
    totalPlays += weight;
    uniqueTracks.add(event.videoId);
    if (event.contentType != 'episode') {
      final trimmedArtist = event.artist.trim();
      if (trimmedArtist.isNotEmpty) {
        uniqueArtists.add(trimmedArtist);
      }
    }
    activeDays.add(
      DateTime(event.playedAt.year, event.playedAt.month, event.playedAt.day),
    );

    final hour = event.playedAt.hour;
    if (hour >= 0 && hour < 24) {
      hourlyDist[hour] = hourlyDist[hour] + weight;
    }
    final weekday = event.playedAt.weekday;
    if (weekday >= 1 && weekday <= 7) {
      weeklyDist[weekday - 1] = weeklyDist[weekday - 1] + weight;
    }

    final existing = grouped[event.videoId];
    if (existing == null) {
      grouped[event.videoId] = HistoryData(
        id: event.id,
        videoId: event.videoId,
        title: event.title,
        artist: event.artist,
        thumbnailUrl: event.thumbnailUrl,
        playedAt: event.playedAt,
        playCount: weight,
        isVideo: event.isVideo,
        duration: event.duration,
        isExplicit: event.isExplicit,
        contentType: event.contentType,
        podcastBrowseId: event.podcastBrowseId,
      );
    } else {
      grouped[event.videoId] = HistoryData(
        id: existing.id,
        videoId: existing.videoId,
        title: existing.title,
        artist: existing.artist,
        thumbnailUrl: existing.thumbnailUrl ?? event.thumbnailUrl,
        playedAt: existing.playedAt,
        playCount: existing.playCount + weight,
        isVideo: existing.isVideo,
        duration: existing.duration ?? event.duration,
        isExplicit: existing.isExplicit,
        contentType: existing.contentType,
        podcastBrowseId: existing.podcastBrowseId ?? event.podcastBrowseId,
      );
    }
  }

  final activityTrend = period != null
      ? _buildActivityTrend(ordered, period: period, now: now ?? DateTime.now())
      : const <ActivityBucket>[];

  final base = _aggregateHistoryRows(
    grouped.values.toList(),
    hourlyDistributionOverride: hourlyDist,
    weeklyDistributionOverride: weeklyDist,
    computeWrappedAvailability: computeWrappedAvailability,
    wrappedYear: wrappedYear,
  );

  return base.copyWith(
    totalPlays: totalPlays,
    uniqueTracksCount: uniqueTracks.length,
    uniqueArtistsCount: uniqueArtists.length,
    activeDaysCount: activeDays.length,
    activityTrend: activityTrend,
    activityGranularity: granularity,
  );
}

List<ActivityBucket> _buildActivityTrend(
  List<PlayEvent> events, {
  required StatsPeriod period,
  required DateTime now,
}) {
  switch (period.kind) {
    case StatsPeriodKind.last7Days:
    case StatsPeriodKind.last30Days:
      final dayCount = period.kind == StatsPeriodKind.last7Days ? 7 : 30;
      final today = DateTime(now.year, now.month, now.day);
      final start = today.subtract(Duration(days: dayCount - 1));
      final playsByDay = <DateTime, int>{};
      final secondsByDay = <DateTime, double>{};
      for (final e in events) {
        final day = DateTime(e.playedAt.year, e.playedAt.month, e.playedAt.day);
        if (day.isBefore(start) || day.isAfter(today)) continue;
        final weight = e.playCount > 0 ? e.playCount : 1;
        final isEpisode = e.contentType == 'episode';
        final sec = (e.duration ?? (isEpisode ? 1800 : 210)) * weight;
        playsByDay[day] = (playsByDay[day] ?? 0) + weight;
        secondsByDay[day] = (secondsByDay[day] ?? 0) + sec;
      }
      return List<ActivityBucket>.generate(dayCount, (i) {
        final day = start.add(Duration(days: i));
        return ActivityBucket(
          date: day,
          plays: playsByDay[day] ?? 0,
          minutes: ((secondsByDay[day] ?? 0) / 60).round(),
        );
      });

    case StatsPeriodKind.thisYear:
    case StatsPeriodKind.year:
      final targetYear = period.kind == StatsPeriodKind.thisYear
          ? now.year
          : period.year!;
      final playsByMonth = List<int>.filled(12, 0);
      final secondsByMonth = List<double>.filled(12, 0);
      for (final e in events) {
        if (e.playedAt.year != targetYear) continue;
        final idx = e.playedAt.month - 1;
        final weight = e.playCount > 0 ? e.playCount : 1;
        final isEpisode = e.contentType == 'episode';
        final sec = (e.duration ?? (isEpisode ? 1800 : 210)) * weight;
        playsByMonth[idx] += weight;
        secondsByMonth[idx] += sec;
      }
      return List<ActivityBucket>.generate(12, (i) {
        return ActivityBucket(
          date: DateTime(targetYear, i + 1, 1),
          plays: playsByMonth[i],
          minutes: (secondsByMonth[i] / 60).round(),
        );
      });

    case StatsPeriodKind.allTime:
      final endMonth = DateTime(now.year, now.month, 1);
      final months = List<DateTime>.generate(
        12,
        (i) => DateTime(endMonth.year, endMonth.month - (11 - i), 1),
      );
      final playsByMonth = <DateTime, int>{};
      final secondsByMonth = <DateTime, double>{};
      for (final e in events) {
        final month = DateTime(e.playedAt.year, e.playedAt.month, 1);
        final weight = e.playCount > 0 ? e.playCount : 1;
        final isEpisode = e.contentType == 'episode';
        final sec = (e.duration ?? (isEpisode ? 1800 : 210)) * weight;
        playsByMonth[month] = (playsByMonth[month] ?? 0) + weight;
        secondsByMonth[month] = (secondsByMonth[month] ?? 0) + sec;
      }
      return [
        for (final month in months)
          ActivityBucket(
            date: month,
            plays: playsByMonth[month] ?? 0,
            minutes: ((secondsByMonth[month] ?? 0) / 60).round(),
          ),
      ];
  }
}

class StatsPeriodNotifier extends Notifier<StatsPeriod> {
  @override
  StatsPeriod build() => const StatsPeriod.last30Days();

  void select(StatsPeriod period) {
    if (state == period) return;
    state = period;
  }
}

final statsPeriodProvider = NotifierProvider<StatsPeriodNotifier, StatsPeriod>(
  StatsPeriodNotifier.new,
);

/// Distinct calendar years present in `play_events`, sorted newest first.
final statsAvailableYearsProvider = StreamProvider<List<int>>((ref) {
  final db = ref.watch(databaseProvider);
  return HistoryDao(db).watchPlayEventYears();
});

class StatsNotifier extends Notifier<StatsState> {
  StreamSubscription? _eventsSubscription;

  @override
  StatsState build() {
    ref.onDispose(() {
      _eventsSubscription?.cancel();
      _eventsSubscription = null;
    });

    final period = ref.watch(statsPeriodProvider);
    final db = ref.watch(databaseProvider);
    final now = ref.watch(wrappedClockProvider)();
    final bounds = period.boundsFor(now);
    final dao = HistoryDao(db);

    final stream = bounds != null
        ? dao.watchPlayEventsInRange(bounds.start, bounds.end)
        : dao.watchAllPlayEvents();

    _eventsSubscription = stream.listen((events) {
      state = aggregatePlayEventsToStats(
        events,
        computeWrappedAvailability: false,
        period: period,
        now: now,
      );
    });

    return StatsState(isLoading: true);
  }
}

final statsProvider = NotifierProvider<StatsNotifier, StatsState>(() {
  return StatsNotifier();
});

/// Injectable clock for seasonal Wrapped evaluation (overridden in tests).
final wrappedClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// Active Wrapped calendar year during `Dec 1 – Jan 7`, or `null` otherwise.
///
/// Invalidated by `AppShell` when the app resumes so window transitions take
/// effect without restarting the process.
final activeWrappedYearProvider = Provider<int?>(
  (ref) => activeWrappedYear(ref.watch(wrappedClockProvider)()),
);

class WrappedStatsNotifier extends Notifier<StatsState> {
  StreamSubscription? _eventsSubscription;

  @override
  StatsState build() {
    ref.onDispose(() {
      _eventsSubscription?.cancel();
      _eventsSubscription = null;
    });

    final year = ref.watch(activeWrappedYearProvider);
    if (year == null) {
      return StatsState(isLoading: false);
    }

    final db = ref.watch(databaseProvider);
    final bounds = wrappedYearBounds(year);
    final dao = HistoryDao(db);

    _eventsSubscription = dao
        .watchPlayEventsInRange(bounds.start, bounds.end)
        .listen((events) {
          state = aggregatePlayEventsToStats(events, wrappedYear: year);
        });

    return StatsState(isLoading: true, wrappedYear: year);
  }
}

final wrappedStatsProvider = NotifierProvider<WrappedStatsNotifier, StatsState>(
  WrappedStatsNotifier.new,
);

/// Whether the Stats shell destination should display an unseen Wrapped dot.
final statsWrappedBadgeProvider = Provider<bool>((ref) {
  final wrapped = ref.watch(wrappedStatsProvider);
  if (wrapped.isLoading ||
      !wrapped.isWrappedAvailable ||
      wrapped.wrappedYear == null) {
    return false;
  }
  final seenYear = ref.watch(settingsProvider.select((s) => s.wrappedSeenYear));
  return seenYear != wrapped.wrappedYear;
});

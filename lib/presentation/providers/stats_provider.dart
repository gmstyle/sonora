import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';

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

class StatsState {
  final bool isLoading;
  final int totalDurationMinutes;
  final int podcastDurationMinutes;
  final List<HistoryData> topSongs;
  final List<ArtistStats> topArtists;
  final List<HistoryData> topEpisodes;
  final List<PodcastStats> topPodcasts;
  final List<int> hourlyDistribution;
  final List<int> weeklyDistribution;
  final bool isWrappedAvailable;
  final int? wrappedYear;

  StatsState({
    this.isLoading = true,
    this.totalDurationMinutes = 0,
    this.podcastDurationMinutes = 0,
    this.topSongs = const [],
    this.topArtists = const [],
    this.topEpisodes = const [],
    this.topPodcasts = const [],
    this.hourlyDistribution = const [],
    this.weeklyDistribution = const [],
    this.isWrappedAvailable = false,
    this.wrappedYear,
  });

  StatsState copyWith({
    bool? isLoading,
    int? totalDurationMinutes,
    int? podcastDurationMinutes,
    List<HistoryData>? topSongs,
    List<ArtistStats>? topArtists,
    List<HistoryData>? topEpisodes,
    List<PodcastStats>? topPodcasts,
    List<int>? hourlyDistribution,
    List<int>? weeklyDistribution,
    bool? isWrappedAvailable,
    int? wrappedYear,
  }) {
    return StatsState(
      isLoading: isLoading ?? this.isLoading,
      totalDurationMinutes: totalDurationMinutes ?? this.totalDurationMinutes,
      podcastDurationMinutes:
          podcastDurationMinutes ?? this.podcastDurationMinutes,
      topSongs: topSongs ?? this.topSongs,
      topArtists: topArtists ?? this.topArtists,
      topEpisodes: topEpisodes ?? this.topEpisodes,
      topPodcasts: topPodcasts ?? this.topPodcasts,
      hourlyDistribution: hourlyDistribution ?? this.hourlyDistribution,
      weeklyDistribution: weeklyDistribution ?? this.weeklyDistribution,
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

/// Pure aggregation of raw [PlayEvent] rows for a specific Wrapped calendar year.
///
/// Computes hourly and weekly distributions directly from individual event
/// timestamps before grouping rows by `videoId` for rankings and durations.
StatsState aggregatePlayEventsToStats(
  List<PlayEvent> events, {
  required int wrappedYear,
}) {
  if (events.isEmpty) {
    return StatsState(
      isLoading: false,
      wrappedYear: wrappedYear,
      isWrappedAvailable: false,
    );
  }

  final hourlyDist = List<int>.filled(24, 0);
  final weeklyDist = List<int>.filled(7, 0);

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

  return _aggregateHistoryRows(
    grouped.values.toList(),
    hourlyDistributionOverride: hourlyDist,
    weeklyDistributionOverride: weeklyDist,
    computeWrappedAvailability: true,
    wrappedYear: wrappedYear,
  );
}

class StatsNotifier extends Notifier<StatsState> {
  StreamSubscription? _historySubscription;

  @override
  StatsState build() {
    final db = ref.watch(databaseProvider);

    // Watch the history table stream for all-time dashboard stats.
    final historyStream = (db.select(
      db.history,
    )..orderBy([(t) => OrderingTerm.desc(t.playedAt)])).watch();

    _historySubscription = historyStream.listen((rows) {
      state = _aggregateHistoryRows(rows, computeWrappedAvailability: false);
    });

    ref.onDispose(() {
      _historySubscription?.cancel();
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

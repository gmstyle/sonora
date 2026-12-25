import 'package:drift/drift.dart';

import '../../../../domain/models/library_models.dart';
import '../database.dart';

/// Trimmed lowercase key for [SearchHistory.queryKey].
String searchQueryKey(String query) => query.trim().toLowerCase();

class HistoryDao extends DatabaseAccessor<AppDatabase> {
  HistoryDao(super.db);

  static const _dedupedHistorySql = '''
SELECT id, video_id, title, artist, thumbnail_url, played_at, play_count,
       is_video, duration, is_explicit, content_type, podcast_browse_id
FROM (
  SELECT h.*,
         ROW_NUMBER() OVER (
           PARTITION BY video_id
           ORDER BY played_at DESC, id DESC
         ) AS rn
  FROM history h
)
WHERE rn = 1
''';

  Stream<int> watchHistoryCount() {
    return customSelect(
      'SELECT COUNT(DISTINCT video_id) AS c FROM history',
      readsFrom: {db.history},
    ).watchSingle().map((row) => row.read<int>('c'));
  }

  Stream<List<HistoryData>> watchHistory({
    int limit = 50,
    HistorySortOrder sort = HistorySortOrder.newestFirst,
  }) {
    final orderClause = switch (sort) {
      HistorySortOrder.newestFirst => 'played_at DESC, id DESC',
      HistorySortOrder.oldestFirst => 'played_at ASC, id ASC',
      HistorySortOrder.titleAsc => 'LOWER(title) ASC, played_at DESC',
      HistorySortOrder.titleDesc => 'LOWER(title) DESC, played_at DESC',
    };
    return customSelect(
      '$_dedupedHistorySql ORDER BY $orderClause LIMIT ?',
      variables: [Variable.withInt(limit)],
      readsFrom: {db.history},
    ).watch().map(
      (rows) => rows.map((row) => db.history.map(row.data)).toList(),
    );
  }

  Stream<List<HistoryData>> watchHistorySearch(String query, {int limit = 20}) {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return Stream.value(const []);
    final escaped = needle
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
    final pattern = '%$escaped%';
    return customSelect(
      '''
SELECT id, video_id, title, artist, thumbnail_url, played_at, play_count,
       is_video, duration, is_explicit, content_type, podcast_browse_id
FROM (
  SELECT h.*,
         ROW_NUMBER() OVER (
           PARTITION BY LOWER(TRIM(title)), LOWER(TRIM(artist)), content_type
           ORDER BY played_at DESC, id DESC
         ) AS rn
  FROM history h
  WHERE LOWER(title) LIKE ? ESCAPE '\\' OR LOWER(artist) LIKE ? ESCAPE '\\'
)
WHERE rn = 1
ORDER BY played_at DESC, id DESC
LIMIT ?
''',
      variables: [
        Variable.withString(pattern),
        Variable.withString(pattern),
        Variable.withInt(limit),
      ],
      readsFrom: {db.history},
    ).watch().map(
      (rows) => rows.map((row) => db.history.map(row.data)).toList(),
    );
  }

  Future<List<HistoryData>> getRecentHistory({int limit = 50}) async {
    // Over-fetch to account for any pre-existing duplicates, then deduplicate
    // in Dart keeping the most-recently-played row per videoId.
    final rows =
        await (select(db.history)
              ..orderBy([(t) => OrderingTerm.desc(t.playedAt)])
              ..limit(limit * 3))
            .get();
    final seen = <String>{};
    return rows.where((r) => seen.add(r.videoId)).take(limit).toList();
  }

  Stream<List<HistoryData>> watchRecentHistory({int limit = 50}) {
    return (select(db.history)
          ..orderBy([(t) => OrderingTerm.desc(t.playedAt)])
          ..limit(limit * 3))
        .watch()
        .map((rows) {
          final seen = <String>{};
          return rows.where((r) => seen.add(r.videoId)).take(limit).toList();
        });
  }

  Future<void> recordPlay(
    String videoId,
    String title,
    String artist, {
    String? thumbnailUrl,
    int? duration,
    bool isVideo = false,
    bool isExplicit = false,
    String contentType = 'song',
    String? podcastBrowseId,
  }) async {
    await transaction(() async {
      final now = DateTime.now();
      // Fetch ALL rows for this videoId (oldest bug may have produced duplicates).
      final all =
          await (select(db.history)
                ..where((t) => t.videoId.equals(videoId))
                ..orderBy([(t) => OrderingTerm.desc(t.playedAt)]))
              .get();

      final latest = all.isNotEmpty ? all.first : null;
      final resolvedThumbnail = thumbnailUrl ?? latest?.thumbnailUrl;
      final resolvedDuration = duration ?? latest?.duration;
      final resolvedPodcastBrowseId =
          podcastBrowseId ?? latest?.podcastBrowseId;

      if (latest != null) {
        // Delete any stale duplicates (keep only the most recent one).
        for (final dup in all.skip(1)) {
          await (delete(db.history)..where((t) => t.id.equals(dup.id))).go();
        }
        await (update(db.history)..where((t) => t.id.equals(latest.id))).write(
          HistoryCompanion(
            playedAt: Value(now),
            playCount: Value(latest.playCount + 1),
            thumbnailUrl: Value(resolvedThumbnail),
            duration: Value(resolvedDuration),
            isVideo: Value(isVideo),
            isExplicit: Value(isExplicit),
            contentType: Value(contentType),
            podcastBrowseId: Value(resolvedPodcastBrowseId),
          ),
        );
      } else {
        await into(db.history).insert(
          HistoryCompanion(
            videoId: Value(videoId),
            title: Value(title),
            artist: Value(artist),
            thumbnailUrl: Value(thumbnailUrl),
            playedAt: Value(now),
            playCount: const Value(1),
            duration: Value(duration),
            isVideo: Value(isVideo),
            isExplicit: Value(isExplicit),
            contentType: Value(contentType),
            podcastBrowseId: Value(podcastBrowseId),
          ),
        );
      }

      await into(db.playEvents).insert(
        PlayEventsCompanion(
          videoId: Value(videoId),
          title: Value(title),
          artist: Value(artist),
          thumbnailUrl: Value(resolvedThumbnail),
          playedAt: Value(now),
          playCount: const Value(1),
          duration: Value(resolvedDuration),
          isVideo: Value(isVideo),
          isExplicit: Value(isExplicit),
          contentType: Value(contentType),
          podcastBrowseId: Value(resolvedPodcastBrowseId),
        ),
      );
    });
  }

  Future<void> clearHistory() => transaction(() async {
    await delete(db.history).go();
    await delete(db.playEvents).go();
  });

  Future<void> deleteHistorySince(DateTime since) => transaction(() async {
    await (delete(
      db.history,
    )..where((t) => t.playedAt.isBiggerOrEqualValue(since))).go();
    await (delete(
      db.playEvents,
    )..where((t) => t.playedAt.isBiggerOrEqualValue(since))).go();
  });

  Future<void> deleteHistoryEntry(String videoId) => transaction(() async {
    await (delete(db.history)..where((t) => t.videoId.equals(videoId))).go();
    await (delete(db.playEvents)..where((t) => t.videoId.equals(videoId))).go();
  });

  Future<void> deleteHistoryEntries(List<String> videoIds) {
    if (videoIds.isEmpty) return Future.value();
    return transaction(() async {
      await (delete(db.history)..where((t) => t.videoId.isIn(videoIds))).go();
      await (delete(
        db.playEvents,
      )..where((t) => t.videoId.isIn(videoIds))).go();
    });
  }

  Future<void> restoreHistoryCompanions(List<HistoryCompanion> entries) {
    if (entries.isEmpty) return Future.value();
    return transaction(() async {
      final ids = entries
          .map((e) => e.videoId.value)
          .where((id) => id.isNotEmpty)
          .toList();
      if (ids.isNotEmpty) {
        await (delete(db.history)..where((t) => t.videoId.isIn(ids))).go();
        await (delete(db.playEvents)..where((t) => t.videoId.isIn(ids))).go();
      }
      await batch((b) {
        b.insertAll(db.history, entries);
        b.insertAll(
          db.playEvents,
          entries.map(
            (e) => PlayEventsCompanion(
              videoId: e.videoId,
              title: e.title,
              artist: e.artist,
              thumbnailUrl: e.thumbnailUrl,
              playedAt: e.playedAt,
              playCount: e.playCount.present
                  ? Value(e.playCount.value > 0 ? e.playCount.value : 1)
                  : const Value(1),
              duration: e.duration,
              isVideo: e.isVideo,
              isExplicit: e.isExplicit,
              contentType: e.contentType,
              podcastBrowseId: e.podcastBrowseId,
            ),
          ),
        );
      });
    });
  }

  Stream<List<PlayEvent>> watchPlayEventsInRange(DateTime start, DateTime end) {
    return (select(db.playEvents)
          ..where(
            (t) =>
                t.playedAt.isBiggerOrEqualValue(start) &
                t.playedAt.isSmallerThanValue(end),
          )
          ..orderBy([
            (t) => OrderingTerm.desc(t.playedAt),
            (t) => OrderingTerm.desc(t.id),
          ]))
        .watch();
  }

  Stream<List<PlayEvent>> watchAllPlayEvents() {
    return (select(db.playEvents)..orderBy([
          (t) => OrderingTerm.desc(t.playedAt),
          (t) => OrderingTerm.desc(t.id),
        ]))
        .watch();
  }

  Future<List<PlayEvent>> getPlayEventsInRange(DateTime start, DateTime end) {
    return (select(db.playEvents)
          ..where(
            (t) =>
                t.playedAt.isBiggerOrEqualValue(start) &
                t.playedAt.isSmallerThanValue(end),
          )
          ..orderBy([
            (t) => OrderingTerm.desc(t.playedAt),
            (t) => OrderingTerm.desc(t.id),
          ]))
        .get();
  }

  /// Watches distinct calendar years present in `play_events`, newest first.
  Stream<List<int>> watchPlayEventYears() {
    final query = selectOnly(db.playEvents)
      ..addColumns([db.playEvents.playedAt]);
    return query.watch().map((rows) {
      final years = <int>{};
      for (final row in rows) {
        final dt = row.read(db.playEvents.playedAt);
        if (dt != null) years.add(dt.year);
      }
      final sorted = years.toList()..sort((a, b) => b.compareTo(a));
      return sorted;
    });
  }

  Future<List<PlayEvent>> getPlayEvents({int? limit}) {
    final query = select(db.playEvents)
      ..orderBy([
        (t) => OrderingTerm.desc(t.playedAt),
        (t) => OrderingTerm.desc(t.id),
      ]);
    if (limit != null) {
      query.limit(limit);
    }
    return query.get();
  }

  Future<void> insertPlayEventRaw(
    String videoId,
    String title,
    String artist, {
    String? thumbnailUrl,
    int? duration,
    required DateTime playedAt,
    int playCount = 1,
    bool isVideo = false,
    bool isExplicit = false,
    String contentType = 'song',
    String? podcastBrowseId,
  }) => into(db.playEvents).insert(
    PlayEventsCompanion(
      videoId: Value(videoId),
      title: Value(title),
      artist: Value(artist),
      thumbnailUrl: Value(thumbnailUrl),
      playedAt: Value(playedAt),
      playCount: Value(playCount > 0 ? playCount : 1),
      duration: Value(duration),
      isVideo: Value(isVideo),
      isExplicit: Value(isExplicit),
      contentType: Value(contentType),
      podcastBrowseId: Value(podcastBrowseId),
    ),
  );

  Future<void> clearPlayEvents() => delete(db.playEvents).go();

  /// Inserts or refreshes a search row so each [searchQueryKey] appears once.
  Future<void> insertSearchEntry(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    final key = searchQueryKey(trimmed);
    final now = DateTime.now();
    await into(db.searchHistory).insert(
      SearchHistoryCompanion.insert(
        query: trimmed,
        queryKey: Value(key),
        searchedAt: now,
      ),
      onConflict: DoUpdate(
        (_) => SearchHistoryCompanion(
          query: Value(trimmed),
          searchedAt: Value(now),
        ),
        target: [db.searchHistory.queryKey],
      ),
    );
  }

  Future<List<SearchHistoryData>> getRecentSearches({int limit = 10}) =>
      (select(db.searchHistory)
            ..orderBy([(t) => OrderingTerm.desc(t.searchedAt)])
            ..limit(limit))
          .get();

  Future<void> clearSearchHistory() => delete(db.searchHistory).go();

  Future<void> deleteSearchEntry(String query) {
    final key = searchQueryKey(query);
    if (key.isEmpty) return Future.value();
    return (delete(
      db.searchHistory,
    )..where((t) => t.queryKey.equals(key))).go();
  }

  Future<void> insertHistoryRaw(
    String videoId,
    String title,
    String artist, {
    String? thumbnailUrl,
    int? duration,
    required DateTime playedAt,
    int playCount = 1,
    bool isVideo = false,
    bool isExplicit = false,
    String contentType = 'song',
    String? podcastBrowseId,
  }) => into(db.history).insert(
    HistoryCompanion(
      videoId: Value(videoId),
      title: Value(title),
      artist: Value(artist),
      thumbnailUrl: Value(thumbnailUrl),
      playedAt: Value(playedAt),
      playCount: Value(playCount),
      duration: Value(duration),
      isVideo: Value(isVideo),
      isExplicit: Value(isExplicit),
      contentType: Value(contentType),
      podcastBrowseId: Value(podcastBrowseId),
    ),
  );

  /// Upserts by [searchQueryKey], keeping the newer [searchedAt] and its query text.
  Future<void> insertSearchEntryRaw(
    String query, {
    required DateTime searchedAt,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    final key = searchQueryKey(trimmed);
    final existing = await (select(
      db.searchHistory,
    )..where((t) => t.queryKey.equals(key))).getSingleOrNull();
    if (existing == null) {
      await into(db.searchHistory).insert(
        SearchHistoryCompanion.insert(
          query: trimmed,
          queryKey: Value(key),
          searchedAt: searchedAt,
        ),
      );
      return;
    }
    if (!searchedAt.isAfter(existing.searchedAt)) return;
    await (update(
      db.searchHistory,
    )..where((t) => t.id.equals(existing.id))).write(
      SearchHistoryCompanion(
        query: Value(trimmed),
        searchedAt: Value(searchedAt),
      ),
    );
  }

  Future<List<HistoryData>> getMostPlayedSongs({int limit = 50}) async {
    // Over-fetch to account for any pre-existing duplicates, then deduplicate
    // in Dart keeping the highest playCount row per videoId.
    final rows =
        await (select(db.history)
              ..orderBy([
                (t) => OrderingTerm.desc(t.playCount),
                (t) => OrderingTerm.desc(t.playedAt),
              ])
              ..limit(limit * 3))
            .get();
    return _dedupeMostPlayed(rows, limit);
  }

  Stream<List<HistoryData>> watchMostPlayedSongs({int limit = 50}) {
    return (select(db.history)
          ..orderBy([
            (t) => OrderingTerm.desc(t.playCount),
            (t) => OrderingTerm.desc(t.playedAt),
          ])
          ..limit(limit * 3))
        .watch()
        .map((rows) => _dedupeMostPlayed(rows, limit));
  }

  List<HistoryData> _dedupeMostPlayed(List<HistoryData> rows, int limit) {
    final seen = <String>{};
    return rows.where((r) => seen.add(r.videoId)).take(limit).toList();
  }
}

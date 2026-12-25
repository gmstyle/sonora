import 'package:drift/drift.dart';

import 'tables/liked_songs_table.dart';
import 'tables/followed_artists_table.dart';
import 'tables/liked_albums_table.dart';
import 'tables/liked_playlists_table.dart';
import 'tables/liked_podcasts_table.dart';
import 'tables/liked_episodes_table.dart';
import 'tables/local_playlists_table.dart';
import 'tables/playlist_entries_table.dart';
import 'tables/spotify_match_cache_table.dart';
import 'tables/downloads_table.dart';
import 'tables/history_table.dart';
import 'tables/play_events_table.dart';
import 'tables/search_history_table.dart';
import 'tables/queue_items_table.dart';
import 'tables/queue_meta_table.dart';
import 'tables/ask_conversations_table.dart';
import 'tables/ask_messages_table.dart';
import 'tables/ask_proactive_drops_table.dart';
import '../../../core/utils/playlist_link_parser.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: [
    LikedSongs,
    FollowedArtists,
    LikedAlbums,
    LikedPlaylists,
    LikedPodcasts,
    LikedEpisodes,
    LocalPlaylists,
    PlaylistEntries,
    SpotifyMatchCache,
    Downloads,
    History,
    PlayEvents,
    SearchHistory,
    QueueItems,
    QueueMeta,
    AskConversations,
    AskMessages,
    AskProactiveDrops,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 28;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(queueItems);
      }
      if (from < 3) {
        final tableInfo = await customSelect('PRAGMA table_info(queue_items)')
            .get();
        final hasStreamUrl = tableInfo.any(
          (row) => row.read<String>('name') == 'stream_url',
        );
        if (!hasStreamUrl) {
          await m.addColumn(queueItems, queueItems.streamUrl);
        }
      }
      if (from < 4) {
        await m.addColumn(history, history.thumbnailUrl);
      }
      if (from < 5) {
        await m.addColumn(downloads, downloads.title);
        await m.addColumn(downloads, downloads.artist);
      }
      if (from < 6) {
        await m.addColumn(downloads, downloads.thumbnailUrl);
      }
      if (from < 7) {
        await m.createTable(likedAlbums);
        await m.createTable(likedPlaylists);
      }
      if (from < 8) {
        await m.addColumn(likedSongs, likedSongs.artistId);
        await m.addColumn(likedSongs, likedSongs.albumId);
      }
      if (from < 9) {
        await m.addColumn(playlistEntries, playlistEntries.title);
        await m.addColumn(playlistEntries, playlistEntries.artist);
        await m.addColumn(playlistEntries, playlistEntries.thumbnailUrl);
      }
      if (from < 10) {
        await m.addColumn(queueItems, queueItems.artistId);
        await m.addColumn(queueItems, queueItems.albumId);
      }
      if (from < 11) {
        final historyInfo = await customSelect('PRAGMA table_info(history)')
            .get();
        final hasHistoryIsVideo = historyInfo.any(
          (row) => row.read<String>('name') == 'is_video',
        );
        if (!hasHistoryIsVideo) {
          await m.addColumn(history, history.isVideo);
        }

        final downloadsInfo = await customSelect('PRAGMA table_info(downloads)')
            .get();
        final hasDownloadsIsVideo = downloadsInfo.any(
          (row) => row.read<String>('name') == 'is_video',
        );
        if (!hasDownloadsIsVideo) {
          await m.addColumn(downloads, downloads.isVideo);
        }
      }
      if (from < 12) {
        final likedSongsInfo = await customSelect(
          'PRAGMA table_info(liked_songs)',
        ).get();
        final hasLikedSongsIsVideo = likedSongsInfo.any(
          (row) => row.read<String>('name') == 'is_video',
        );
        if (!hasLikedSongsIsVideo) {
          await m.addColumn(likedSongs, likedSongs.isVideo);
        }

        final playlistEntriesInfo = await customSelect(
          'PRAGMA table_info(playlist_entries)',
        ).get();
        final hasPlaylistEntriesIsVideo = playlistEntriesInfo.any(
          (row) => row.read<String>('name') == 'is_video',
        );
        if (!hasPlaylistEntriesIsVideo) {
          await m.addColumn(playlistEntries, playlistEntries.isVideo);
        }
      }
      if (from < 13) {
        final followedArtistsInfo = await customSelect(
          'PRAGMA table_info(followed_artists)',
        ).get();
        final hasFollowedArtistsAddedAt = followedArtistsInfo.any(
          (row) => row.read<String>('name') == 'added_at',
        );
        if (!hasFollowedArtistsAddedAt) {
          await m.alterTable(
            TableMigration(
              followedArtists,
              columnTransformer: {followedArtists.addedAt: currentDateAndTime},
            ),
          );
        }
      }
      if (from < 14) {
        final likedSongsInfo = await customSelect(
          'PRAGMA table_info(liked_songs)',
        ).get();
        final hasLikedSongsDuration = likedSongsInfo.any(
          (row) => row.read<String>('name') == 'duration',
        );
        if (!hasLikedSongsDuration) {
          await m.addColumn(likedSongs, likedSongs.duration);
        }

        final historyInfo = await customSelect('PRAGMA table_info(history)')
            .get();
        final hasHistoryDuration = historyInfo.any(
          (row) => row.read<String>('name') == 'duration',
        );
        if (!hasHistoryDuration) {
          await m.addColumn(history, history.duration);
        }
      }
      if (from < 15) {
        final likedSongsInfo = await customSelect(
          'PRAGMA table_info(liked_songs)',
        ).get();
        if (!likedSongsInfo.any(
          (row) => row.read<String>('name') == 'is_explicit',
        )) {
          await m.addColumn(likedSongs, likedSongs.isExplicit);
        }

        final historyInfo = await customSelect('PRAGMA table_info(history)')
            .get();
        if (!historyInfo.any(
          (row) => row.read<String>('name') == 'is_explicit',
        )) {
          await m.addColumn(history, history.isExplicit);
        }

        final downloadsInfo = await customSelect('PRAGMA table_info(downloads)')
            .get();
        if (!downloadsInfo.any(
          (row) => row.read<String>('name') == 'is_explicit',
        )) {
          await m.addColumn(downloads, downloads.isExplicit);
        }

        final playlistEntriesInfo = await customSelect(
          'PRAGMA table_info(playlist_entries)',
        ).get();
        if (!playlistEntriesInfo.any(
          (row) => row.read<String>('name') == 'is_explicit',
        )) {
          await m.addColumn(playlistEntries, playlistEntries.isExplicit);
        }

        final queueItemsInfo = await customSelect(
          'PRAGMA table_info(queue_items)',
        ).get();
        if (!queueItemsInfo.any(
          (row) => row.read<String>('name') == 'is_explicit',
        )) {
          await m.addColumn(queueItems, queueItems.isExplicit);
        }
      }
      if (from < 16) {
        final playlistEntriesInfo = await customSelect(
          'PRAGMA table_info(playlist_entries)',
        ).get();
        final hasPlaylistEntriesDuration = playlistEntriesInfo.any(
          (row) => row.read<String>('name') == 'duration',
        );
        if (!hasPlaylistEntriesDuration) {
          await m.addColumn(playlistEntries, playlistEntries.duration);
        }
      }
      if (from < 17) {
        final likedAlbumsInfo = await customSelect(
          'PRAGMA table_info(liked_albums)',
        ).get();
        final hasLikedAlbumsArtistId = likedAlbumsInfo.any(
          (row) => row.read<String>('name') == 'artist_id',
        );
        if (!hasLikedAlbumsArtistId) {
          await m.addColumn(likedAlbums, likedAlbums.artistId);
        }
      }
      if (from < 18) {
        final queueItemsInfo = await customSelect(
          'PRAGMA table_info(queue_items)',
        ).get();
        final hasSection = queueItemsInfo.any(
          (row) => row.read<String>('name') == 'section',
        );
        if (!hasSection) {
          await m.addColumn(queueItems, queueItems.section);
        }
        // Legacy rows default to 'user' via the column's default value.
        // The queue itself is reset on next startup by
        // [_doRestore] / kPostQueueSplitDone — see [audio_handler.dart].
      }
      if (from < 19) {
        await m.createTable(queueMeta);
      }
      if (from < 20) {
        await m.createTable(likedPodcasts);
        await m.createTable(likedEpisodes);
        final historyInfo = await customSelect('PRAGMA table_info(history)')
            .get();
        if (!historyInfo.any(
          (row) => row.read<String>('name') == 'content_type',
        )) {
          await m.addColumn(history, history.contentType);
        }
        if (!historyInfo.any(
          (row) => row.read<String>('name') == 'podcast_browse_id',
        )) {
          await m.addColumn(history, history.podcastBrowseId);
        }
      }
      if (from < 21) {
        final likedSongsInfo = await customSelect(
          'PRAGMA table_info(liked_songs)',
        ).get();
        if (!likedSongsInfo.any(
          (row) => row.read<String>('name') == 'artists_json',
        )) {
          await m.addColumn(likedSongs, likedSongs.artistsJson);
        }
        final queueItemsInfo = await customSelect(
          'PRAGMA table_info(queue_items)',
        ).get();
        if (!queueItemsInfo.any(
          (row) => row.read<String>('name') == 'artists_json',
        )) {
          await m.addColumn(queueItems, queueItems.artistsJson);
        }
        final downloadsInfo = await customSelect('PRAGMA table_info(downloads)')
            .get();
        if (!downloadsInfo.any(
          (row) => row.read<String>('name') == 'artists_json',
        )) {
          await m.addColumn(downloads, downloads.artistsJson);
        }
      }
      if (from < 22) {
        final playlistEntriesInfo = await customSelect(
          'PRAGMA table_info(playlist_entries)',
        ).get();
        if (!playlistEntriesInfo.any(
          (row) => row.read<String>('name') == 'artists_json',
        )) {
          await m.addColumn(playlistEntries, playlistEntries.artistsJson);
        }
      }
      if (from < 23) {
        final downloadsInfo = await customSelect('PRAGMA table_info(downloads)')
            .get();
        if (!downloadsInfo.any(
          (row) => row.read<String>('name') == 'collection_id',
        )) {
          await m.addColumn(downloads, downloads.collectionId);
        }
        if (!downloadsInfo.any(
          (row) => row.read<String>('name') == 'collection_type',
        )) {
          await m.addColumn(downloads, downloads.collectionType);
        }
        if (!downloadsInfo.any(
          (row) => row.read<String>('name') == 'collection_name',
        )) {
          await m.addColumn(downloads, downloads.collectionName);
        }
      }
      if (from < 24) {
        final playlistsInfo = await customSelect(
          'PRAGMA table_info(local_playlists)',
        ).get();
        if (!playlistsInfo.any(
          (row) => row.read<String>('name') == 'source_kind',
        )) {
          await m.addColumn(localPlaylists, localPlaylists.sourceKind);
        }
        if (!playlistsInfo.any(
          (row) => row.read<String>('name') == 'remote_id',
        )) {
          await m.addColumn(localPlaylists, localPlaylists.remoteId);
        }
        if (!playlistsInfo.any(
          (row) => row.read<String>('name') == 'remote_name',
        )) {
          await m.addColumn(localPlaylists, localPlaylists.remoteName);
        }
        if (!playlistsInfo.any(
          (row) => row.read<String>('name') == 'last_synced_at',
        )) {
          await m.addColumn(localPlaylists, localPlaylists.lastSyncedAt);
        }
        if (!playlistsInfo.any(
          (row) => row.read<String>('name') == 'link_status',
        )) {
          await m.addColumn(localPlaylists, localPlaylists.linkStatus);
        }
        await m.createTable(spotifyMatchCache);
        await _backfillPlaylistLinkMeta();
      }
      if (from < 25) {
        final downloadsInfo = await customSelect('PRAGMA table_info(downloads)')
            .get();
        if (!downloadsInfo.any(
          (row) => row.read<String>('name') == 'collection_index',
        )) {
          await m.addColumn(downloads, downloads.collectionIndex);
        }
      }
      if (from < 26) {
        await _migrateSearchHistoryQueryKey(m);
      }
      if (from < 27) {
        await m.createTable(askConversations);
        await m.createTable(askMessages);
        await m.createTable(askProactiveDrops);
      }
      if (from < 28) {
        await _migratePlayEvents(m);
      }
    },
  );

  /// Creates [PlayEvents], indexes, and idempotently backfills existing
  /// `history` rows (preserving cumulative `play_count` at `played_at`).
  Future<void> _migratePlayEvents(Migrator m) async {
    await m.createTable(playEvents);
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_play_events_played_at '
      'ON play_events (played_at)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_play_events_video_id '
      'ON play_events (video_id)',
    );
    final hasHistory = await customSelect(
      "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = 'history'",
    ).get();
    if (hasHistory.isEmpty) return;

    final countRow = await customSelect('SELECT COUNT(*) AS c FROM play_events')
        .getSingle();
    if (countRow.read<int>('c') == 0) {
      await customStatement('''
INSERT INTO play_events (
  video_id, title, artist, thumbnail_url, played_at, play_count,
  is_video, duration, is_explicit, content_type, podcast_browse_id
)
SELECT video_id, title, artist, thumbnail_url, played_at,
       CASE WHEN play_count > 0 THEN play_count ELSE 1 END,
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
''');
    }
  }

  /// Adds [SearchHistory.queryKey], collapses duplicate queries, unique index.
  Future<void> _migrateSearchHistoryQueryKey(Migrator m) async {
    final info = await customSelect('PRAGMA table_info(search_history)').get();
    final hasQueryKey = info.any(
      (row) => row.read<String>('name') == 'query_key',
    );
    if (!hasQueryKey) {
      await m.addColumn(searchHistory, searchHistory.queryKey);
    }

    final rows = await select(searchHistory).get();
    final keepIdByKey = <String, int>{};
    final keepAtByKey = <String, DateTime>{};
    for (final row in rows) {
      final key = row.query.trim().toLowerCase();
      if (key.isEmpty) {
        await (delete(searchHistory)..where((t) => t.id.equals(row.id))).go();
        continue;
      }
      await (update(searchHistory)..where((t) => t.id.equals(row.id))).write(
        SearchHistoryCompanion(queryKey: Value(key)),
      );
      final previousAt = keepAtByKey[key];
      if (previousAt == null ||
          row.searchedAt.isAfter(previousAt) ||
          (row.searchedAt.isAtSameMomentAs(previousAt) &&
              row.id > (keepIdByKey[key] ?? 0))) {
        keepIdByKey[key] = row.id;
        keepAtByKey[key] = row.searchedAt;
      }
    }

    final keepIds = keepIdByKey.values.toSet();
    for (final row in rows) {
      final key = row.query.trim().toLowerCase();
      if (key.isEmpty) continue;
      if (!keepIds.contains(row.id)) {
        await (delete(searchHistory)..where((t) => t.id.equals(row.id))).go();
      }
    }

    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_search_history_query_key '
      'ON search_history (query_key)',
    );
  }

  /// Best-effort parse of legacy import descriptions into link columns.
  Future<void> _backfillPlaylistLinkMeta() async {
    final rows = await select(localPlaylists).get();
    for (final row in rows) {
      final parsed = parsePlaylistLinkFromDescription(row.description);
      if (parsed == null) continue;
      if (row.linkStatus == 'linked' && row.remoteId != null) continue;
      await (update(localPlaylists)..where((t) => t.id.equals(row.id))).write(
        LocalPlaylistsCompanion(
          sourceKind: Value(parsed.sourceKind),
          remoteId: Value(parsed.remoteId),
          remoteName: Value(row.name),
          linkStatus: const Value('linked'),
        ),
      );
    }
  }

  Future<void> updateSongMetadata(
    String videoId,
    int duration,
    bool isExplicit,
  ) async {
    await transaction(() async {
      await (update(likedSongs)..where((t) => t.videoId.equals(videoId))).write(
        LikedSongsCompanion(
          duration: Value(duration),
          isExplicit: Value(isExplicit),
        ),
      );
      await (update(history)..where((t) => t.videoId.equals(videoId))).write(
        HistoryCompanion(
          duration: Value(duration),
          isExplicit: Value(isExplicit),
        ),
      );
      await (update(playEvents)..where((t) => t.videoId.equals(videoId))).write(
        PlayEventsCompanion(
          duration: Value(duration),
          isExplicit: Value(isExplicit),
        ),
      );
      await (update(
        playlistEntries,
      )..where((t) => t.videoId.equals(videoId))).write(
        PlaylistEntriesCompanion(
          duration: Value(duration),
          isExplicit: Value(isExplicit),
        ),
      );
    });
  }

  Future<List<String>> getTrackIdsMissingMetadata({int limit = 15}) async {
    final liked =
        await (select(likedSongs)
              ..where((t) => t.duration.isNull())
              ..limit(limit))
            .get();
    final likedIds = liked.map((e) => e.videoId).toList();
    if (likedIds.length >= limit) return likedIds;

    final hist =
        await (select(history)
              ..where((t) => t.duration.isNull())
              ..limit(limit - likedIds.length))
            .get();
    final histIds = hist.map((e) => e.videoId).toList();
    final combined = {...likedIds, ...histIds};
    if (combined.length >= limit) return combined.toList();

    final pl =
        await (select(playlistEntries)
              ..where((t) => t.duration.isNull())
              ..limit(limit - combined.length))
            .get();
    final plIds = pl.map((e) => e.videoId).toList();
    combined.addAll(plIds);
    return combined.toList();
  }

  Future<int> getTrackCountMissingMetadata() async {
    final liked = await customSelect(
      'SELECT COUNT(*) as c FROM liked_songs WHERE duration IS NULL',
    ).getSingle();
    final history = await customSelect(
      'SELECT COUNT(*) as c FROM history WHERE duration IS NULL',
    ).getSingle();
    final playlist = await customSelect(
      'SELECT COUNT(*) as c FROM playlist_entries WHERE duration IS NULL',
    ).getSingle();
    return liked.read<int>('c') +
        history.read<int>('c') +
        playlist.read<int>('c');
  }

  Future<List<String>> getAlbumIdsMissingArtistId({int limit = 10}) async {
    final albums =
        await (select(likedAlbums)
              ..where((t) => t.artistId.isNull())
              ..limit(limit))
            .get();
    return albums.map((e) => e.albumId).toList();
  }

  Future<void> updateAlbumArtistId(String albumId, String artistId) async {
    await (update(likedAlbums)..where((t) => t.albumId.equals(albumId))).write(
      LikedAlbumsCompanion(artistId: Value(artistId)),
    );
  }

  Future<int> getAlbumCountMissingArtistId() async {
    final result = await customSelect(
      'SELECT COUNT(*) as c FROM liked_albums WHERE artist_id IS NULL',
    ).getSingle();
    return result.read<int>('c');
  }
}

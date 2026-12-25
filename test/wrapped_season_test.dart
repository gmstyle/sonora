import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sonora/core/utils/wrapped_window.dart';
import 'package:sonora/data/datasources/local/daos/downloads_dao.dart';
import 'package:sonora/data/datasources/local/daos/history_dao.dart';
import 'package:sonora/data/datasources/local/daos/library_dao.dart';
import 'package:sonora/data/datasources/local/daos/playlists_dao.dart';
import 'package:sonora/data/datasources/local/database.dart';
import 'package:sonora/data/repositories/library_repository_impl.dart';
import 'package:sonora/domain/usecases/backup/export_backup_use_case.dart';
import 'package:sonora/domain/usecases/backup/import_backup_use_case.dart';
import 'package:sonora/domain/usecases/backup/merge_library_use_case.dart';
import 'package:sonora/presentation/providers/database_provider.dart';
import 'package:sonora/presentation/providers/settings_provider.dart';
import 'package:sonora/presentation/providers/stats_provider.dart';

LibraryRepositoryImpl _makeRepo(AppDatabase db) => LibraryRepositoryImpl(
  LibraryDao(db),
  PlaylistsDao(db),
  DownloadsDao(db),
  HistoryDao(db),
);

PlayEvent _event({
  required int id,
  required String videoId,
  required String title,
  required String artist,
  required DateTime playedAt,
  int playCount = 1,
  int? duration = 180,
  String contentType = 'song',
  String? podcastBrowseId,
  String? thumbnailUrl,
}) => PlayEvent(
  id: id,
  videoId: videoId,
  title: title,
  artist: artist,
  thumbnailUrl: thumbnailUrl,
  playedAt: playedAt,
  playCount: playCount,
  isVideo: false,
  duration: duration,
  isExplicit: false,
  contentType: contentType,
  podcastBrowseId: podcastBrowseId,
);

void main() {
  group('wrapped_window', () {
    test('activeWrappedYear respects Dec 1 – Jan 7 window boundaries', () {
      expect(activeWrappedYear(DateTime(2026, 6, 15)), isNull);
      expect(activeWrappedYear(DateTime(2026, 11, 30, 23, 59)), isNull);
      expect(activeWrappedYear(DateTime(2026, 12, 1, 0, 0)), 2026);
      expect(activeWrappedYear(DateTime(2026, 12, 31, 23, 59)), 2026);
      expect(activeWrappedYear(DateTime(2027, 1, 1, 0, 0)), 2026);
      expect(activeWrappedYear(DateTime(2027, 1, 7, 23, 59)), 2026);
      expect(activeWrappedYear(DateTime(2027, 1, 8, 0, 0)), isNull);
      expect(isWrappedSeason(DateTime(2026, 12, 25)), isTrue);
      expect(isWrappedSeason(DateTime(2027, 1, 8)), isFalse);
    });

    test('wrappedYearBounds produces half-open calendar year range', () {
      final bounds = wrappedYearBounds(2026);
      expect(bounds.start, DateTime(2026, 1, 1));
      expect(bounds.end, DateTime(2027, 1, 1));
    });
  });

  group('aggregatePlayEventsToStats', () {
    test('groups by videoId while keeping exact per-event distributions', () {
      // 2026-04-06 is Monday (weekday 1), 2026-04-08 is Wednesday (weekday 3).
      final stats = aggregatePlayEventsToStats([
        _event(
          id: 1,
          videoId: 's1',
          title: 'Song One',
          artist: 'Artist A',
          playedAt: DateTime(2026, 4, 6, 9), // Monday 09:00
          duration: 180,
          thumbnailUrl: 'https://example.com/old.jpg',
        ),
        _event(
          id: 2,
          videoId: 's1',
          title: 'Song One',
          artist: 'Artist A',
          playedAt: DateTime(2026, 4, 8, 21), // Wednesday 21:00
          duration: 180,
          thumbnailUrl: 'https://example.com/new.jpg',
        ),
        _event(
          id: 3,
          videoId: 's2',
          title: 'Song Two',
          artist: 'Artist B',
          playedAt: DateTime(2026, 4, 8, 21),
          duration: 180,
        ),
        _event(
          id: 4,
          videoId: 's3',
          title: 'Song Three',
          artist: 'Artist A',
          playedAt: DateTime(2026, 4, 8, 15),
          duration: 180,
        ),
        _event(
          id: 5,
          videoId: 'ep1',
          title: 'Episode One',
          artist: 'Podcast X',
          playedAt: DateTime(2026, 4, 8, 10),
          duration: 600,
          contentType: 'episode',
          podcastBrowseId: 'MPSP_1',
        ),
      ], wrappedYear: 2026);

      expect(stats.isLoading, isFalse);
      expect(stats.wrappedYear, 2026);
      expect(stats.isWrappedAvailable, isTrue);
      expect(stats.totalDurationMinutes, 22);
      expect(stats.podcastDurationMinutes, 10);
      expect(stats.topSongs.first.videoId, 's1');
      expect(stats.topSongs.first.playCount, 2);
      expect(stats.topSongs.first.thumbnailUrl, 'https://example.com/new.jpg');
      expect(stats.topArtists.first.name, 'Artist A');
      expect(stats.topArtists.first.playCount, 3);
      expect(stats.topPodcasts.single.name, 'Podcast X');
      expect(stats.hourlyDistribution[9], 1);
      expect(stats.hourlyDistribution[21], 2);
      expect(stats.hourlyDistribution[15], 1);
      expect(stats.hourlyDistribution[10], 1);
      expect(stats.weeklyDistribution[0], 1); // Monday
      expect(stats.weeklyDistribution[2], 4); // Wednesday
    });

    test('enforces >= 3 distinct music tracks and >= 5 minutes threshold', () {
      final onlyTwoSongs = aggregatePlayEventsToStats([
        _event(
          id: 1,
          videoId: 's1',
          title: 'Song 1',
          artist: 'A',
          playedAt: DateTime(2026, 5, 1),
          duration: 300,
        ),
        _event(
          id: 2,
          videoId: 's2',
          title: 'Song 2',
          artist: 'B',
          playedAt: DateTime(2026, 5, 2),
          duration: 300,
        ),
        _event(
          id: 3,
          videoId: 'ep1',
          title: 'Ep 1',
          artist: 'Pod',
          playedAt: DateTime(2026, 5, 3),
          duration: 600,
          contentType: 'episode',
        ),
      ], wrappedYear: 2026);
      expect(onlyTwoSongs.isWrappedAvailable, isFalse);

      final tooShort = aggregatePlayEventsToStats([
        _event(
          id: 1,
          videoId: 's1',
          title: 'Song 1',
          artist: 'A',
          playedAt: DateTime(2026, 5, 1),
          duration: 60,
        ),
        _event(
          id: 2,
          videoId: 's2',
          title: 'Song 2',
          artist: 'B',
          playedAt: DateTime(2026, 5, 2),
          duration: 60,
        ),
        _event(
          id: 3,
          videoId: 's3',
          title: 'Song 3',
          artist: 'C',
          playedAt: DateTime(2026, 5, 3),
          duration: 60,
        ),
      ], wrappedYear: 2026);
      expect(tooShort.isWrappedAvailable, isFalse);
    });
  });

  group('wrappedStatsProvider and badge lifecycle', () {
    test(
      'gates availability by season, tracks seen year, and isolates years',
      () async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        final dao = HistoryDao(db);

        for (var i = 1; i <= 3; i++) {
          await dao.insertPlayEventRaw(
            '2026_$i',
            'Song 2026 $i',
            'Artist 2026',
            playedAt: DateTime(2026, 5, i, 12),
            duration: 240,
          );
          await dao.insertPlayEventRaw(
            '2027_$i',
            'Song 2027 $i',
            'Artist 2027',
            playedAt: DateTime(2027, 4, i, 12),
            duration: 240,
          );
        }

        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        var now = DateTime(2026, 6, 15);

        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            sharedPreferencesProvider.overrideWithValue(prefs),
            wrappedClockProvider.overrideWithValue(() => now),
          ],
        );
        addTearDown(container.dispose);

        // June: outside season.
        expect(container.read(wrappedStatsProvider).isWrappedAvailable, false);
        expect(container.read(statsWrappedBadgeProvider), false);

        // Dec 2026: active for 2026, unseen badge true.
        now = DateTime(2026, 12, 25);
        container.invalidate(activeWrappedYearProvider);
        container.listen(wrappedStatsProvider, (_, _) {});
        await Future<void>.delayed(const Duration(milliseconds: 50));
        var wrapped = container.read(wrappedStatsProvider);
        expect(wrapped.isWrappedAvailable, true);
        expect(wrapped.wrappedYear, 2026);
        expect(wrapped.topArtists.single.name, 'Artist 2026');
        expect(container.read(statsWrappedBadgeProvider), true);

        // Mark 2026 seen -> badge false in Dec 2026 and Jan 3, 2027.
        await container
            .read(settingsProvider.notifier)
            .markWrappedSeenForYear(2026);
        expect(container.read(statsWrappedBadgeProvider), false);

        now = DateTime(2027, 1, 3);
        container.invalidate(activeWrappedYearProvider);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        wrapped = container.read(wrappedStatsProvider);
        expect(wrapped.isWrappedAvailable, true);
        expect(wrapped.wrappedYear, 2026);
        expect(container.read(statsWrappedBadgeProvider), false);

        // Jan 8, 2027: season closed.
        now = DateTime(2027, 1, 8);
        container.invalidate(activeWrappedYearProvider);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(container.read(wrappedStatsProvider).isWrappedAvailable, false);
        expect(container.read(statsWrappedBadgeProvider), false);

        // Dec 1, 2027: active again for 2027 only, badge resets to true.
        now = DateTime(2027, 12, 1);
        container.invalidate(activeWrappedYearProvider);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        wrapped = container.read(wrappedStatsProvider);
        expect(wrapped.isWrappedAvailable, true);
        expect(wrapped.wrappedYear, 2027);
        expect(wrapped.topArtists.single.name, 'Artist 2027');
        expect(container.read(statsWrappedBadgeProvider), true);
      },
    );
  });

  group('Backup and sync with playEvents', () {
    test('Export/Import round-trips playEvents without duplicating', () async {
      final srcDb = AppDatabase(NativeDatabase.memory());
      final dstDb = AppDatabase(NativeDatabase.memory());
      addTearDown(srcDb.close);
      addTearDown(dstDb.close);

      final srcRepo = _makeRepo(srcDb);
      final dstRepo = _makeRepo(dstDb);

      final t1 = DateTime(2026, 2, 10, 14);
      final t2 = DateTime(2026, 8, 20, 19);
      await srcRepo.insertPlayEvent(
        'vid_a',
        'Song A',
        'Artist A',
        playedAt: t1,
        duration: 210,
      );
      await srcRepo.insertPlayEvent(
        'vid_a',
        'Song A',
        'Artist A',
        playedAt: t2,
        duration: 210,
      );

      final zipPath = await ExportBackupUseCase(srcRepo).execute();
      addTearDown(() async {
        final f = File(zipPath);
        if (await f.exists()) await f.delete();
      });

      final importer = ImportBackupUseCase(dstRepo);
      await importer.execute(zipPath);
      await importer.execute(zipPath);

      final imported = await dstRepo.getPlayEvents();
      expect(imported, hasLength(2));
      expect(imported.map((e) => e.playedAt).toSet(), {t1, t2});
    });

    test(
      'MergeLibraryUseCase handles playEvents and legacy history seed',
      () async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        final repo = _makeRepo(db);
        final merge = MergeLibraryUseCase(repo);

        final legacyAt = DateTime(2026, 4, 1, 18);
        final legacyStats = await merge.execute({
          'history': [
            {
              'videoId': 'legacy_1',
              'title': 'Legacy Song',
              'artist': 'Legacy Artist',
              'playedAt': legacyAt.toIso8601String(),
              'playCount': 5,
              'duration': 200,
            },
          ],
        });
        expect(legacyStats['history'], 1);
        expect(legacyStats['playEvents'], 1);

        final modernAt = DateTime(2026, 9, 1, 20);
        final modernStats = await merge.execute({
          'playEvents': [
            {
              'videoId': 'modern_1',
              'title': 'Modern Song',
              'artist': 'Modern Artist',
              'playedAt': modernAt.toIso8601String(),
              'playCount': 1,
              'duration': 180,
            },
          ],
        });
        expect(modernStats['playEvents'], 1);

        final all = await repo.getPlayEvents();
        expect(all, hasLength(2));
        final byId = {for (final e in all) e.videoId: e};
        expect(byId['legacy_1']!.playCount, 5);
        expect(byId['modern_1']!.playCount, 1);
      },
    );
  });
}

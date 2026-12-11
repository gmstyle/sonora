import 'dart:async';
import 'dart:io';

import 'package:args/args.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sonora/cli/commands/history_command.dart';
import 'package:sonora/cli/sonora_cli_provider.dart';
import 'package:sonora/domain/models/library_models.dart';
import 'package:sonora/domain/repositories/library_repository.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/presentation/features/library/providers/library_provider.dart';
import 'package:sonora/presentation/features/library/widgets/history_tab.dart';
import 'package:sonora/presentation/features/library/widgets/library_header_controls.dart';
import 'package:sonora/presentation/features/search/library_match_section.dart';
import 'package:sonora/presentation/features/search/providers/library_matches_provider.dart';
import 'package:sonora/presentation/providers/android_tv_provider.dart';
import 'package:sonora/presentation/providers/connectivity_provider.dart';
import 'package:sonora/presentation/providers/download_provider.dart';
import 'package:sonora/presentation/providers/library_repository_provider.dart';
import 'package:sonora/presentation/providers/settings_provider.dart';
import 'package:sonora/presentation/providers/youtube_account_provider.dart';
import 'package:sonora/presentation/shared/widgets/action_feedback_listener.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/song_full_provider.dart';
import 'package:sonora/presentation/shared/widgets/feedback_toast.dart';

class _SignedOutYoutubeAccountNotifier extends YoutubeAccountNotifier {
  @override
  YoutubeAccountState build() => const YoutubeAccountState(signedIn: false);
}

class _InMemoryHistoryRepo extends Fake implements LibraryRepository {
  final List<HistoryModel> _entries = [];
  final StreamController<List<HistoryModel>> _controller =
      StreamController<List<HistoryModel>>.broadcast();
  int _nextId = 1;

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(_sortedSnapshot());
    }
  }

  List<HistoryModel> _sortedSnapshot([int limit = 50]) {
    final sorted = List<HistoryModel>.from(_entries)
      ..sort((a, b) => b.playedAt.compareTo(a.playedAt));
    return sorted.take(limit).toList();
  }

  @override
  Stream<List<HistoryModel>> watchRecentHistory({int limit = 50}) async* {
    yield _sortedSnapshot(limit);
    await for (final list in _controller.stream) {
      yield list.take(limit).toList();
    }
  }

  List<HistoryModel> _sortedBy(HistorySortOrder sort, int limit) {
    final byId = <String, HistoryModel>{};
    for (final e in _entries) {
      final prev = byId[e.videoId];
      if (prev == null || e.playedAt.isAfter(prev.playedAt)) {
        byId[e.videoId] = e;
      }
    }
    final list = byId.values.toList();
    switch (sort) {
      case HistorySortOrder.newestFirst:
        list.sort((a, b) => b.playedAt.compareTo(a.playedAt));
      case HistorySortOrder.oldestFirst:
        list.sort((a, b) => a.playedAt.compareTo(b.playedAt));
      case HistorySortOrder.titleAsc:
        list.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
      case HistorySortOrder.titleDesc:
        list.sort(
          (a, b) => b.title.toLowerCase().compareTo(a.title.toLowerCase()),
        );
    }
    return list.take(limit).toList();
  }

  @override
  Stream<int> watchHistoryCount() async* {
    yield _entries.map((e) => e.videoId).toSet().length;
    await for (final _ in _controller.stream) {
      yield _entries.map((e) => e.videoId).toSet().length;
    }
  }

  @override
  Stream<List<HistoryModel>> watchHistory({
    int limit = 50,
    HistorySortOrder sort = HistorySortOrder.newestFirst,
  }) async* {
    yield _sortedBy(sort, limit);
    await for (final _ in _controller.stream) {
      yield _sortedBy(sort, limit);
    }
  }

  @override
  Stream<List<HistoryModel>> watchHistorySearch(
    String query, {
    int limit = 20,
  }) async* {
    List<HistoryModel> match() {
      final needle = query.trim().toLowerCase();
      if (needle.isEmpty) return const [];
      return _sortedBy(HistorySortOrder.newestFirst, _entries.length)
          .where(
            (e) =>
                e.title.toLowerCase().contains(needle) ||
                e.artist.toLowerCase().contains(needle),
          )
          .take(limit)
          .toList();
    }

    yield match();
    await for (final _ in _controller.stream) {
      yield match();
    }
  }

  @override
  Future<void> clearHistory() async {
    _entries.clear();
    _emit();
  }

  @override
  Future<void> deleteHistorySince(DateTime since) async {
    _entries.removeWhere((e) => !e.playedAt.isBefore(since));
    _emit();
  }

  @override
  Stream<List<LikedSongModel>> watchAllLikedSongs() => Stream.value(const []);

  @override
  Stream<List<FollowedArtistModel>> watchAllFollowedArtists() =>
      Stream.value(const []);

  @override
  Stream<List<LocalPlaylistModel>> watchAllPlaylists() =>
      Stream.value(const []);

  @override
  Stream<List<LikedPlaylistModel>> watchAllLikedPlaylists() =>
      Stream.value(const []);

  @override
  Stream<List<LikedAlbumModel>> watchAllLikedAlbums() => Stream.value(const []);

  @override
  Stream<List<LikedPodcastModel>> watchAllLikedPodcasts() =>
      Stream.value(const []);

  @override
  Future<List<HistoryModel>> getRecentHistory({int limit = 50}) async =>
      _sortedSnapshot(limit);

  @override
  Future<void> insertHistoryEntry(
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
  }) async {
    _entries.add(
      HistoryModel(
        id: _nextId++,
        videoId: videoId,
        title: title,
        artist: artist,
        thumbnailUrl: thumbnailUrl,
        playedAt: playedAt,
        playCount: playCount,
        duration: duration,
        isVideo: isVideo,
        isExplicit: isExplicit,
        contentType: contentType,
        podcastBrowseId: podcastBrowseId,
      ),
    );
    _emit();
  }

  @override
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
  }) => insertHistoryEntry(
    videoId,
    title,
    artist,
    thumbnailUrl: thumbnailUrl,
    duration: duration,
    playedAt: DateTime.now(),
    isVideo: isVideo,
    isExplicit: isExplicit,
    contentType: contentType,
    podcastBrowseId: podcastBrowseId,
  );

  @override
  Future<void> deleteHistoryEntry(String videoId) async {
    _entries.removeWhere((e) => e.videoId == videoId);
    _emit();
  }

  @override
  Future<void> deleteHistoryEntries(List<String> videoIds) async {
    final ids = videoIds.toSet();
    _entries.removeWhere((e) => ids.contains(e.videoId));
    _emit();
  }

  @override
  Future<void> restoreHistoryEntries(List<HistoryModel> entries) async {
    final ids = entries.map((e) => e.videoId).toSet();
    _entries.removeWhere((e) => ids.contains(e.videoId));
    _entries.addAll(entries);
    _emit();
  }

  @override
  Stream<LikedSongModel?> watchLikedSong(String videoId) => Stream.value(null);

  @override
  Stream<LikedEpisodeModel?> watchLikedEpisode(String videoId) =>
      Stream.value(null);

  Future<void> dispose() => _controller.close();
}

Future<ProviderContainer> _pumpHistoryHarness(
  WidgetTester tester, {
  required LibraryRepository repo,
  required SharedPreferences prefs,
}) async {
  late ProviderContainer container;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        libraryRepositoryProvider.overrideWithValue(repo),
        isAndroidTvProvider.overrideWithValue(false),
        isOfflineProvider.overrideWithValue(false),
        downloadedIdsProvider.overrideWithValue(const <String>{}),
        youtubeAccountProvider.overrideWith(
          _SignedOutYoutubeAccountNotifier.new,
        ),
        songFullProvider.overrideWith(
          (ref, id) => Future.error('skip enrichment in test'),
        ),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: Consumer(
          builder: (context, ref, _) {
            container = ProviderScope.containerOf(context);
            return const Scaffold(
              body: Stack(
                children: [
                  Column(
                    children: [
                      LibraryHeaderControls(showViewSwitcher: false),
                      Expanded(child: HistoryTab()),
                    ],
                  ),
                  ActionFeedbackListener(),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
  container.read(libraryActiveTabProvider.notifier).update(LibraryTab.history);
  await tester.pumpAndSettle();
  return container;
}

void main() {
  late _InMemoryHistoryRepo repo;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    repo = _InMemoryHistoryRepo();
  });

  tearDown(() async {
    FeedbackToast.dismiss();
    await repo.dispose();
  });

  group('HistoryTab selective removal', () {
    testWidgets('single-item remove button deletes row and Undo restores it', (
      tester,
    ) async {
      final playedAt = DateTime(2025, 6, 1, 12, 0);
      await repo.insertHistoryEntry(
        'vid1',
        'Track One',
        'Artist A',
        playedAt: playedAt,
        playCount: 5,
      );
      await repo.insertHistoryEntry(
        'vid2',
        'Track Two',
        'Artist B',
        playedAt: DateTime(2025, 6, 1, 11, 0),
        playCount: 2,
      );

      await _pumpHistoryHarness(tester, repo: repo, prefs: prefs);

      expect(find.text('Track One'), findsOneWidget);
      expect(find.text('Track Two'), findsOneWidget);

      await tester.tap(find.byTooltip('Remove from history').first);
      await tester.pumpAndSettle();

      expect(find.text('Track One'), findsNothing);
      expect(find.text('Track Two'), findsOneWidget);
      expect(find.text('Removed from history'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();

      expect(find.text('Track One'), findsOneWidget);
      final rows = await repo.getRecentHistory();
      final restored = rows.firstWhere((r) => r.videoId == 'vid1');
      expect(restored.playCount, 5);
      expect(restored.playedAt, playedAt);
    });

    testWidgets(
      'multi-select flow selects, toggles all, deletes batch, and Undo restores all',
      (tester) async {
        await repo.insertHistoryEntry(
          'vid1',
          'Track One',
          'Artist A',
          playedAt: DateTime(2025, 6, 1, 12, 0),
          playCount: 3,
        );
        await repo.insertHistoryEntry(
          'vid2',
          'Track Two',
          'Artist B',
          playedAt: DateTime(2025, 6, 1, 11, 0),
          playCount: 2,
        );
        await repo.insertHistoryEntry(
          'vid3',
          'Track Three',
          'Artist C',
          playedAt: DateTime(2025, 6, 1, 10, 0),
          playCount: 1,
        );

        await _pumpHistoryHarness(tester, repo: repo, prefs: prefs);

        // Enter multi-select mode.
        await tester.tap(find.byTooltip('Select items'));
        await tester.pumpAndSettle();

        expect(find.text('0 selected'), findsOneWidget);
        expect(find.byType(Checkbox), findsNWidgets(3));
        expect(find.byTooltip('Remove from history'), findsNothing);

        // Select all, then deselect all.
        await tester.tap(find.byTooltip('Select all'));
        await tester.pumpAndSettle();
        expect(find.text('3 selected'), findsOneWidget);

        await tester.tap(find.byTooltip('Deselect all'));
        await tester.pumpAndSettle();
        expect(find.text('0 selected'), findsOneWidget);

        // Select two tracks via row taps.
        await tester.tap(find.text('Track One'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Track Three'));
        await tester.pumpAndSettle();
        expect(find.text('2 selected'), findsOneWidget);

        // Delete selected batch.
        await tester.tap(find.byTooltip('Delete'));
        await tester.pumpAndSettle();

        expect(find.byType(Checkbox), findsNothing);
        expect(find.text('Track One'), findsNothing);
        expect(find.text('Track Two'), findsOneWidget);
        expect(find.text('Track Three'), findsNothing);
        expect(find.text('2 items removed from history'), findsOneWidget);

        // Undo restores both tracks.
        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();

        expect(find.text('Track One'), findsOneWidget);
        expect(find.text('Track Two'), findsOneWidget);
        expect(find.text('Track Three'), findsOneWidget);
      },
    );

    testWidgets('switching library tab exits history selection mode', (
      tester,
    ) async {
      await repo.recordPlay('vid1', 'Track One', 'Artist A');
      final container = await _pumpHistoryHarness(
        tester,
        repo: repo,
        prefs: prefs,
      );

      await tester.tap(find.byTooltip('Select items'));
      await tester.pumpAndSettle();
      expect(container.read(historySelectionProvider).isSelecting, isTrue);

      container
          .read(libraryActiveTabProvider.notifier)
          .update(LibraryTab.favorites);
      await tester.pumpAndSettle();

      expect(container.read(historySelectionProvider).isSelecting, isFalse);
      expect(container.read(historySelectionProvider).selectedIds, isEmpty);
    });

    testWidgets(
      'long-press opens song or episode context menu with Remove from history',
      (tester) async {
        await repo.insertHistoryEntry(
          'song1',
          'My Song',
          'Song Artist',
          playedAt: DateTime(2025, 6, 1, 12, 0),
        );
        await repo.insertHistoryEntry(
          'ep1',
          'My Episode',
          'Podcast Name',
          playedAt: DateTime(2025, 6, 1, 11, 0),
          contentType: 'episode',
          podcastBrowseId: 'MPSP42',
        );

        await _pumpHistoryHarness(tester, repo: repo, prefs: prefs);

        // Long-press song row -> SongContextMenuSheet with Remove from history.
        await tester.longPress(find.text('My Song'));
        await tester.pumpAndSettle();
        final removeSongFinder = find.text('Remove from history');
        expect(removeSongFinder, findsOneWidget);
        expect(find.byIcon(LucideIcons.trash2), findsOneWidget);

        await tester.ensureVisible(removeSongFinder);
        await tester.pumpAndSettle();
        await tester.tap(removeSongFinder);
        await tester.pumpAndSettle();
        expect(find.text('My Song'), findsNothing);
        expect(find.text('My Episode'), findsOneWidget);

        // Long-press episode row -> EpisodeContextMenuSheet with Go to Podcast + Remove from history.
        await tester.longPress(find.text('My Episode'));
        await tester.pumpAndSettle();
        expect(find.text('Go to Podcast'), findsOneWidget);
        final removeEpisodeFinder = find.text('Remove from history');
        expect(removeEpisodeFinder, findsOneWidget);

        await tester.ensureVisible(removeEpisodeFinder);
        await tester.pumpAndSettle();
        await tester.tap(removeEpisodeFinder);
        await tester.pumpAndSettle();
        expect(find.text('My Episode'), findsNothing);

        // Let the auto-dismiss toast timer finish cleanly.
        FeedbackToast.dismiss();
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'shows total count summary and Load more loads remaining items',
      (tester) async {
        final base = DateTime.now();
        for (var i = 0; i < 65; i++) {
          await repo.insertHistoryEntry(
            'vid_$i',
            'Track ${i.toString().padLeft(2, '0')}',
            'Artist $i',
            playedAt: base.subtract(Duration(minutes: i)),
          );
        }

        await _pumpHistoryHarness(tester, repo: repo, prefs: prefs);

        expect(find.text('Showing 50 of 65'), findsOneWidget);

        // Scrolling down triggers automatic infinite-scroll pagination and loads Track 64.
        await tester.scrollUntilVisible(
          find.text('Track 64'),
          500,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Track 64'), findsOneWidget);

        // Scroll back to top to inspect updated summary.
        await tester.drag(find.byType(ListView).first, const Offset(0, 6000));
        await tester.pumpAndSettle();
        expect(find.text('65 items in history'), findsOneWidget);
      },
    );

    testWidgets(
      'groups by date on chronological sort and hides headers on alphabetical sort',
      (tester) async {
        final now = DateTime.now();
        await repo.insertHistoryEntry(
          'today_id',
          'Zeta Song',
          'Artist 1',
          playedAt: now.subtract(const Duration(minutes: 5)),
        );
        await repo.insertHistoryEntry(
          'yesterday_id',
          'Alpha Song',
          'Artist 2',
          playedAt: now.subtract(const Duration(days: 1)),
        );
        await repo.insertHistoryEntry(
          'week_id',
          'Mid Song',
          'Artist 3',
          playedAt: now.subtract(const Duration(days: 4)),
        );

        final container = await _pumpHistoryHarness(
          tester,
          repo: repo,
          prefs: prefs,
        );

        expect(find.text('Today'), findsOneWidget);
        expect(find.text('Yesterday'), findsOneWidget);
        expect(find.text('Last 7 days'), findsOneWidget);

        container
            .read(librarySortTypeProvider.notifier)
            .update(LibrarySortType.alphabetical);
        await tester.pumpAndSettle();

        expect(find.text('Today'), findsNothing);
        expect(find.text('Yesterday'), findsNothing);
        expect(find.text('Last 7 days'), findsNothing);
      },
    );

    testWidgets(
      'clear history dialog supports time ranges and deletes only selected range',
      (tester) async {
        final now = DateTime.now();
        await repo.insertHistoryEntry(
          'recent_1',
          'Just Played',
          'Artist A',
          playedAt: now.subtract(const Duration(minutes: 15)),
        );
        await repo.insertHistoryEntry(
          'old_1',
          'Played Yesterday',
          'Artist B',
          playedAt: now.subtract(const Duration(hours: 30)),
        );

        await _pumpHistoryHarness(tester, repo: repo, prefs: prefs);

        await tester.tap(find.byTooltip('Clear'));
        await tester.pumpAndSettle();

        expect(find.text('Last hour'), findsOneWidget);
        expect(find.text('Last 24 hours'), findsOneWidget);
        expect(find.text('Last 7 days'), findsOneWidget);
        expect(find.text('All history (2)'), findsOneWidget);

        // Default is Last hour -> confirm Clear.
        await tester.tap(find.widgetWithText(FilledButton, 'Clear'));
        await tester.pumpAndSettle();

        expect(find.text('Just Played'), findsNothing);
        expect(find.text('Played Yesterday'), findsOneWidget);

        FeedbackToast.dismiss();
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'hybrid Search LibraryMatchSection finds older history and allows removal',
      (tester) async {
        final now = DateTime.now();
        await repo.insertHistoryEntry(
          'ancient_hit',
          'Hidden Gem Classic',
          'Rare Artist',
          playedAt: DateTime(2021, 5, 1),
        );
        for (var i = 0; i < 55; i++) {
          await repo.insertHistoryEntry(
            'recent_$i',
            'Track $i',
            'Other $i',
            playedAt: now.subtract(Duration(minutes: i)),
          );
        }

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              libraryRepositoryProvider.overrideWithValue(repo),
              isAndroidTvProvider.overrideWithValue(false),
              isOfflineProvider.overrideWithValue(false),
              downloadedIdsProvider.overrideWithValue(const <String>{}),
              youtubeAccountProvider.overrideWith(
                _SignedOutYoutubeAccountNotifier.new,
              ),
              songFullProvider.overrideWith(
                (ref, id) => Future.error('skip enrichment in test'),
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('en'),
              home: Scaffold(
                body: Stack(
                  children: [
                    Consumer(
                      builder: (context, ref, _) {
                        final matches = ref.watch(
                          libraryMatchesProvider('hidden gem'),
                        );
                        return SingleChildScrollView(
                          child: LibraryMatchSection(
                            matches: matches,
                            filter: 0,
                            inset: 16,
                          ),
                        );
                      },
                    ),
                    const ActionFeedbackListener(),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Hidden Gem Classic'), findsOneWidget);

        await tester.longPress(find.text('Hidden Gem Classic'));
        await tester.pumpAndSettle();
        final removeFinder = find.text('Remove from history');
        expect(removeFinder, findsOneWidget);
        await tester.ensureVisible(removeFinder);
        await tester.pumpAndSettle();
        await tester.tap(removeFinder);
        await tester.pumpAndSettle();

        expect(find.text('Hidden Gem Classic'), findsNothing);

        FeedbackToast.dismiss();
        await tester.pumpAndSettle();
      },
    );
  });

  group('HistoryCommand CLI --remove', () {
    ArgParser buildHistoryParser() => ArgParser()
      ..addOption('limit', abbr: 'l', defaultsTo: '20')
      ..addOption('remove', abbr: 'r')
      ..addFlag('clear', negatable: false)
      ..addFlag('json', negatable: false);

    test('removes a single entry and supports JSON output', () async {
      final dir = await Directory.systemTemp.createTemp('sonora_cli_hist_');
      addTearDown(() async {
        if (await dir.exists()) await dir.delete(recursive: true);
      });

      final provider = SonoraCliProvider(
        databasePath: p.join(dir.path, 'sonora.sqlite'),
      );
      await provider.initializeLocal();
      addTearDown(provider.dispose);

      await provider.libraryRepo.recordPlay('vid1', 'Song 1', 'Artist 1');
      await provider.libraryRepo.recordPlay('vid2', 'Song 2', 'Artist 2');

      final parser = buildHistoryParser();
      final out = await HistoryCommand(
        provider,
        true,
      ).execute(parser.parse(['--remove', 'vid1', '--json']));

      expect(out.exitCode, 0);
      expect(out.data, {'command': 'history', 'removed': 'vid1'});

      final remaining = await provider.libraryRepo.getRecentHistory();
      expect(remaining.length, 1);
      expect(remaining.single.videoId, 'vid2');
    });

    test('rejects combining --clear and --remove', () async {
      final dir = await Directory.systemTemp.createTemp('sonora_cli_hist_err_');
      addTearDown(() async {
        if (await dir.exists()) await dir.delete(recursive: true);
      });

      final provider = SonoraCliProvider(
        databasePath: p.join(dir.path, 'sonora.sqlite'),
      );
      await provider.initializeLocal();
      addTearDown(provider.dispose);

      final parser = buildHistoryParser();
      final out = await HistoryCommand(
        provider,
        false,
      ).execute(parser.parse(['--clear', '--remove', 'vid1']));

      expect(out.exitCode, 1);
      expect(out.text, contains('Cannot combine'));
    });
  });
}

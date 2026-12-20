import 'package:audio_service/audio_service.dart';
import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonora/core/theme/player_colors.dart';
import 'package:sonora/domain/models/queue_section.dart';
import 'package:sonora/domain/models/queue_track.dart';
import 'package:sonora/domain/repositories/music_repository.dart';
import 'package:sonora/domain/repositories/queue_repository.dart';
import 'package:sonora/domain/usecases/player/play_video_id_use_case.dart';
import 'package:sonora/domain/usecases/player/start_radio_use_case.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/presentation/features/player/playback_engine.dart';
import 'package:sonora/presentation/features/player/queue_controller.dart';
import 'package:sonora/presentation/features/player/widgets/queue_sheet.dart';
import 'package:sonora/presentation/features/tv/screens/tv_now_playing_screen.dart';
import 'package:sonora/presentation/providers/connectivity_provider.dart';
import 'package:sonora/presentation/providers/player_provider.dart';
import 'package:sonora/presentation/providers/settings_provider.dart';
import 'package:sonora/presentation/providers/start_radio_use_case_provider.dart';
import 'package:sonora/presentation/providers/watch_queue_tuner_provider.dart';

import 'helpers/fake_playback_engine.dart';

class _StubMusicRepository extends Fake implements MusicRepository {
  WatchPlaylistResult result = WatchPlaylistResult(tracks: const []);
  final List<
    ({String? videoId, String? playlistId, bool radio, String? params})
  >
  calls = [];
  bool shouldThrow = false;

  @override
  Future<WatchPlaylistResult> getWatchPlaylist({
    String? videoId,
    String? playlistId,
    bool radio = false,
    bool shuffle = false,
    String? params,
  }) async {
    calls.add((
      videoId: videoId,
      playlistId: playlistId,
      radio: radio,
      params: params,
    ));
    if (shouldThrow) throw StateError('network error');
    return result;
  }
}

class _StubPlayVideoIdUseCase extends Fake implements PlayVideoIdUseCase {}

class _FakeQueueRepo extends Fake implements QueueRepository {}

class _FakePlayerNotifier extends PlayerNotifier {
  final PlayerState initialState;
  final List<List<MediaItem>> replacedUpNext = [];

  _FakePlayerNotifier(this.initialState);

  @override
  PlayerState build() => initialState;

  @override
  Future<void> replaceUpNext(List<MediaItem> items) async {
    replacedUpNext.add(items);
    final userQueue = state.userQueue;
    final upNext = [
      for (final item in items)
        item.copyWith(extras: {...?item.extras, 'section': 'upnext'}),
    ];
    state = state.copyWith(
      queue: [...userQueue, ...upNext],
      upNextQueue: upNext,
      upNextStartIndex: upNext.isEmpty ? null : userQueue.length,
    );
  }
}

class _FakeSettingsNotifier extends SettingsNotifier {
  final bool autoPlayUpNext;

  _FakeSettingsNotifier({this.autoPlayUpNext = true});

  @override
  Settings build() => Settings(autoPlayUpNext: autoPlayUpNext);
}

MediaItem _track(
  String id, {
  String title = 'Track',
  String section = 'user',
  String contentType = 'song',
}) {
  final base = QueueTrack(
    videoId: id,
    title: title,
    artist: 'Artist',
    duration: const Duration(minutes: 3),
    contentType: contentType,
  ).toFreshMediaItem();
  return base.copyWith(extras: {...?base.extras, 'section': section});
}

List<WatchQueueChip> _sampleChips() => const [
  WatchQueueChip(
    title: 'All',
    params: 'p_all',
    isSelected: true,
    uniqueId: '1',
  ),
  WatchQueueChip(title: 'Popular', params: 'p_pop', uniqueId: '2'),
  WatchQueueChip(title: 'Discover', params: 'p_disc', uniqueId: '3'),
  WatchQueueChip(title: 'Deep cuts', params: 'p_deep', uniqueId: '4'),
];

WatchTrack _watchTrack(String id, String title) => WatchTrack(
  videoId: id,
  title: title,
  artists: [ArtistBasic(artistId: 'UC1', name: 'Daft Punk')],
  duration: 210,
  thumbnails: const [],
);

void main() {
  setUp(clearWatchQueueTunerCache);
  tearDown(clearWatchQueueTunerCache);

  group('StartRadioUseCase.fetchTunedUpNext', () {
    test(
      'forwards params and playlistId, excludes seed track, and returns chips',
      () async {
        final repo = _StubMusicRepository()
          ..result = WatchPlaylistResult(
            tracks: [
              _watchTrack('seed1234567', 'Seed Track'),
              _watchTrack('next1234567', 'Next 1'),
              _watchTrack('next2345678', 'Next 2'),
            ],
            chips: _sampleChips(),
          );
        final useCase = StartRadioUseCase(repo, _StubPlayVideoIdUseCase());

        final tuned = await useCase.fetchTunedUpNext(
          videoId: 'seed1234567',
          playlistId: 'RDAMVMseed1234567',
          params: 'p_disc',
        );

        expect(repo.calls, hasLength(1));
        expect(repo.calls.first.videoId, 'seed1234567');
        expect(repo.calls.first.playlistId, 'RDAMVMseed1234567');
        expect(repo.calls.first.params, 'p_disc');
        expect(repo.calls.first.radio, isFalse);
        expect(tuned.pendingItems.map((e) => e.id), [
          'next1234567',
          'next2345678',
        ]);
        expect(
          tuned.pendingItems.every((e) => e.extras?['needsUrl'] == true),
          isTrue,
        );
        expect(tuned.chips.map((c) => c.title), [
          'All',
          'Popular',
          'Discover',
          'Deep cuts',
        ]);
      },
    );
  });

  group('QueueController.replaceUpNext', () {
    test('purges non-current upnext items, keeps current & user queue, appends tagged items', () async {
      final userCurrent = _track('u1', title: 'User Current', section: 'user');
      final userNext = _track('u2', title: 'User Next', section: 'user');
      final oldUpNext = _track('up_old', title: 'Old Auto', section: 'upnext');
      final engine = FakePlaybackEngine(
        playlist: EnginePlaylist(
          index: 0,
          medias: [
            EngineMedia(uri: 'u1', mediaItem: userCurrent),
            EngineMedia(uri: 'u2', mediaItem: userNext),
            EngineMedia(uri: 'up_old', mediaItem: oldUpNext),
          ],
        ),
      );
      addTearDown(engine.dispose);

      final controller = QueueController(
        engine: engine,
        queueRepo: _FakeQueueRepo(),
        getQueue: () =>
            engine.playlist.medias.map((m) => m.mediaItem).nonNulls.toList(),
        getShuffleMode: () => AudioServiceShuffleMode.none,
        getRepeatMode: () => AudioServiceRepeatMode.none,
        updateQueueStream: (_) {},
      );

      await controller.replaceUpNext([
        _track('up_new1', title: 'New Auto 1'),
        _track('up_new2', title: 'New Auto 2'),
      ]);

      final items = engine.playlist.medias.map((m) => m.mediaItem!).toList();
      expect(items.map((e) => e.id), ['u1', 'u2', 'up_new1', 'up_new2']);
      expect(QueueController.sectionOf(items[0]), QueueSection.user);
      expect(QueueController.sectionOf(items[1]), QueueSection.user);
      expect(QueueController.sectionOf(items[2]), QueueSection.upnext);
      expect(QueueController.sectionOf(items[3]), QueueSection.upnext);
    });
  });

  group('watchQueueTunerProvider', () {
    test('loads chips, caches per videoId, and updates upnext on selectChip', () async {
      final repo = _StubMusicRepository()
        ..result = WatchPlaylistResult(
          tracks: [
            _watchTrack('seed1234567', 'Seed'),
            _watchTrack('disc1234567', 'Discover Track'),
          ],
          chips: _sampleChips(),
        );
      final useCase = StartRadioUseCase(repo, _StubPlayVideoIdUseCase());
      final current = _track('seed1234567', title: 'Seed');
      final fakePlayer = _FakePlayerNotifier(
        PlayerState(
          queue: [current],
          currentIndex: 0,
          currentSong: current,
          isQueueSynced: true,
        ),
      );

      final container = ProviderContainer(
        overrides: [
          isOfflineProvider.overrideWithValue(false),
          settingsProvider.overrideWith(() => _FakeSettingsNotifier()),
          startRadioUseCaseProvider.overrideWithValue(useCase),
          playerStateProvider.overrideWith(() => fakePlayer),
        ],
      );
      addTearDown(container.dispose);

      final sub = container.listen(watchQueueTunerProvider, (_, _) {});
      addTearDown(sub.close);

      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      final loaded = container.read(watchQueueTunerProvider);
      expect(loaded.chips.map((c) => c.title), [
        'All',
        'Popular',
        'Discover',
        'Deep cuts',
      ]);
      expect(repo.calls, hasLength(1));

      // Selecting "Discover" fetches with chip params and calls replaceUpNext.
      repo.result = WatchPlaylistResult(
        tracks: [
          _watchTrack('seed1234567', 'Seed'),
          _watchTrack('disc1234567', 'Discover Track'),
        ],
        chips: const [
          WatchQueueChip(title: 'All', params: 'p_all', uniqueId: '1'),
          WatchQueueChip(title: 'Popular', params: 'p_pop', uniqueId: '2'),
          WatchQueueChip(
            title: 'Discover',
            params: 'p_disc',
            isSelected: true,
            uniqueId: '3',
          ),
          WatchQueueChip(title: 'Deep cuts', params: 'p_deep', uniqueId: '4'),
        ],
      );
      final discoverChip = loaded.chips[2];
      final ok = await container
          .read(watchQueueTunerProvider.notifier)
          .selectChip(discoverChip);

      expect(ok, isTrue);
      expect(repo.calls.last.params, 'p_disc');
      expect(fakePlayer.replacedUpNext, hasLength(1));
      expect(fakePlayer.replacedUpNext.first.map((e) => e.id), ['disc1234567']);
      expect(
        container
            .read(watchQueueTunerProvider)
            .chips
            .firstWhere((c) => c.title == 'Discover')
            .isSelected,
        isTrue,
      );
    });

    test(
      'skips fetch when offline, autoplay disabled, or playing an episode',
      () async {
        final repo = _StubMusicRepository()
          ..result = WatchPlaylistResult(
            tracks: const [],
            chips: _sampleChips(),
          );
        final useCase = StartRadioUseCase(repo, _StubPlayVideoIdUseCase());
        final song = _track('seed1234567', title: 'Seed');
        final episode = _track(
          'ep123456789',
          title: 'Episode',
          contentType: 'episode',
        );

        for (final tc in [
          (offline: true, autoplay: true, item: song),
          (offline: false, autoplay: false, item: song),
          (offline: false, autoplay: true, item: episode),
        ]) {
          final container = ProviderContainer(
            overrides: [
              isOfflineProvider.overrideWithValue(tc.offline),
              settingsProvider.overrideWith(
                () => _FakeSettingsNotifier(autoPlayUpNext: tc.autoplay),
              ),
              startRadioUseCaseProvider.overrideWithValue(useCase),
              playerStateProvider.overrideWith(
                () => _FakePlayerNotifier(
                  PlayerState(
                    queue: [tc.item],
                    currentIndex: 0,
                    currentSong: tc.item,
                    isQueueSynced: true,
                  ),
                ),
              ),
            ],
          );
          final sub = container.listen(watchQueueTunerProvider, (_, _) {});
          await Future<void>.delayed(Duration.zero);
          expect(container.read(watchQueueTunerProvider).hasChips, isFalse);
          sub.close();
          container.dispose();
        }
        expect(repo.calls, isEmpty);
      },
    );

    test('clears applyingChipKey and returns false on error', () async {
      final repo = _StubMusicRepository()
        ..result = WatchPlaylistResult(tracks: const [], chips: _sampleChips());
      final useCase = StartRadioUseCase(repo, _StubPlayVideoIdUseCase());
      final current = _track('seed1234567', title: 'Seed');
      final fakePlayer = _FakePlayerNotifier(
        PlayerState(
          queue: [current],
          currentIndex: 0,
          currentSong: current,
          isQueueSynced: true,
        ),
      );

      final container = ProviderContainer(
        overrides: [
          isOfflineProvider.overrideWithValue(false),
          settingsProvider.overrideWith(() => _FakeSettingsNotifier()),
          startRadioUseCaseProvider.overrideWithValue(useCase),
          playerStateProvider.overrideWith(() => fakePlayer),
        ],
      );
      addTearDown(container.dispose);

      final sub = container.listen(watchQueueTunerProvider, (_, _) {});
      addTearDown(sub.close);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      repo.shouldThrow = true;
      final ok = await container
          .read(watchQueueTunerProvider.notifier)
          .selectChip(container.read(watchQueueTunerProvider).chips[1]);

      expect(ok, isFalse);
      expect(container.read(watchQueueTunerProvider).isApplying, isFalse);
      expect(fakePlayer.replacedUpNext, isEmpty);
    });
  });

  group('QueueSheet tuner chips', () {
    testWidgets(
      'renders chips under UP NEXT and triggers replaceUpNext on tap',
      (tester) async {
        final repo = _StubMusicRepository()
          ..result = WatchPlaylistResult(
            tracks: [_watchTrack('disc1234567', 'Discover Hit')],
            chips: _sampleChips(),
          );
        final useCase = StartRadioUseCase(repo, _StubPlayVideoIdUseCase());
        final current = _track('seed1234567', title: 'Seed Track');
        final fakePlayer = _FakePlayerNotifier(
          PlayerState(
            queue: [current],
            userQueue: [current],
            currentIndex: 0,
            currentSong: current,
            isQueueSynced: true,
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              isOfflineProvider.overrideWithValue(false),
              settingsProvider.overrideWith(() => _FakeSettingsNotifier()),
              startRadioUseCaseProvider.overrideWithValue(useCase),
              playerStateProvider.overrideWith(() => fakePlayer),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
              theme: ThemeData.dark().copyWith(
                extensions: [PlayerColors.standard()],
              ),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(body: QueueSheet()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('All'), findsOneWidget);
        expect(find.text('Popular'), findsOneWidget);
        expect(find.text('Discover'), findsOneWidget);
        expect(find.text('Deep cuts'), findsOneWidget);

        await tester.tap(find.text('Discover'));
        await tester.pumpAndSettle();

        expect(fakePlayer.replacedUpNext, hasLength(1));
        expect(fakePlayer.replacedUpNext.first.first.id, 'disc1234567');
      },
    );

    testWidgets('hides tuner chips when offline', (tester) async {
      final repo = _StubMusicRepository()
        ..result = WatchPlaylistResult(tracks: const [], chips: _sampleChips());
      final useCase = StartRadioUseCase(repo, _StubPlayVideoIdUseCase());
      final current = _track('seed1234567', title: 'Seed Track');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            isOfflineProvider.overrideWithValue(true),
            settingsProvider.overrideWith(() => _FakeSettingsNotifier()),
            startRadioUseCaseProvider.overrideWithValue(useCase),
            playerStateProvider.overrideWith(
              () => _FakePlayerNotifier(
                PlayerState(
                  queue: [current],
                  currentIndex: 0,
                  currentSong: current,
                  isQueueSynced: true,
                ),
              ),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            theme: ThemeData.dark().copyWith(
              extensions: [PlayerColors.standard()],
            ),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: QueueSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Discover'), findsNothing);
      expect(repo.calls, isEmpty);
    });
  });

  group('TvQueueDrawer tuner chips', () {
    testWidgets(
      'renders TUNE UP NEXT chips on TV when online and updates queue on tap',
      (tester) async {
        tester.view.physicalSize = const Size(960, 540);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final repo = _StubMusicRepository()
          ..result = WatchPlaylistResult(
            tracks: [_watchTrack('deep1234567', 'Deep Cut Track')],
            chips: _sampleChips(),
          );
        final useCase = StartRadioUseCase(repo, _StubPlayVideoIdUseCase());
        final current = _track('seed1234567', title: 'Seed Track');
        final fakePlayer = _FakePlayerNotifier(
          PlayerState(
            queue: [current],
            userQueue: [current],
            currentIndex: 0,
            currentSong: current,
            isQueueSynced: true,
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              isOfflineProvider.overrideWithValue(false),
              settingsProvider.overrideWith(() => _FakeSettingsNotifier()),
              startRadioUseCaseProvider.overrideWithValue(useCase),
              playerStateProvider.overrideWith(() => fakePlayer),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: Stack(
                  children: [
                    TvQueueDrawer(
                      queue: [current],
                      currentSong: current,
                      onClose: () {},
                      onSelectTrack: (_) {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('TUNE UP NEXT'), findsOneWidget);
        expect(find.text('Discover'), findsOneWidget);

        await tester.tap(find.text('Discover'));
        await tester.pumpAndSettle();

        expect(fakePlayer.replacedUpNext, hasLength(1));
        expect(fakePlayer.replacedUpNext.first.first.id, 'deep1234567');
      },
    );
  });
}

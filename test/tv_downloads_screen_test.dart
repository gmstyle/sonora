import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonora/domain/models/library_models.dart';
import 'package:sonora/domain/usecases/player/play_video_id_use_case.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/presentation/features/tv/screens/tv_downloads_screen.dart';
import 'package:sonora/presentation/providers/android_tv_provider.dart';
import 'package:sonora/presentation/providers/connectivity_provider.dart';
import 'package:sonora/presentation/providers/download_provider.dart';
import 'package:sonora/presentation/providers/play_video_id_use_case_provider.dart';
import 'package:sonora/presentation/providers/player_provider.dart';

class _FakePlayVideoIdUseCase extends Fake implements PlayVideoIdUseCase {
  @override
  Future<String> resolveUrl(String videoId) async => 'file:///tmp/$videoId.m4a';
}

class _RecordingPlayer extends PlayerNotifier {
  List<MediaItem>? lastItems;
  int? lastInitialIndex;

  @override
  PlayerState build() => const PlayerState();

  @override
  Future<void> playNow(List<MediaItem> items, {int initialIndex = 0}) async {
    lastItems = items;
    lastInitialIndex = initialIndex;
  }
}

class _FakeActiveDownloads extends DownloadsNotifier {
  final Map<String, ActiveDownload> initial;
  final List<String> retriedIds = [];

  _FakeActiveDownloads(this.initial);

  @override
  Map<String, ActiveDownload> build() => initial;

  @override
  Future<void> retry(String videoId) async {
    retriedIds.add(videoId);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final sampleDownloads = [
    DownloadModel(
      videoId: 't1',
      title: 'Intro',
      artist: 'Jamilah Barry',
      status: 'completed',
      localPath: '/storage/Downloads/Sonora/Jamilah Barry - Full Circle/t1.m4a',
      collectionId: 'alb1',
      collectionType: 'album',
      collectionName: 'Full Circle',
      collectionIndex: 0,
      fileSize: 1024 * 1024,
      downloadedAt: DateTime(2026, 12, 1),
    ),
    DownloadModel(
      videoId: 't2',
      title: 'Outro',
      artist: 'Jamilah Barry',
      status: 'completed',
      localPath: '/storage/Downloads/Sonora/Jamilah Barry - Full Circle/t2.m4a',
      collectionId: 'alb1',
      collectionType: 'album',
      collectionName: 'Full Circle',
      collectionIndex: 1,
      fileSize: 2 * 1024 * 1024,
      downloadedAt: DateTime(2026, 12, 1),
    ),
    DownloadModel(
      videoId: 'i1',
      title: 'Moody',
      artist: 'Folder Artist',
      status: 'completed',
      localPath: '/storage/Downloads/Sonora/Late Night/i1.m4a',
      fileSize: 512 * 1024,
      downloadedAt: DateTime(2026, 11, 1),
    ),
    DownloadModel(
      videoId: 's1',
      title: 'Loose Single',
      artist: 'Solo Artist',
      status: 'completed',
      localPath: '/storage/Downloads/Sonora/Loose Single-s1.m4a',
      fileSize: 512 * 1024,
      downloadedAt: DateTime(2026, 10, 1),
    ),
  ];

  Future<ProviderContainer> pumpTvDownloads(
    WidgetTester tester, {
    bool embedded = false,
    bool isOffline = false,
    Map<String, ActiveDownload> active = const {},
    _FakeActiveDownloads? activeNotifier,
  }) async {
    tester.view.physicalSize = const Size(960, 540);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isAndroidTvProvider.overrideWithValue(true),
          isOfflineProvider.overrideWithValue(isOffline),
          allDownloadsProvider.overrideWith(
            (ref) => Stream.value(sampleDownloads),
          ),
          activeDownloadsProvider.overrideWith(
            () => activeNotifier ?? _FakeActiveDownloads(active),
          ),
          playVideoIdUseCaseProvider.overrideWithValue(
            _FakePlayVideoIdUseCase(),
          ),
          playerStateProvider.overrideWith(_RecordingPlayer.new),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: TvDownloadsScreen(embedded: embedded)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
  }

  testWidgets(
    'All tab displays grouped shelves, album artist, and storage total',
    (tester) async {
      await pumpTvDownloads(tester);

      expect(find.text('Downloads'), findsOneWidget);
      expect(find.text('ALBUMS'), findsOneWidget);
      expect(find.text('PLAYLISTS'), findsOneWidget);
      expect(find.text('Full Circle'), findsOneWidget);
      expect(find.text('Jamilah Barry'), findsOneWidget);
      expect(find.text('4.0 MB'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('selecting Albums chip shows poster grid without playlists', (
    tester,
  ) async {
    await pumpTvDownloads(tester);

    await tester.tap(find.text('Albums (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Full Circle'), findsOneWidget);
    expect(find.text('Late Night'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'selecting album opens TvDownloadCollectionScreen split view and plays from chosen track',
    (tester) async {
      final container = await pumpTvDownloads(tester);

      await tester.tap(find.text('Full Circle'));
      await tester.pumpAndSettle();

      expect(find.text('Back'), findsOneWidget);
      expect(find.text('Play all'), findsOneWidget);
      expect(find.text('Shuffle play'), findsOneWidget);
      expect(find.text('Add to Queue'), findsOneWidget);
      expect(find.text('Delete collection'), findsOneWidget);
      expect(find.text('Intro'), findsOneWidget);
      expect(find.text('Outro'), findsOneWidget);

      await tester.tap(find.text('Outro'));
      await tester.pumpAndSettle();

      final player =
          container.read(playerStateProvider.notifier) as _RecordingPlayer;
      expect(player.lastItems?.map((i) => i.title).toList(), [
        'Intro',
        'Outro',
      ]);
      expect(player.lastInitialIndex, 1);

      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();
      expect(find.text('ALBUMS'), findsOneWidget);
    },
  );

  testWidgets(
    'selecting Singles chip shows Play all, Shuffle play, and track row',
    (tester) async {
      await pumpTvDownloads(tester);

      await tester.tap(find.text('Singles (1)'));
      await tester.pumpAndSettle();

      expect(find.text('Play all'), findsOneWidget);
      expect(find.text('Shuffle play'), findsOneWidget);
      expect(find.text('Loose Single'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Active Downloads chip appears when items fail and shows Retry failed and Cancel all',
    (tester) async {
      await pumpTvDownloads(
        tester,
        active: {
          'err1': const ActiveDownload(
            videoId: 'err1',
            title: 'Broken Track',
            artist: 'Artist',
            status: DownloadStatus.error,
            error: DownloadError.network,
          ),
        },
      );

      final activeChip = find.text('Active Downloads (1)');
      expect(activeChip, findsOneWidget);
      await tester.ensureVisible(activeChip);
      await tester.pumpAndSettle();
      await tester.tap(activeChip);
      await tester.pumpAndSettle();

      expect(find.text('Retry failed'), findsOneWidget);
      expect(find.text('Cancel all'), findsOneWidget);
      expect(find.text('Broken Track'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('embedded mode omits standalone Downloads title', (tester) async {
    await pumpTvDownloads(tester, embedded: true);

    expect(find.text('Downloads'), findsNothing);
    expect(find.text('ALBUMS'), findsOneWidget);
    expect(find.text('Full Circle'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'honors pre-selected DownloadsNavTab.active in downloadsNavTabProvider',
    (tester) async {
      final container = await pumpTvDownloads(
        tester,
        embedded: true,
        active: {
          'err-1': const ActiveDownload(
            videoId: 'err-1',
            title: 'Queued Failed Track',
            artist: 'Artist X',
            status: DownloadStatus.error,
            error: DownloadError.network,
          ),
        },
      );

      container
          .read(downloadsNavTabProvider.notifier)
          .update(DownloadsNavTab.active);
      await tester.pumpAndSettle();

      expect(find.text('Retry failed'), findsOneWidget);
      expect(find.text('Cancel all'), findsOneWidget);
      expect(find.text('Queued Failed Track'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('disables Retry failed and row retry on TV when offline', (
    tester,
  ) async {
    final fakeActive = _FakeActiveDownloads({
      'err-off': const ActiveDownload(
        videoId: 'err-off',
        title: 'Offline TV Track',
        artist: 'Artist X',
        status: DownloadStatus.error,
        error: DownloadError.network,
      ),
    });

    final container = await pumpTvDownloads(
      tester,
      embedded: true,
      isOffline: true,
      activeNotifier: fakeActive,
    );

    container
        .read(downloadsNavTabProvider.notifier)
        .update(DownloadsNavTab.active);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Retry failed'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Offline TV Track'));
    await tester.pumpAndSettle();

    expect(fakeActive.retriedIds, isEmpty);
    expect(tester.takeException(), isNull);
  });
}

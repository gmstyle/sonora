import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sonora/domain/models/library_models.dart';
import 'package:sonora/domain/usecases/player/play_video_id_use_case.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/presentation/features/downloads/widgets/completed_downloads_view.dart';
import 'package:sonora/presentation/providers/connectivity_provider.dart';
import 'package:sonora/presentation/providers/download_provider.dart';
import 'package:sonora/presentation/providers/play_video_id_use_case_provider.dart';
import 'package:sonora/presentation/providers/player_provider.dart';
import 'package:sonora/presentation/providers/settings_provider.dart';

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
  final List<String> deletedIds = [];
  final List<String> retriedIds = [];

  _FakeActiveDownloads(this.initial);

  @override
  Map<String, ActiveDownload> build() => initial;

  @override
  Future<void> deleteDownload(String videoId) async {
    deletedIds.add(videoId);
  }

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
      fileSize: 1024 * 1024,
      downloadedAt: DateTime(2026, 11, 1),
    ),
  ];

  Future<ProviderContainer> pumpView(
    WidgetTester tester, {
    required bool isCompact,
    required Size size,
    bool initialGridView = true,
    Map<String, ActiveDownload> active = const {},
    _FakeActiveDownloads? activeNotifier,
    List extraOverrides = const [],
  }) async {
    SharedPreferences.setMockInitialValues({
      'isLibraryGridView': initialGridView,
    });
    final prefs = await SharedPreferences.getInstance();

    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          allDownloadsProvider.overrideWith(
            (ref) => Stream.value(sampleDownloads),
          ),
          activeDownloadsProvider.overrideWith(
            () => activeNotifier ?? _FakeActiveDownloads(active),
          ),
          isOfflineProvider.overrideWithValue(false),
          playVideoIdUseCaseProvider.overrideWithValue(
            _FakePlayVideoIdUseCase(),
          ),
          playerStateProvider.overrideWith(_RecordingPlayer.new),
          ...extraOverrides,
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: CompletedDownloadsView(isCompact: isCompact)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
  }

  testWidgets(
    'compact mobile shows category chips and grid cards with artist',
    (tester) async {
      await pumpView(tester, isCompact: true, size: const Size(400, 900));

      expect(find.widgetWithText(ChoiceChip, 'All'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Albums'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Playlists'), findsOneWidget);
      expect(find.text('Full Circle'), findsOneWidget);
      expect(find.text('Jamilah Barry'), findsOneWidget);
      expect(find.text('Late Night'), findsOneWidget);
      expect(find.textContaining('Folder Artist'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('split view shows category rail, search field, and grid toggle', (
    tester,
  ) async {
    await pumpView(tester, isCompact: false, size: const Size(1280, 900));

    expect(find.text('All'), findsOneWidget);
    expect(find.text('Albums'), findsOneWidget);
    expect(find.text('Playlists'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byIcon(LucideIcons.list), findsOneWidget);
    expect(find.text('Active Downloads'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'toggling grid to list switches to clean rows without extra play button',
    (tester) async {
      await pumpView(tester, isCompact: false, size: const Size(1280, 900));

      await tester.tap(find.byIcon(LucideIcons.list));
      await tester.pumpAndSettle();

      expect(find.byIcon(LucideIcons.layoutGrid), findsOneWidget);
      expect(find.byType(ListTile), findsNWidgets(2));
      expect(find.byIcon(LucideIcons.ellipsisVertical), findsNWidgets(2));
      expect(find.byIcon(LucideIcons.play), findsNothing);
    },
  );

  testWidgets('search query filters groups and clear filters restores them', (
    tester,
  ) async {
    await pumpView(tester, isCompact: true, size: const Size(400, 900));

    await tester.enterText(find.byType(TextField), 'does-not-exist');
    await tester.pumpAndSettle();

    expect(find.text('No results'), findsOneWidget);
    expect(find.text('Clear filters'), findsOneWidget);

    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();

    expect(find.text('Full Circle'), findsOneWidget);
    expect(find.text('Late Night'), findsOneWidget);
  });

  testWidgets('category chip filters down to matching groups', (tester) async {
    await pumpView(tester, isCompact: true, size: const Size(400, 900));

    await tester.tap(find.widgetWithText(ChoiceChip, 'Albums'));
    await tester.pumpAndSettle();

    expect(find.text('Full Circle'), findsOneWidget);
    expect(find.text('Late Night'), findsNothing);
  });

  testWidgets(
    'drilling into album shows Back, numbered tracks with overflow, and plays whole group from index 1',
    (tester) async {
      final container = await pumpView(
        tester,
        isCompact: false,
        size: const Size(1280, 900),
      );

      await tester.tap(find.text('Full Circle'));
      await tester.pumpAndSettle();

      expect(find.text('Back'), findsOneWidget);
      expect(find.textContaining('Jamilah Barry'), findsWidgets);
      expect(find.byIcon(LucideIcons.trash2), findsNothing);
      // 1 header overflow + 2 track overflows.
      expect(find.byIcon(LucideIcons.ellipsisVertical), findsNWidgets(3));

      await tester.tap(find.text('Outro', findRichText: true));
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
      expect(find.text('Late Night'), findsOneWidget);
    },
  );

  testWidgets(
    'detail overflow omits bar actions while list row overflow shows full menu',
    (tester) async {
      await pumpView(
        tester,
        isCompact: false,
        size: const Size(1280, 900),
        initialGridView: false,
      );

      // Open list row menu for Full Circle -> full menu.
      await tester.tap(find.byIcon(LucideIcons.ellipsisVertical).first);
      await tester.pumpAndSettle();

      expect(find.text('Play all'), findsOneWidget);
      expect(find.text('Shuffle play'), findsOneWidget);
      expect(find.text('Add to Queue'), findsOneWidget);
      expect(find.text('Go to Album'), findsOneWidget);
      expect(find.text('Delete collection'), findsOneWidget);

      Navigator.of(tester.element(find.text('Delete collection'))).pop();
      await tester.pumpAndSettle();

      // Drill into Full Circle and open detail header menu -> omits bar actions.
      await tester.tap(find.text('Full Circle'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(LucideIcons.ellipsisVertical).first);
      await tester.pumpAndSettle();

      expect(find.text('Shuffle play'), findsNothing);
      expect(find.text('Add to Queue'), findsNothing);
      expect(find.text('Go to Album'), findsOneWidget);
      expect(find.text('Delete collection'), findsOneWidget);
    },
  );

  testWidgets(
    'wide viewport shows Shuffle and Storage breakdown without idle Active Downloads or global Play all',
    (tester) async {
      await pumpView(tester, isCompact: false, size: const Size(1700, 900));

      expect(find.text('Shuffle'), findsOneWidget);
      expect(find.text('Storage'), findsOneWidget);
      expect(find.text('3.0 MB'), findsOneWidget);
      expect(find.text('Active Downloads'), findsNothing);
      expect(find.text('Play all'), findsNothing);
    },
  );

  testWidgets(
    'active downloads tab appears when items are active/failed and shows Retry failed',
    (tester) async {
      await pumpView(
        tester,
        isCompact: false,
        size: const Size(1280, 900),
        active: {
          'err1': const ActiveDownload(
            videoId: 'err1',
            title: 'Broken Track',
            artist: 'Artist',
            status: DownloadStatus.error,
            error: DownloadError.network,
            batchId: 'album:b',
            batchName: 'Broken Album',
            batchTotal: 1,
          ),
        },
      );

      expect(find.text('Active Downloads'), findsOneWidget);
      await tester.tap(find.text('Active Downloads'));
      await tester.pumpAndSettle();

      expect(find.text('Retry failed'), findsWidgets);
      expect(find.text('Broken Track'), findsOneWidget);
    },
  );

  testWidgets('portrait and landscape tablet render cleanly without overflow', (
    tester,
  ) async {
    await pumpView(tester, isCompact: false, size: const Size(700, 900));
    expect(tester.takeException(), isNull);
    expect(find.text('Full Circle'), findsOneWidget);

    await pumpView(tester, isCompact: false, size: const Size(1000, 800));
    expect(tester.takeException(), isNull);
    expect(find.text('Full Circle'), findsOneWidget);
  });

  testWidgets(
    'deleting collection from group menu does not use disposed WidgetRef',
    (tester) async {
      final fakeDownloads = _FakeActiveDownloads(const {});
      await pumpView(
        tester,
        isCompact: false,
        size: const Size(1280, 900),
        initialGridView: false,
        activeNotifier: fakeDownloads,
      );

      // Open album context menu and tap Delete collection.
      await tester.tap(find.byIcon(LucideIcons.ellipsisVertical).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete collection'));
      await tester.pumpAndSettle();

      // Confirm inside AlertDialog after menu sheet has popped.
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(fakeDownloads.deletedIds, unorderedEquals(['t1', 't2']));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ActiveDownloadsView disables Retry and Retry failed when offline',
    (tester) async {
      final fakeDownloads = _FakeActiveDownloads({
        'err1': const ActiveDownload(
          videoId: 'err1',
          title: 'Offline Failed Track',
          artist: 'Artist',
          status: DownloadStatus.error,
          error: DownloadError.network,
          batchId: 'album:off',
          batchName: 'Offline Album',
          batchTotal: 1,
        ),
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            isOfflineProvider.overrideWithValue(true),
            activeDownloadsProvider.overrideWith(() => fakeDownloads),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(
              body: ActiveDownloadsView(horizontalPadding: 16),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final retryButtons = tester.widgetList<TextButton>(
        find.widgetWithText(TextButton, 'Retry failed'),
      );
      expect(retryButtons, isNotEmpty);
      for (final btn in retryButtons) {
        expect(btn.onPressed, isNull);
      }

      final rowRetry = tester.widget<IconButton>(
        find.byKey(const ValueKey('retry')),
      );
      expect(rowRetry.onPressed, isNull);
      expect(fakeDownloads.retriedIds, isEmpty);
    },
  );
}

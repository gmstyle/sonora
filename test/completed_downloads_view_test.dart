import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonora/domain/models/library_models.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/presentation/features/downloads/widgets/completed_downloads_view.dart';
import 'package:sonora/presentation/providers/download_provider.dart';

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

  Future<void> pumpView(
    WidgetTester tester, {
    required bool isCompact,
    required Size size,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allDownloadsProvider.overrideWith(
            (ref) => Stream.value(sampleDownloads),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: isCompact
                ? const CustomScrollView(slivers: [CompletedDownloadsSliver()])
                : const CompletedDownloadsView(isCompact: false),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('compact view shows album artist and omits inferred artist', (
    tester,
  ) async {
    await pumpView(tester, isCompact: true, size: const Size(400, 900));

    expect(find.text('Full Circle'), findsOneWidget);
    expect(find.textContaining('Jamilah Barry'), findsOneWidget);
    expect(find.text('Late Night'), findsOneWidget);
    expect(find.textContaining('Folder Artist'), findsNothing);
  });

  testWidgets('split view shows album artist in master and detail header', (
    tester,
  ) async {
    await pumpView(tester, isCompact: false, size: const Size(1280, 900));

    expect(find.text('Full Circle'), findsNWidgets(2));
    // Master tile, detail header, and both track rows show Jamilah Barry.
    expect(find.textContaining('Jamilah Barry'), findsNWidgets(4));
    expect(find.text('Late Night'), findsOneWidget);
    expect(find.textContaining('Folder Artist'), findsNothing);
  });
}

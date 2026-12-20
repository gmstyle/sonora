import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/presentation/features/album/album_screen.dart';
import 'package:sonora/presentation/features/album/providers/album_provider.dart';
import 'package:sonora/presentation/providers/android_tv_provider.dart';

void main() {
  testWidgets('failed album keeps a back affordance and localized error', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isAndroidTvProvider.overrideWithValue(false),
          albumProvider.overrideWith(
            (ref, albumId) async => throw Exception('album unavailable'),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('it'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          const AlbumScreen(albumId: 'MPREb_missing'),
                    ),
                  ),
                  child: const Text('open album'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open album'));
    await tester.pumpAndSettle();

    expect(find.text("Impossibile caricare l'album"), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text('open album'), findsOneWidget);
  });
}

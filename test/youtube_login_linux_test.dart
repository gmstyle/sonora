import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/presentation/features/settings/youtube_login_linux.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    // No WebKitGTK in tests: every plugin call resolves to null, so create
    // fails like a machine without the runtime.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('desktop_webview_window'),
          (call) async => null,
        );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('desktop_webview_window'),
          null,
        );
  });

  testWidgets('falls back to the QR link when WebKit cannot start', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: YoutubeLoginLinuxDialog()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Couldn’t finish the Google sign-in. Try again, or link this device '
        'from your phone.',
      ),
      findsOneWidget,
    );
    expect(find.text('Link with my phone'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

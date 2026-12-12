import 'dart:async';
import 'dart:io';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:desktop_webview_window/desktop_webview_window.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonora/data/services/youtube_login_rules.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/presentation/features/settings/youtube_login_linux.dart';
import 'package:sonora/presentation/providers/android_tv_provider.dart';
import 'package:sonora/presentation/providers/connectivity_provider.dart';
import 'package:sonora/presentation/providers/youtube_account_provider.dart';
import 'package:sonora/presentation/shared/widgets/youtube_account_button.dart';

class _FakeYoutubeAccount extends YoutubeAccountNotifier {
  Map<String, String>? appliedCookies;

  @override
  YoutubeAccountState build() => const YoutubeAccountState(signedIn: false);

  @override
  Future<void> applyCookieMap(
    Map<String, String> cookies, {
    AccountInfo? account,
  }) async {
    appliedCookies = Map<String, String>.from(cookies);
    state = YoutubeAccountState(
      signedIn: true,
      sessionGeneration: state.sessionGeneration + 1,
    );
  }
}

class _FakeWebview implements Webview {
  _FakeWebview({this.failOnLaunch = false});

  final bool failOnLaunch;
  final _closeCompleter = Completer<void>();
  final _navigation = ValueNotifier(const WebviewNavigationState());
  final _loadErrors = StreamController<WebviewLoadError>.broadcast();

  final launchedUrls = <String>[];
  String? currentHref;
  List<WebviewCookie> cookies = const [];
  int closeCalls = 0;

  void simulateUserClose() {
    if (!_closeCompleter.isCompleted) {
      _closeCompleter.complete();
    }
  }

  @override
  int get id => 1;

  @override
  Future<void> get onClose => _closeCompleter.future;

  @override
  ValueListenable<WebviewNavigationState> get navigationState => _navigation;

  @override
  Stream<WebviewLoadError> get onLoadError => _loadErrors.stream;

  @override
  int get nativeWindowHandle => 0;

  @override
  Future<void> addScriptToExecuteOnDocumentCreated(String javaScript) async {}

  @override
  Future<void> launch(
    String url, {
    bool triggerOnUrlRequestEvent = true,
  }) async {
    launchedUrls.add(url);
    if (failOnLaunch) {
      throw StateError('launch failed');
    }
    currentHref = url;
    _navigation.value = WebviewNavigationState(url: url);
  }

  @override
  Future<Object?> evaluateJavaScript(String javaScript) async => currentHref;

  @override
  Future<List<WebviewCookie>> getAllCookies() async => cookies;

  @override
  Future<void> close() async {
    closeCalls++;
    if (!_closeCompleter.isCompleted) {
      _closeCompleter.complete();
    }
  }

  @override
  void addJavaScriptHandler(String name, JavaScriptMessageHandler handler) {}

  @override
  void addJavaScriptMessageHandler(
    String name,
    JavaScriptMessageListener handler,
  ) {}

  @override
  void removeJavaScriptHandler(String name) {}

  @override
  Future<void> postMessage(
    String name,
    Object? data, {
    String? targetOrigin,
  }) async {}

  @override
  void setPromptHandler(PromptHandler? handler) {}

  @override
  Future<void> setBrightness(Brightness? brightness) async {}

  @override
  Future<void> setApplicationNameForUserAgent(String applicationName) async {}

  @override
  Future<void> back() async {}

  @override
  Future<void> forward() async {}

  @override
  Future<void> reload() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> openDevToolsWindow() async {}

  @override
  Future<void> setOnUrlRequestCallback(OnUrlRequestCallback? callback) async {}
}

WebviewCookie _cookie(
  String name,
  String value, {
  String domain = '.youtube.com',
}) {
  return WebviewCookie(
    name: name,
    value: value,
    domain: domain,
    path: '/',
    expires: null,
    secure: true,
    httpOnly: true,
    sessionOnly: false,
  );
}

void main() {
  Future<Future<Object?>> openDialog(
    WidgetTester tester, {
    required Widget dialog,
    _FakeYoutubeAccount? account,
  }) async {
    late Future<Object?> dialogResult;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          if (account != null)
            youtubeAccountProvider.overrideWith(() => account),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              return Scaffold(
                body: TextButton(
                  onPressed: () {
                    dialogResult = showDialog<Object?>(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) => dialog,
                    );
                  },
                  child: const Text('Open'),
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pump();
    await tester.pump();
    return dialogResult;
  }

  testWidgets('failed state offers QR fallback, Retry, and explicit Close', (
    tester,
  ) async {
    var clearCalls = 0;
    final resultFuture = await openDialog(
      tester,
      dialog: YoutubeLoginLinuxDialog(
        createWebview: (_) async => throw StateError('WebKitGTK missing'),
        clearWebSession: () async => clearCalls++,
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

    // Explicit close button lets the user dismiss without being trapped.
    await tester.tap(find.byIcon(LucideIcons.x));
    await tester.pumpAndSettle();

    expect(find.byType(YoutubeLoginLinuxDialog), findsNothing);
    expect(await resultFuture, isNotNull);
    // Once before create, once on failure cleanup (not duplicated by dispose).
    expect(clearCalls, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'launch failure shows failed state instead of cancelling on close',
    (tester) async {
      final fakeWebview = _FakeWebview(failOnLaunch: true);
      await openDialog(
        tester,
        dialog: YoutubeLoginLinuxDialog(
          createWebview: (_) async => fakeWebview,
          clearWebSession: () async {},
        ),
      );
      await tester.pumpAndSettle();

      expect(fakeWebview.closeCalls, 1);
      expect(find.byType(YoutubeLoginLinuxDialog), findsOneWidget);
      expect(find.text('Link with my phone'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('redirects from www.youtube.com to Music, settles, and signs in', (
    tester,
  ) async {
    final fakeWebview = _FakeWebview();
    final account = _FakeYoutubeAccount();
    var now = DateTime(2026, 12, 5, 10, 0, 0);
    var clearCalls = 0;

    final resultFuture = await openDialog(
      tester,
      account: account,
      dialog: YoutubeLoginLinuxDialog(
        createWebview: (_) async => fakeWebview,
        clearWebSession: () async => clearCalls++,
        pollInterval: const Duration(milliseconds: 50),
        now: () => now,
      ),
    );

    expect(fakeWebview.launchedUrls, [kYoutubeLoginUrl]);

    // Auth completes on www.youtube.com: Linux dialog should redirect to Music.
    fakeWebview.currentHref = 'https://www.youtube.com/';
    fakeWebview.cookies = [
      _cookie('SAPISID', 'sapi'),
      _cookie('LOGIN_INFO', 'info'),
    ];
    await tester.pump(const Duration(milliseconds: 60));

    expect(fakeWebview.launchedUrls, [kYoutubeLoginUrl, kYoutubeMusicHomeUrl]);
    expect(account.appliedCookies, isNull);

    // First poll on music.youtube.com starts the 2s settle timer.
    await tester.pump(const Duration(milliseconds: 60));
    expect(account.appliedCookies, isNull);

    // Advance clock past settle duration and poll again.
    now = now.add(kYoutubeMusicSettle);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pumpAndSettle();

    expect(account.appliedCookies, {'SAPISID': 'sapi', 'LOGIN_INFO': 'info'});
    expect(fakeWebview.closeCalls, 1);
    expect(find.byType(YoutubeLoginLinuxDialog), findsNothing);
    expect(await resultFuture, isNotNull);
    // 1 clear on start + 1 idempotent cleanup on finish (not repeated on dispose).
    expect(clearCalls, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('waiting state exposes QR fallback and Cancel cleans up once', (
    tester,
  ) async {
    final fakeWebview = _FakeWebview();
    var clearCalls = 0;

    await openDialog(
      tester,
      dialog: YoutubeLoginLinuxDialog(
        createWebview: (_) async => fakeWebview,
        clearWebSession: () async => clearCalls++,
        pollInterval: const Duration(seconds: 10),
      ),
    );

    expect(find.text('Link with my phone'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.byType(YoutubeLoginLinuxDialog), findsNothing);
    expect(fakeWebview.closeCalls, 1);
    // 1 clear on start + 1 idempotent cleanup across Cancel & dispose.
    expect(clearCalls, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('closing native WebKit window cancels and clears session once', (
    tester,
  ) async {
    final fakeWebview = _FakeWebview();
    var clearCalls = 0;

    await openDialog(
      tester,
      dialog: YoutubeLoginLinuxDialog(
        createWebview: (_) async => fakeWebview,
        clearWebSession: () async => clearCalls++,
        pollInterval: const Duration(seconds: 10),
      ),
    );

    fakeWebview.simulateUserClose();
    await tester.pumpAndSettle();

    expect(find.byType(YoutubeLoginLinuxDialog), findsNothing);
    expect(clearCalls, 2);
    expect(tester.takeException(), isNull);
  });

  group('YoutubeSignInMethodSheet', () {
    Future<Future<LinuxSignInMethod?>> openMethodSheet(
      WidgetTester tester, {
      required Size viewSize,
    }) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = viewSize;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      late Future<LinuxSignInMethod?> result;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () {
                  result = YoutubeSignInMethodSheet.show(context);
                },
                child: const Text('Choose'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Choose'));
      await tester.pumpAndSettle();
      return result;
    }

    testWidgets('shows centered dialog on wide screens and returns choice', (
      tester,
    ) async {
      var result = await openMethodSheet(
        tester,
        viewSize: const Size(1280, 800),
      );

      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('Sign in with Google'), findsOneWidget);
      expect(find.text('Link with my phone'), findsOneWidget);

      await tester.tap(find.text('Sign in with Google'));
      await tester.pumpAndSettle();
      expect(await result, LinuxSignInMethod.webview);

      result = await openMethodSheet(tester, viewSize: const Size(1280, 800));
      await tester.tap(find.text('Link with my phone'));
      await tester.pumpAndSettle();
      expect(await result, LinuxSignInMethod.deviceLink);

      result = await openMethodSheet(tester, viewSize: const Size(1280, 800));
      await tester.tap(find.byIcon(LucideIcons.x));
      await tester.pumpAndSettle();
      expect(await result, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows bottom sheet below 1200dp and returns choice', (
      tester,
    ) async {
      final result = await openMethodSheet(
        tester,
        viewSize: const Size(900, 700),
      );

      expect(find.byType(Dialog), findsNothing);
      expect(find.byType(YoutubeSignInMethodSheet), findsOneWidget);
      await tester.tap(find.text('Link with my phone'));
      await tester.pumpAndSettle();

      expect(await result, LinuxSignInMethod.deviceLink);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'tapping guest Account on Linux opens method chooser before WebView',
      skip: !Platform.isLinux,
      (tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(1280, 800);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              isAndroidTvProvider.overrideWithValue(false),
              isOfflineProvider.overrideWithValue(false),
              youtubeAccountProvider.overrideWith(_FakeYoutubeAccount.new),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(
                body: SizedBox(
                  width: 72,
                  child: YoutubeAccountRailButton(
                    buttonKey: Key('guest-account-btn'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('guest-account-btn')));
        await tester.pumpAndSettle();

        expect(find.byType(YoutubeAccountSheet), findsOneWidget);
        await tester.tap(find.byKey(const Key('profile-hub-signin-button')));
        await tester.pumpAndSettle();

        expect(find.byType(YoutubeSignInMethodSheet), findsOneWidget);
        expect(find.byType(YoutubeLoginLinuxDialog), findsNothing);
        expect(find.text('Sign in with Google'), findsOneWidget);
        expect(find.text('Link with my phone'), findsOneWidget);

        await tester.tap(find.byIcon(LucideIcons.x));
        await tester.pumpAndSettle();
        expect(find.byType(YoutubeSignInMethodSheet), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}

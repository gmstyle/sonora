import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/presentation/features/ask/providers/ask_chat_provider.dart';
import 'package:sonora/presentation/features/tv/layouts/tv_shell.dart';
import 'package:sonora/presentation/features/tv/tv_metrics.dart';
import 'package:sonora/presentation/features/tv/widgets/tv_focusable.dart';
import 'package:sonora/presentation/features/ytm_library/ytm_library_screen.dart';
import 'package:sonora/presentation/providers/android_tv_provider.dart';
import 'package:sonora/presentation/providers/ask_llm_provider.dart';
import 'package:sonora/presentation/providers/connectivity_provider.dart';
import 'package:sonora/presentation/providers/player_provider.dart';
import 'package:sonora/presentation/providers/settings_provider.dart';
import 'package:sonora/presentation/providers/youtube_account_provider.dart';
import 'package:sonora/presentation/shared/layouts/mobile_shell.dart';
import 'package:sonora/presentation/shared/layouts/shell_destinations.dart';
import 'package:sonora/presentation/shared/layouts/tablet_shell.dart';
import 'package:sonora/presentation/shared/layouts/wide_shell.dart';
import 'package:sonora/presentation/shared/widgets/ytm_logo_icon.dart';

class _FakeYoutubeAccount extends YoutubeAccountNotifier {
  _FakeYoutubeAccount(this.initialSignedIn);

  final bool initialSignedIn;

  @override
  YoutubeAccountState build() => YoutubeAccountState(signedIn: initialSignedIn);
}

class _FakePlayer extends PlayerNotifier {
  @override
  PlayerState build() => const PlayerState();
}

class _ExpandedSidebarNotifier extends SidebarCollapsedNotifier {
  @override
  bool build() => false;
}

GoRouter _sixBranchRouter(
  Widget Function(BuildContext, GoRouterState, StatefulNavigationShell)
  builder, {
  Widget Function(BuildContext, GoRouterState)? ytMusicBuilder,
}) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: builder,
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => Scaffold(
                  body: Center(
                    child: TvFocusable(
                      autofocus: true,
                      onSelect: () {},
                      child: const Text('HomePage'),
                    ),
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/search',
                builder: (_, _) => const Scaffold(body: Text('SearchPage')),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/library',
                builder: (_, _) => const Scaffold(body: Text('LibraryPage')),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/downloads',
                builder: (_, _) => const Scaffold(body: Text('DownloadsPage')),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/ask',
                builder: (context, _) => Scaffold(
                  appBar: AppBar(
                    leading: Consumer(
                      builder: (ctx, ref, _) => IconButton(
                        key: const Key('ask-back-test-btn'),
                        icon: const Icon(LucideIcons.arrowLeft),
                        onPressed: () {
                          final target = ref.read(
                            mobileLastNonAskBranchProvider,
                          );
                          StatefulNavigationShell.of(context).goBranch(target);
                        },
                      ),
                    ),
                    title: const Text('AskPage'),
                  ),
                  body: const Text('AskBody'),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/ytmusic',
                builder: ytMusicBuilder ?? (_, _) => const YtmLibraryScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/settings',
        builder: (_, _) => const Scaffold(body: Text('SettingsPage')),
      ),
    ],
  );
}

Future<void> _pumpShell(
  WidgetTester tester, {
  required Size size,
  required bool isTv,
  required bool signedIn,
  bool isOffline = false,
  required GoRouter router,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        isAndroidTvProvider.overrideWithValue(isTv),
        isOfflineProvider.overrideWithValue(isOffline),
        youtubeAccountProvider.overrideWith(
          () => _FakeYoutubeAccount(signedIn),
        ),
        youtubeAccountInfoProvider.overrideWith((_) async => null),
        playerStateProvider.overrideWith(_FakePlayer.new),
        sidebarCollapsedProvider.overrideWith(_ExpandedSidebarNotifier.new),
        askUnreadDropsCountProvider.overrideWithValue(0),
        askLlmReadyProvider.overrideWith((_) async => false),
      ],
      child: MaterialApp.router(
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'MobileShell keeps YT Music visible when guest, moves Ask to FAB, and navigates back cleanly',
    (tester) async {
      final router = _sixBranchRouter(
        (_, _, shell) => MobileShell(navigationShell: shell),
      );

      await _pumpShell(
        tester,
        size: const Size(390, 844),
        isTv: false,
        signedIn: false,
        router: router,
      );

      // Capped at 5 bottom destinations: Home, Search, Library, YT Music, Downloads.
      expect(find.byType(NavigationDestination), findsNWidgets(5));
      expect(find.text('YT Music'), findsOneWidget);
      expect(find.byType(YtmLogoIcon), findsWidgets);
      expect(find.byKey(const Key('mobile-ask-fab')), findsOneWidget);

      // Tap YT Music while signed out -> opens guest sign-in prompt directly.
      await tester.tap(find.byType(YtmLogoIcon).first);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('ytm-signin-button')), findsOneWidget);

      // Tap Ask mini-FAB -> opens Ask, hides bottom bar and FAB.
      await tester.tap(find.byKey(const Key('mobile-ask-fab')));
      await tester.pumpAndSettle();
      expect(find.text('AskPage'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byKey(const Key('mobile-ask-fab')), findsNothing);

      // Back returns to YT Music (last non-Ask branch).
      await tester.tap(find.byKey(const Key('ask-back-test-btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('ytm-signin-button')), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
    },
  );

  testWidgets('TabletShell shows YT Music and Ask even when signed out', (
    tester,
  ) async {
    final router = _sixBranchRouter(
      (_, _, shell) => TabletShell(navigationShell: shell),
      ytMusicBuilder: (_, _) => const Scaffold(body: Text('YtmPlaceholder')),
    );

    await _pumpShell(
      tester,
      size: const Size(900, 700),
      isTv: false,
      signedIn: false,
      router: router,
    );

    final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(rail.destinations, hasLength(6));
    expect(find.text('YT Music'), findsOneWidget);
    expect(find.text('Ask'), findsOneWidget);

    await tester.tap(find.byType(YtmLogoIcon).first);
    await tester.pumpAndSettle();
    expect(find.text('YtmPlaceholder'), findsOneWidget);
  });

  testWidgets('WideShell shows YT Music right after Library when signed out', (
    tester,
  ) async {
    final router = _sixBranchRouter(
      (_, _, shell) => WideShell(navigationShell: shell),
      ytMusicBuilder: (_, _) => const Scaffold(body: Text('YtmPlaceholder')),
    );

    await _pumpShell(
      tester,
      size: const Size(1400, 900),
      isTv: false,
      signedIn: false,
      router: router,
    );

    expect(find.text('Library'), findsOneWidget);
    expect(find.text('YT Music'), findsOneWidget);
    expect(find.text('Ask'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('YT Music')).dy,
      greaterThan(tester.getTopLeft(find.text('Library')).dy),
    );
    expect(
      tester.getTopLeft(find.text('Downloads')).dy,
      greaterThan(tester.getTopLeft(find.text('YT Music')).dy),
    );
  });

  testWidgets(
    'TvShell shows YT Music in sidebar when guest and opens TV sign-in card',
    (tester) async {
      final router = _sixBranchRouter(
        (_, _, shell) => TvShell(navigationShell: shell),
      );

      await _pumpShell(
        tester,
        size: const Size(TvMetrics.designWidth, TvMetrics.designHeight),
        isTv: true,
        signedIn: false,
        router: router,
      );

      expect(find.byType(YtmLogoIcon), findsOneWidget);

      // Expand sidebar via D-pad Left, verify YT Music label and select it.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(find.text('YT Music'), findsOneWidget);

      await tester.tap(find.text('YT Music'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tv-ytm-signin-button')), findsOneWidget);
    },
  );
}

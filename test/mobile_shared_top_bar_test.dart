import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/presentation/features/ask/providers/ask_chat_provider.dart';
import 'package:sonora/presentation/providers/android_tv_provider.dart';
import 'package:sonora/presentation/providers/connectivity_provider.dart';
import 'package:sonora/presentation/providers/player_provider.dart';
import 'package:sonora/presentation/providers/settings_provider.dart';
import 'package:sonora/presentation/providers/stats_provider.dart';
import 'package:sonora/presentation/providers/youtube_account_provider.dart';
import 'package:sonora/presentation/shared/layouts/mobile_shell.dart';
import 'package:sonora/presentation/shared/widgets/mobile_shared_top_bar.dart';

class _FakeYoutubeAccount extends YoutubeAccountNotifier {
  @override
  YoutubeAccountState build() => const YoutubeAccountState(signedIn: false);
}

class _FakePlayer extends PlayerNotifier {
  @override
  PlayerState build() => const PlayerState();
}

void main() {
  testWidgets(
    'MobileShell keeps 1-action shared top bar, collapses on scroll, navigates to Settings via Profile Hub, and hides on sub-routes',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      late ProviderContainer container;
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (_, _, shell) => MobileShell(navigationShell: shell),
            branches: [
              StatefulShellBranch(
                observers: [
                  BranchRouteObserver(
                    (canPop) => container
                        .read(branchCanPopProvider.notifier)
                        .setCanPop(0, canPop),
                  ),
                ],
                routes: [
                  GoRoute(
                    path: '/',
                    builder: (context, _) => Scaffold(
                      body: ListView.builder(
                        itemCount: 40,
                        itemBuilder: (_, i) => ListTile(
                          title: Text('HomeItem $i'),
                          onTap: () => context.go('/detail/1'),
                        ),
                      ),
                    ),
                    routes: [
                      GoRoute(
                        path: 'detail/:id',
                        builder: (_, _) => const Scaffold(
                          body: Center(child: Text('DetailScreen')),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/search',
                    builder: (_, _) => const SizedBox(child: Text('SearchTab')),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/library',
                    builder: (_, _) =>
                        const SizedBox(child: Text('LibraryTab')),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/downloads',
                    builder: (_, _) =>
                        const SizedBox(child: Text('DownloadsTab')),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/ask',
                    builder: (_, _) => const Scaffold(body: Text('AskTab')),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/ytmusic',
                    builder: (_, _) => const SizedBox(child: Text('YtmTab')),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/settings',
                    builder: (_, _) =>
                        const Scaffold(body: Text('SettingsRoot')),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/stats',
                    builder: (_, _) => const Scaffold(body: Text('StatsTab')),
                  ),
                ],
              ),
            ],
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            isAndroidTvProvider.overrideWithValue(false),
            isOfflineProvider.overrideWithValue(false),
            youtubeAccountProvider.overrideWith(_FakeYoutubeAccount.new),
            youtubeAccountInfoProvider.overrideWith((_) async => null),
            playerStateProvider.overrideWith(_FakePlayer.new),
            askUnreadDropsCountProvider.overrideWithValue(0),
            statsWrappedBadgeProvider.overrideWithValue(false),
          ],
          child: Builder(
            builder: (context) {
              container = ProviderScope.containerOf(context);
              return MaterialApp.router(
                locale: const Locale('en'),
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  ...GlobalMaterialLocalizations.delegates,
                ],
                supportedLocales: AppLocalizations.supportedLocales,
                routerConfig: router,
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Shared top bar is visible on Home with strictly 1 action icon (Avatar).
      expect(find.byType(MobileSharedTopBar), findsOneWidget);
      expect(
        find.byKey(const Key('youtube-account-appbar-button')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(MobileSharedTopBar),
          matching: find.byIcon(LucideIcons.settings),
        ),
        findsNothing,
      );
      // 5 unified bottom destinations (Home, Search, Library, Stats, Ask) & no FAB.
      expect(find.byType(NavigationDestination), findsNWidgets(5));
      expect(find.byKey(const Key('mobile-ask-fab')), findsNothing);

      // Scrolling down collapses the shared top bar.
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      final collapsedBox = tester.getSize(find.byType(MobileSharedTopBar));
      expect(collapsedBox.height, lessThan(kToolbarHeight));

      // Calling MobileTopBarScope.expand restores a collapsed top bar.
      final homeListContext = tester.element(find.byType(ListView));
      MobileTopBarScope.expand(homeListContext);
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byType(MobileSharedTopBar)).height,
        greaterThanOrEqualTo(kToolbarHeight),
      );

      // Tapping Avatar (even as guest) opens Profile & Settings Hub.
      await tester.tap(find.byKey(const Key('youtube-account-appbar-button')));
      await tester.pumpAndSettle();
      expect(find.text('Profile & Settings'), findsOneWidget);
      expect(
        find.byKey(const Key('profile-hub-settings-tile')),
        findsOneWidget,
      );

      // Navigating to Settings keeps the top bar and clears bottom bar highlight.
      await tester.tap(find.byKey(const Key('profile-hub-settings-tile')));
      await tester.pumpAndSettle();
      expect(find.text('SettingsRoot'), findsOneWidget);
      expect(find.byType(MobileSharedTopBar), findsOneWidget);
      final expandedBox = tester.getSize(find.byType(MobileSharedTopBar));
      expect(expandedBox.height, greaterThanOrEqualTo(kToolbarHeight));
      final navBar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(
        navBar.labelBehavior,
        NavigationDestinationLabelBehavior.alwaysHide,
      );
      final navBarContext = tester.element(find.byType(NavigationBar));
      final navBarTheme = NavigationBarTheme.of(navBarContext);
      expect(navBarTheme.indicatorColor, Colors.transparent);
      final resolvedSelectedIconTheme = navBarTheme.iconTheme?.resolve({
        WidgetState.selected,
      });
      final resolvedUnselectedIconTheme = navBarTheme.iconTheme?.resolve(
        <WidgetState>{},
      );
      expect(
        resolvedSelectedIconTheme?.color,
        resolvedUnselectedIconTheme?.color,
      );

      // Returning to Home and pushing a sub-route hides the shared top bar.
      await tester.tap(find.byIcon(LucideIcons.home));
      await tester.pumpAndSettle();
      expect(find.byType(MobileSharedTopBar), findsOneWidget);

      router.go('/detail/1');
      await tester.pumpAndSettle();
      expect(find.text('DetailScreen'), findsOneWidget);
      expect(find.byType(MobileSharedTopBar), findsNothing);
    },
  );
}

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/presentation/features/ask/providers/ask_chat_provider.dart';
import 'package:sonora/presentation/features/library/library_screen.dart';
import 'package:sonora/presentation/features/library/providers/library_provider.dart';
import 'package:sonora/presentation/features/tv/layouts/tv_shell.dart';
import 'package:sonora/presentation/features/tv/tv_metrics.dart';
import 'package:sonora/presentation/features/tv/widgets/tv_focusable.dart';
import 'package:sonora/presentation/features/ytm_library/ytm_library_screen.dart';
import 'package:sonora/presentation/providers/android_tv_provider.dart';
import 'package:sonora/presentation/providers/ask_llm_provider.dart';
import 'package:sonora/presentation/providers/connectivity_provider.dart';
import 'package:sonora/presentation/providers/download_provider.dart';
import 'package:sonora/presentation/providers/player_provider.dart';
import 'package:sonora/presentation/providers/settings_provider.dart';
import 'package:sonora/presentation/providers/stats_provider.dart';
import 'package:sonora/presentation/providers/youtube_account_provider.dart';
import 'package:sonora/presentation/shared/layouts/mobile_shell.dart';
import 'package:sonora/presentation/shared/layouts/tablet_shell.dart';
import 'package:sonora/presentation/shared/layouts/wide_shell.dart';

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

GoRouter _eightBranchRouter(
  Widget Function(BuildContext, GoRouterState, StatefulNavigationShell)
  builder, {
  Widget Function(BuildContext, GoRouterState)? libraryBuilder,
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
                builder:
                    libraryBuilder ??
                    (_, _) => const Scaffold(body: Text('LibraryPage')),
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
                builder: (_, _) => const Scaffold(body: Text('AskPage')),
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
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (_, _) => const Scaffold(body: Text('SettingsPage')),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/stats',
                builder: (_, _) => const Scaffold(body: Text('StatsPage')),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

Future<ProviderContainer> _pumpShell(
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

  late ProviderContainer container;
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
        statsWrappedBadgeProvider.overrideWithValue(false),
        askLlmReadyProvider.overrideWith((_) async => false),
        likedSongsProvider.overrideWith((_) => Stream.value(const [])),
        followedArtistsProvider.overrideWith((_) => Stream.value(const [])),
        playlistsProvider.overrideWith((_) => Stream.value(const [])),
        likedAlbumsProvider.overrideWith((_) => Stream.value(const [])),
        likedPlaylistsProvider.overrideWith((_) => Stream.value(const [])),
        likedPodcastsProvider.overrideWith((_) => Stream.value(const [])),
        libraryHistoryProvider.overrideWith((_) => Stream.value(const [])),
        historyTotalCountProvider.overrideWith((_) => Stream.value(0)),
        allDownloadsProvider.overrideWith((_) => Stream.value(const [])),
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
  return container;
}

void main() {
  testWidgets(
    'MobileShell shows 5 unified tabs (Home, Search, Library, Stats, Ask), removes Ask FAB, and switches Library sources',
    (tester) async {
      final router = _eightBranchRouter(
        (_, _, shell) => MobileShell(navigationShell: shell),
        libraryBuilder: (_, _) => const LibraryScreen(),
      );

      final container = await _pumpShell(
        tester,
        size: const Size(390, 844),
        isTv: false,
        signedIn: false,
        router: router,
      );

      // 5 unified bottom destinations & no floating Ask FAB.
      expect(find.byType(NavigationDestination), findsNWidgets(5));
      expect(find.byKey(const Key('mobile-ask-fab')), findsNothing);

      // Tap Library -> segmented source bar shows Local, YT Music, Downloads,
      // and Local Library shows all tabs directly without a "More" overflow menu.
      await tester.tap(find.byIcon(LucideIcons.library));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byKey(const Key('library-source-local')), findsOneWidget);
      expect(find.byKey(const Key('library-source-ytmusic')), findsOneWidget);
      expect(find.byKey(const Key('library-source-downloads')), findsOneWidget);
      expect(find.byType(PopupMenuButton<LibraryTab>), findsNothing);
      expect(find.byType(ChoiceChip), findsWidgets);

      // Tap YT Music source while guest -> shows sign-in prompt directly.
      await tester.tap(find.byKey(const Key('library-source-ytmusic')));
      await tester.pumpAndSettle();
      expect(container.read(librarySourceProvider), LibrarySource.ytMusic);
      expect(find.byKey(const Key('ytm-signin-button')), findsOneWidget);

      // Tap Stats tab -> opens top-level Stats page.
      await tester.tap(find.byIcon(LucideIcons.barChart2));
      await tester.pumpAndSettle();
      expect(find.text('StatsPage'), findsOneWidget);

      // Tap Ask tab -> opens Ask while keeping NavigationBar visible.
      await tester.tap(find.text('Ask').last);
      await tester.pumpAndSettle();
      expect(find.text('AskPage'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
    },
  );

  testWidgets('TabletShell shows 5 unified destinations in NavigationRail', (
    tester,
  ) async {
    final router = _eightBranchRouter(
      (_, _, shell) => TabletShell(navigationShell: shell),
    );

    await _pumpShell(
      tester,
      size: const Size(900, 700),
      isTv: false,
      signedIn: false,
      router: router,
    );

    final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(rail.destinations, hasLength(5));
    expect(find.byIcon(LucideIcons.barChart2), findsOneWidget);
    expect(find.byKey(const Key('tablet-account-button')), findsOneWidget);

    await tester.tap(find.byIcon(LucideIcons.barChart2));
    await tester.pumpAndSettle();
    expect(find.text('StatsPage'), findsOneWidget);
  });

  testWidgets(
    'WideShell shows 5 unified items plus indented Library quick-source sub-items',
    (tester) async {
      final router = _eightBranchRouter(
        (_, _, shell) => WideShell(navigationShell: shell),
      );

      final container = await _pumpShell(
        tester,
        size: const Size(1400, 900),
        isTv: false,
        signedIn: false,
        router: router,
      );

      expect(find.text('Library'), findsOneWidget);
      expect(find.text('Stats'), findsOneWidget);
      expect(find.text('Ask'), findsOneWidget);
      expect(
        find.byKey(const Key('wide-library-source-local')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('wide-library-source-ytmusic')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('wide-library-source-downloads')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('wide-library-source-ytmusic')));
      await tester.pumpAndSettle();
      expect(container.read(librarySourceProvider), LibrarySource.ytMusic);
      expect(find.text('LibraryPage'), findsOneWidget);
    },
  );

  testWidgets(
    'TvShell shows 3 unified destinations (Home, Search, Library) and switches Library sources',
    (tester) async {
      final router = _eightBranchRouter(
        (_, _, shell) => TvShell(navigationShell: shell),
        libraryBuilder: (_, _) => const LibraryScreen(),
      );

      final container = await _pumpShell(
        tester,
        size: const Size(TvMetrics.designWidth, TvMetrics.designHeight),
        isTv: true,
        signedIn: false,
        router: router,
      );

      // Expand sidebar via D-pad Left: only Home, Search, Library (no standalone
      // YT Music or Downloads entries).
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Search'), findsOneWidget);
      expect(find.text('Library'), findsOneWidget);
      expect(find.text('YT Music'), findsNothing);
      expect(find.text('Downloads'), findsNothing);

      // Open Library -> shows unified TV source bar (Local | YT Music | Downloads).
      await tester.tap(find.text('Library'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tv-library-source-local')), findsOneWidget);
      expect(
        find.byKey(const Key('tv-library-source-ytmusic')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('tv-library-source-downloads')),
        findsOneWidget,
      );

      // Switch to YT Music while guest -> shows embedded TV sign-in card.
      await tester.tap(find.byKey(const Key('tv-library-source-ytmusic')));
      await tester.pumpAndSettle();
      expect(container.read(librarySourceProvider), LibrarySource.ytMusic);
      expect(find.byKey(const Key('tv-ytm-signin-button')), findsOneWidget);

      // Switch to Downloads -> updates librarySourceProvider to downloads.
      await tester.tap(find.byKey(const Key('tv-library-source-downloads')));
      await tester.pumpAndSettle();
      expect(container.read(librarySourceProvider), LibrarySource.downloads);
    },
  );

  testWidgets('Android TV /downloads and /ytmusic redirect into Library hub', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => TvShell(navigationShell: shell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/',
                  builder: (_, _) => const Scaffold(body: Text('HomePage')),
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
                  builder: (_, state) => LibraryScreen(
                    initialSource: librarySourceFromQuery(
                      state.uri.queryParameters['source'],
                    ),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/downloads',
                  redirect: (_, _) => '/library?source=downloads',
                  builder: (_, _) => const SizedBox.shrink(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/ask',
                  builder: (_, _) => const Scaffold(body: Text('AskPage')),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/ytmusic',
                  redirect: (_, _) => '/library?source=ytmusic',
                  builder: (_, _) => const SizedBox.shrink(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/settings',
                  builder: (_, _) => const Scaffold(body: Text('SettingsPage')),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/stats',
                  builder: (_, _) => const Scaffold(body: Text('StatsPage')),
                ),
              ],
            ),
          ],
        ),
      ],
    );

    final container = await _pumpShell(
      tester,
      size: const Size(TvMetrics.designWidth, TvMetrics.designHeight),
      isTv: true,
      signedIn: false,
      router: router,
    );

    router.go('/downloads');
    await tester.pumpAndSettle();
    expect(container.read(librarySourceProvider), LibrarySource.downloads);

    router.go('/ytmusic');
    await tester.pumpAndSettle();
    expect(container.read(librarySourceProvider), LibrarySource.ytMusic);
    expect(find.byKey(const Key('tv-ytm-signin-button')), findsOneWidget);
  });

  testWidgets(
    'Repeated /downloads redirect re-selects Downloads after switching back to Local',
    (tester) async {
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (_, _, shell) => MobileShell(navigationShell: shell),
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/',
                    builder: (_, _) => const Scaffold(body: Text('HomePage')),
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
                    builder: (_, state) => LibraryScreen(
                      initialSource: librarySourceFromQuery(
                        state.uri.queryParameters['source'],
                      ),
                    ),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/downloads',
                    redirect: (_, _) => '/library?source=downloads',
                    builder: (_, _) => const SizedBox.shrink(),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/ask',
                    builder: (_, _) => const Scaffold(body: Text('AskPage')),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/ytmusic',
                    redirect: (_, _) => '/library?source=ytmusic',
                    builder: (_, _) => const SizedBox.shrink(),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/settings',
                    builder: (_, _) =>
                        const Scaffold(body: Text('SettingsPage')),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/stats',
                    builder: (_, _) => const Scaffold(body: Text('StatsPage')),
                  ),
                ],
              ),
            ],
          ),
        ],
      );

      final container = await _pumpShell(
        tester,
        size: const Size(390, 844),
        isTv: false,
        signedIn: false,
        router: router,
      );

      // First redirect to /downloads -> selects Downloads and clears query.
      router.go('/downloads');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(container.read(librarySourceProvider), LibrarySource.downloads);

      // Switch manually to Local.
      await tester.tap(find.byKey(const Key('library-source-local')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(container.read(librarySourceProvider), LibrarySource.local);

      // Return to Home and redirect to /downloads a second time -> must re-select Downloads.
      router.go('/');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      router.go('/downloads');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(container.read(librarySourceProvider), LibrarySource.downloads);
    },
  );
}

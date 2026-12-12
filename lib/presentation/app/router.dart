import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/home/home_screen.dart';
import '../features/search/search_screen.dart';
import '../features/library/library_screen.dart';
import '../features/library/providers/library_provider.dart';
import '../features/downloads/downloads_screen.dart';
import '../features/ask/ask_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/settings/settings_shared.dart';
import '../features/stats/stats_screen.dart';
import '../features/artist/artist_featured_screen.dart';
import '../features/artist/artist_songs_screen.dart';
import '../features/artist/artist_releases_screen.dart';
import '../features/artist/artist_screen.dart';
import '../features/artist/artist_videos_screen.dart';
import '../features/album/album_screen.dart';
import '../features/playlist/playlist_screen.dart';
import '../features/browse_section/browse_section_screen.dart';
import '../features/explore/charts_screen.dart';
import '../features/explore/moods_screen.dart';
import '../features/explore/new_releases_screen.dart';
import '../features/podcast/podcast_screen.dart';
import '../features/podcast/episode_screen.dart';
import '../features/user/user_screen.dart';
import '../features/user/user_videos_screen.dart';
import '../features/user/user_playlists_screen.dart';
import '../features/library/widgets/smart_mix_detail_view.dart';
import '../features/ytm_library/ytm_library_screen.dart';
import '../providers/android_tv_provider.dart';
import '../shared/layouts/app_shell.dart';
import '../shared/layouts/shell_destinations.dart';
import '../shared/widgets/mobile_shared_top_bar.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

CustomTransitionPage<void> _slideUpPage({
  required LocalKey key,
  required Widget child,
}) {
  return CustomTransitionPage(
    key: key,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return SlideTransition(
        position: animation.drive(
          Tween(
            begin: const Offset(0.0, 1.0),
            end: Offset.zero,
          ).chain(CurveTween(curve: Curves.easeOutCubic)),
        ),
        child: child,
      );
    },
    transitionDuration: const Duration(milliseconds: 300),
    reverseTransitionDuration: const Duration(milliseconds: 250),
  );
}

final routerProvider = Provider<GoRouter>((ref) {
  List<NavigatorObserver> branchObservers(int branchIndex) => [
    BranchRouteObserver((canPop) {
      if (!ref.mounted) return;
      ref.read(branchCanPopProvider.notifier).setCanPop(branchIndex, canPop);
    }),
  ];

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/',
    // Inbound sonora:// is owned by app_links (Flutter deeplinking disabled in
    // AndroidManifest). Keep override as a belt-and-suspenders for cold start.
    overridePlatformDefaultLocation: true,
    onException: (context, state, router) {
      // Swallow unknown paths (e.g. /track/…) instead of ErrorScreen.
      debugPrint(
        'GoRouter ignored route ${state.uri} '
        '(deep links handled by SonoraLinkHandler)',
      );
    },
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            observers: branchObservers(0),
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const HomeScreen(),
                routes: [
                  GoRoute(
                    path: 'artist/:artistId',
                    pageBuilder: (context, state) => _slideUpPage(
                      key: state.pageKey,
                      child: ArtistScreen(
                        artistId: state.pathParameters['artistId']!,
                      ),
                    ),
                    routes: [
                      GoRoute(
                        path: 'albums',
                        pageBuilder: (context, state) {
                          final artistId = state.pathParameters['artistId']!;
                          final name = state.uri.queryParameters['name'];
                          return _slideUpPage(
                            key: state.pageKey,
                            child: ArtistReleasesScreen(
                              artistId: artistId,
                              artistName: name,
                              kind: ArtistReleaseKind.albums,
                            ),
                          );
                        },
                      ),
                      GoRoute(
                        path: 'singles',
                        pageBuilder: (context, state) {
                          final artistId = state.pathParameters['artistId']!;
                          final name = state.uri.queryParameters['name'];
                          return _slideUpPage(
                            key: state.pageKey,
                            child: ArtistReleasesScreen(
                              artistId: artistId,
                              artistName: name,
                              kind: ArtistReleaseKind.singles,
                            ),
                          );
                        },
                      ),
                      GoRoute(
                        path: 'videos',
                        pageBuilder: (context, state) {
                          final artistId = state.pathParameters['artistId']!;
                          final name = state.uri.queryParameters['name'];
                          return _slideUpPage(
                            key: state.pageKey,
                            child: ArtistVideosScreen(
                              artistId: artistId,
                              artistName: name,
                            ),
                          );
                        },
                      ),
                      GoRoute(
                        path: 'songs',
                        pageBuilder: (context, state) {
                          final artistId = state.pathParameters['artistId']!;
                          final name = state.uri.queryParameters['name'];
                          return _slideUpPage(
                            key: state.pageKey,
                            child: ArtistSongsScreen(
                              artistId: artistId,
                              artistName: name,
                            ),
                          );
                        },
                      ),
                      GoRoute(
                        path: 'featured',
                        pageBuilder: (context, state) {
                          final artistId = state.pathParameters['artistId']!;
                          final name = state.uri.queryParameters['name'];
                          return _slideUpPage(
                            key: state.pageKey,
                            child: ArtistFeaturedScreen(
                              artistId: artistId,
                              artistName: name,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'album/:albumId',
                    pageBuilder: (context, state) => _slideUpPage(
                      key: state.pageKey,
                      child: AlbumScreen(
                        albumId: state.pathParameters['albumId']!,
                        heroTag: state.uri.queryParameters['heroTag'],
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'playlist/:playlistId',
                    pageBuilder: (context, state) => _slideUpPage(
                      key: state.pageKey,
                      child: PlaylistScreen(
                        playlistId: state.pathParameters['playlistId']!,
                        heroTag: state.uri.queryParameters['heroTag'],
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'smart-mix/:type',
                    pageBuilder: (context, state) => _slideUpPage(
                      key: state.pageKey,
                      child: SmartMixDetailView(
                        type: state.pathParameters['type']!,
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'browse-section/:browseId',
                    pageBuilder: (context, state) {
                      final browseId = state.pathParameters['browseId']!;
                      final params = state.uri.queryParameters['params'];
                      final title =
                          state.uri.queryParameters['title'] ?? 'Section';
                      return _slideUpPage(
                        key: state.pageKey,
                        child: BrowseSectionScreen(
                          browseId: browseId,
                          params: params,
                          title: title,
                        ),
                      );
                    },
                  ),
                  GoRoute(
                    path: 'charts',
                    pageBuilder: (context, state) => _slideUpPage(
                      key: state.pageKey,
                      child: const ChartsScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'moods',
                    pageBuilder: (context, state) => _slideUpPage(
                      key: state.pageKey,
                      child: const MoodsScreen(),
                    ),
                    routes: [
                      GoRoute(
                        path: 'playlists',
                        pageBuilder: (context, state) {
                          final params =
                              state.uri.queryParameters['params'] ?? '';
                          final title =
                              state.uri.queryParameters['title'] ?? 'Mood';
                          return _slideUpPage(
                            key: state.pageKey,
                            child: MoodPlaylistsScreen(
                              params: params,
                              title: title,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'new-releases',
                    pageBuilder: (context, state) => _slideUpPage(
                      key: state.pageKey,
                      child: const NewReleasesScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'podcast/:browseId',
                    pageBuilder: (context, state) => _slideUpPage(
                      key: state.pageKey,
                      child: PodcastScreen(
                        browseId: state.pathParameters['browseId']!,
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'episode/:videoId',
                    pageBuilder: (context, state) => _slideUpPage(
                      key: state.pageKey,
                      child: EpisodeScreen(
                        videoId: state.pathParameters['videoId']!,
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'user/:channelId',
                    pageBuilder: (context, state) => _slideUpPage(
                      key: state.pageKey,
                      child: UserScreen(
                        channelId: state.pathParameters['channelId']!,
                      ),
                    ),
                    routes: [
                      GoRoute(
                        path: 'videos',
                        pageBuilder: (context, state) {
                          final channelId = state.pathParameters['channelId']!;
                          final params =
                              state.uri.queryParameters['params'] ?? '';
                          return _slideUpPage(
                            key: state.pageKey,
                            child: UserVideosScreen(
                              channelId: channelId,
                              params: params,
                            ),
                          );
                        },
                      ),
                      GoRoute(
                        path: 'playlists',
                        pageBuilder: (context, state) {
                          final channelId = state.pathParameters['channelId']!;
                          final params =
                              state.uri.queryParameters['params'] ?? '';
                          return _slideUpPage(
                            key: state.pageKey,
                            child: UserPlaylistsScreen(
                              channelId: channelId,
                              params: params,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            observers: branchObservers(1),
            routes: [
              GoRoute(
                path: '/search',
                builder: (context, state) => const SearchScreen(),
                routes: [
                  GoRoute(
                    path: 'podcast/:browseId',
                    pageBuilder: (context, state) => _slideUpPage(
                      key: state.pageKey,
                      child: PodcastScreen(
                        browseId: state.pathParameters['browseId']!,
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'episode/:videoId',
                    pageBuilder: (context, state) => _slideUpPage(
                      key: state.pageKey,
                      child: EpisodeScreen(
                        videoId: state.pathParameters['videoId']!,
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'user/:channelId',
                    pageBuilder: (context, state) => _slideUpPage(
                      key: state.pageKey,
                      child: UserScreen(
                        channelId: state.pathParameters['channelId']!,
                      ),
                    ),
                    routes: [
                      GoRoute(
                        path: 'videos',
                        pageBuilder: (context, state) {
                          final channelId = state.pathParameters['channelId']!;
                          final params =
                              state.uri.queryParameters['params'] ?? '';
                          return _slideUpPage(
                            key: state.pageKey,
                            child: UserVideosScreen(
                              channelId: channelId,
                              params: params,
                            ),
                          );
                        },
                      ),
                      GoRoute(
                        path: 'playlists',
                        pageBuilder: (context, state) {
                          final channelId = state.pathParameters['channelId']!;
                          final params =
                              state.uri.queryParameters['params'] ?? '';
                          return _slideUpPage(
                            key: state.pageKey,
                            child: UserPlaylistsScreen(
                              channelId: channelId,
                              params: params,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            observers: branchObservers(2),
            routes: [
              GoRoute(
                path: '/library',
                builder: (context, state) => LibraryScreen(
                  initialSource: librarySourceFromQuery(
                    state.uri.queryParameters['source'],
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            observers: branchObservers(3),
            routes: [
              GoRoute(
                path: '/downloads',
                redirect: (_, _) => ref.read(isAndroidTvProvider)
                    ? null
                    : '/library?source=downloads',
                builder: (context, state) => const DownloadsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            observers: branchObservers(4),
            routes: [
              GoRoute(
                path: '/ask',
                builder: (context, state) => AskScreen(
                  initialPrompt: state.uri.queryParameters['prompt'],
                  initialDropId: state.uri.queryParameters['dropId'],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            observers: branchObservers(5),
            routes: [
              GoRoute(
                path: '/ytmusic',
                redirect: (_, _) => ref.read(isAndroidTvProvider)
                    ? null
                    : '/library?source=ytmusic',
                builder: (context, state) => const YtmLibraryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            observers: branchObservers(6),
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => SettingsScreen(
                  initialCategory: settingsCategoryFromSection(
                    state.uri.queryParameters['section'],
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            observers: branchObservers(kStatsBranchIndex),
            routes: [
              GoRoute(
                path: '/stats',
                builder: (context, state) => const StatsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

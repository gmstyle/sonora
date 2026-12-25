import 'dart:async';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonora/domain/models/library_models.dart';
import 'package:sonora/domain/repositories/library_repository.dart';
import 'package:sonora/domain/repositories/music_repository.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/presentation/features/album/providers/album_provider.dart';
import 'package:sonora/presentation/features/player/player_navigation.dart';
import 'package:sonora/presentation/features/playlist/providers/playlist_provider.dart';
import 'package:sonora/presentation/features/podcast/providers/podcast_provider.dart';
import 'package:sonora/presentation/providers/action_feedback_provider.dart';
import 'package:sonora/presentation/providers/connectivity_provider.dart';
import 'package:sonora/presentation/providers/download_provider.dart';
import 'package:sonora/presentation/providers/library_notifier.dart';
import 'package:sonora/presentation/providers/library_repository_provider.dart';
import 'package:sonora/presentation/providers/music_repository_provider.dart';
import 'package:sonora/presentation/providers/player_provider.dart';
import 'package:sonora/presentation/shared/widgets/context_menu_sheet.dart';
import 'package:sonora/presentation/shared/widgets/detail_actions_bar.dart';

class _RecordingLibraryRepository extends Fake implements LibraryRepository {
  final deletedIds = <int>[];

  @override
  Future<void> deletePlaylist(int id) async {
    deletedIds.add(id);
  }

  @override
  Future<List<LocalPlaylistModel>> getAllPlaylists() async => const [];

  @override
  Stream<List<LocalPlaylistModel>> watchAllPlaylists() =>
      Stream.value(const []);

  @override
  Future<void> updateLikedSongMetadata(
    String videoId, {
    String? artistId,
    String? albumId,
    String? artistsJson,
  }) async {}
}

class _FakePlayer extends PlayerNotifier {
  @override
  PlayerState build() => const PlayerState();
}

class _FakeMusicRepository extends Fake implements MusicRepository {
  @override
  Future<SongFull> getSong(String videoId) async {
    return SongFull(
      type: 'SONG',
      videoId: videoId,
      name: 'Track 1',
      artists: [ArtistBasic(artistId: 'art1', name: 'Artist')],
      duration: 180,
      thumbnails: const [],
      formats: const [],
      adaptiveFormats: const [],
    );
  }
}

List _songMenuOverrides() => [
  playerStateProvider.overrideWith(_FakePlayer.new),
  musicRepositoryProvider.overrideWithValue(_FakeMusicRepository()),
  likedSongProvider.overrideWith(
    (ref, id) => Stream<LikedSongModel?>.value(null),
  ),
];

class _RecordingDownloads extends DownloadsNotifier {
  final started = <String>[];
  final subdirectories = <String?>[];
  final batchNames = <String?>[];

  @override
  Map<String, ActiveDownload> build() => {};

  @override
  bool isDownloading(String videoId) => started.contains(videoId);

  @override
  Future<void> startDownload({
    required String videoId,
    required String title,
    required String artist,
    String? artistsJson,
    String? thumbnailUrl,
    String? subdirectory,
    bool isExplicit = false,
    bool isVideo = false,
    String? batchId,
    String? batchName,
    int? batchTotal,
    int? collectionIndex,
  }) async {
    started.add(videoId);
    subdirectories.add(subdirectory);
    batchNames.add(batchName);
  }

  @override
  Future<void> deleteDownload(String videoId) async {}
}

AlbumFull _album({List<ArtistBasic>? artists}) {
  final trackArtist = ArtistBasic(artistId: 'art1', name: 'Artist');
  return AlbumFull(
    type: 'ALBUM',
    albumId: 'alb1',
    playlistId: 'pl1',
    name: 'Night Bloom',
    artists: artists ?? [trackArtist],
    year: 2021,
    thumbnails: const [],
    songs: [
      SongDetailed(
        type: 'SONG',
        videoId: 'vid1',
        name: 'Track 1',
        artists: [trackArtist],
        thumbnails: const [],
      ),
      SongDetailed(
        type: 'SONG',
        videoId: 'vid2',
        name: 'Track 2',
        artists: [trackArtist],
        thumbnails: const [],
      ),
    ],
    relatedReleases: const [],
  );
}

List<VideoDetailed> _videos() {
  final artist = ArtistBasic(artistId: 'art1', name: 'Artist');
  return [
    VideoDetailed(
      type: 'VIDEO',
      videoId: 'vid1',
      name: 'Track 1',
      artists: [artist],
      thumbnails: const [],
    ),
    VideoDetailed(
      type: 'VIDEO',
      videoId: 'vid2',
      name: 'Track 2',
      artists: [artist],
      thumbnails: const [],
    ),
  ];
}

PodcastFull _podcast() {
  return PodcastFull(
    browseId: 'MPSP1',
    name: 'Cool Show',
    author: ArtistBasic(artistId: 'art1', name: 'Host'),
    thumbnails: const [],
    episodes: [
      PodcastEpisode(
        videoId: 'ep1',
        browseId: 'epb1',
        name: 'Episode 1',
        thumbnails: const [],
      ),
      PodcastEpisode(
        videoId: 'ep2',
        browseId: 'epb2',
        name: 'Episode 2',
        thumbnails: const [],
      ),
    ],
  );
}

const _omitBusyActions = {
  DetailActionId.play,
  DetailActionId.shuffle,
  DetailActionId.queue,
  DetailActionId.save,
  DetailActionId.share,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<ProviderContainer> pumpMenu(
    WidgetTester tester, {
    required Future<void> Function(BuildContext context) open,
    List extraOverrides = const [],
    List<DownloadModel> existingDownloads = const [],
  }) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isOfflineProvider.overrideWithValue(false),
          allDownloadsProvider.overrideWith(
            (ref) => Stream.value(existingDownloads),
          ),
          activeDownloadsProvider.overrideWith(_RecordingDownloads.new),
          ...extraOverrides,
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => open(context),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
  }

  Future<void> tapMenuLabel(WidgetTester tester, String label) async {
    final finder = find.text(label);
    expect(finder, findsOneWidget);
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> tapDownloadAfterFetchCompletes(
    WidgetTester tester, {
    required VoidCallback completeFetch,
  }) async {
    await tapMenuLabel(tester, 'Download');
    expect(find.text('Download'), findsNothing);
    completeFetch();
    await tester.pump();
    await tester.pump();
  }

  testWidgets('album context download enqueues after the sheet is disposed', (
    tester,
  ) async {
    final gate = Completer<AlbumFull>();
    final container = await pumpMenu(
      tester,
      open: (context) => ContextMenuSheet.showForAlbum(
        context,
        albumId: 'alb1',
        name: 'Night Bloom',
        artist: 'Artist',
        omitActionIds: _omitBusyActions,
      ),
      extraOverrides: [albumProvider.overrideWith((ref, _) => gate.future)],
    );

    await tapDownloadAfterFetchCompletes(
      tester,
      completeFetch: () => gate.complete(_album()),
    );

    final feedback = container.read(actionFeedbackProvider);
    expect(feedback?.message, isNull);
    final downloads =
        container.read(activeDownloadsProvider.notifier) as _RecordingDownloads;
    expect(downloads.started, ['vid1', 'vid2']);
    expect(downloads.subdirectories, [
      'Artist - Night Bloom',
      'Artist - Night Bloom',
    ]);
    expect(downloads.batchNames, ['Night Bloom', 'Night Bloom']);
  });

  testWidgets(
    'album context download falls back to menu artist when album.artists is empty',
    (tester) async {
      final gate = Completer<AlbumFull>();
      final container = await pumpMenu(
        tester,
        open: (context) => ContextMenuSheet.showForAlbum(
          context,
          albumId: 'alb1',
          name: 'Night Bloom',
          artist: 'Jamilah Barry',
          omitActionIds: _omitBusyActions,
        ),
        extraOverrides: [albumProvider.overrideWith((ref, _) => gate.future)],
      );

      await tapDownloadAfterFetchCompletes(
        tester,
        completeFetch: () => gate.complete(_album(artists: const [])),
      );

      final downloads = container.read(
        activeDownloadsProvider.notifier,
      ) as _RecordingDownloads;
      expect(downloads.subdirectories, [
        'Jamilah Barry - Night Bloom',
        'Jamilah Barry - Night Bloom',
      ]);
      expect(downloads.batchNames, ['Night Bloom', 'Night Bloom']);
    },
  );

  testWidgets(
    'album context download falls back to album name when both artists are empty',
    (tester) async {
      final gate = Completer<AlbumFull>();
      final container = await pumpMenu(
        tester,
        open: (context) => ContextMenuSheet.showForAlbum(
          context,
          albumId: 'alb1',
          name: 'Night Bloom',
          artist: '',
          omitActionIds: _omitBusyActions,
        ),
        extraOverrides: [albumProvider.overrideWith((ref, _) => gate.future)],
      );

      await tapDownloadAfterFetchCompletes(
        tester,
        completeFetch: () => gate.complete(_album(artists: const [])),
      );

      final downloads = container.read(
        activeDownloadsProvider.notifier,
      ) as _RecordingDownloads;
      expect(downloads.subdirectories, ['Night Bloom', 'Night Bloom']);
      expect(downloads.batchNames, ['Night Bloom', 'Night Bloom']);
    },
  );

  testWidgets(
    'playlist context download enqueues after the sheet is disposed',
    (tester) async {
      final gate = Completer<List<VideoDetailed>>();
      final container = await pumpMenu(
        tester,
        open: (context) => ContextMenuSheet.showForPlaylist(
          context,
          playlistId: 'PL1',
          name: 'Mix',
          omitActionIds: _omitBusyActions,
        ),
        extraOverrides: [
          playlistVideosProvider.overrideWith((ref, _) => gate.future),
        ],
      );

      await tapDownloadAfterFetchCompletes(
        tester,
        completeFetch: () => gate.complete(_videos()),
      );

      final feedback = container.read(actionFeedbackProvider);
      expect(feedback?.message, isNull);
      final downloads = container.read(
        activeDownloadsProvider.notifier,
      ) as _RecordingDownloads;
      expect(downloads.started, ['vid1', 'vid2']);
    },
  );

  testWidgets('podcast context download enqueues after the sheet is disposed', (
    tester,
  ) async {
    final gate = Completer<PodcastFull>();
    final container = await pumpMenu(
      tester,
      open: (context) => ContextMenuSheet.showForPodcast(
        context,
        browseId: 'MPSP1',
        name: 'Cool Show',
        omitActionIds: _omitBusyActions,
      ),
      extraOverrides: [podcastProvider.overrideWith((ref, _) => gate.future)],
    );

    await tapDownloadAfterFetchCompletes(
      tester,
      completeFetch: () => gate.complete(_podcast()),
    );

    final feedback = container.read(actionFeedbackProvider);
    expect(feedback?.message, isNull);
    final downloads =
        container.read(activeDownloadsProvider.notifier) as _RecordingDownloads;
    expect(downloads.started, ['ep1', 'ep2']);
  });

  testWidgets('song context download enqueues after the sheet is disposed', (
    tester,
  ) async {
    final container = await pumpMenu(
      tester,
      open: (context) => ContextMenuSheet.showForSong(
        context,
        videoId: 'vid1',
        title: 'Track 1',
        artist: 'Artist',
        artistId: 'art1',
        albumId: 'alb1',
      ),
      extraOverrides: _songMenuOverrides(),
    );

    await tapMenuLabel(tester, 'Download');
    expect(find.text('Download'), findsNothing);

    final feedback = container.read(actionFeedbackProvider);
    expect(feedback?.message, isNull);
    final downloads =
        container.read(activeDownloadsProvider.notifier) as _RecordingDownloads;
    expect(downloads.started, ['vid1']);
  });

  testWidgets(
    'already-downloaded song re-download uses root context after pop',
    (tester) async {
      final existing = DownloadModel(
        videoId: 'vid1',
        title: 'Track 1',
        artist: 'Artist',
        status: 'completed',
      );
      final container = await pumpMenu(
        tester,
        open: (context) => ContextMenuSheet.showForSong(
          context,
          videoId: 'vid1',
          title: 'Track 1',
          artist: 'Artist',
          artistId: 'art1',
          albumId: 'alb1',
        ),
        extraOverrides: _songMenuOverrides(),
        existingDownloads: [existing],
      );

      await tapMenuLabel(tester, 'Downloaded');
      expect(find.text('Already downloaded'), findsOneWidget);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      final feedback = container.read(actionFeedbackProvider);
      expect(feedback?.message, isNull);
      final downloads = container.read(
        activeDownloadsProvider.notifier,
      ) as _RecordingDownloads;
      expect(downloads.started, ['vid1']);
    },
  );

  testWidgets(
    'deleting a custom playlist from detail pops its nested branch navigator',
    (tester) async {
      final repo = _RecordingLibraryRepository();
      final playlist = LocalPlaylistModel(
        id: 42,
        name: 'Road Trip',
        createdAt: DateTime(2026, 11, 28),
      );
      var updatedCount = 0;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            isOfflineProvider.overrideWithValue(false),
            libraryRepositoryProvider.overrideWithValue(repo),
            playerStateProvider.overrideWith(_FakePlayer.new),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              // Nested Navigator mimics a StatefulShellRoute tab branch.
              body: Navigator(
                onGenerateRoute: (_) => MaterialPageRoute<void>(
                  builder: (branchContext) => Center(
                    child: TextButton(
                      onPressed: () {
                        Navigator.of(branchContext).push(
                          MaterialPageRoute<void>(
                            builder: (detailContext) => Scaffold(
                              body: Center(
                                child: TextButton(
                                  onPressed: () =>
                                      ContextMenuSheet.showForCustomPlaylist(
                                        detailContext,
                                        playlist: playlist,
                                        hideGoToPlaylist: true,
                                        onUpdated: () => updatedCount++,
                                      ),
                                  child: const Text('Detail Page'),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                      child: const Text('Library Root'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Library Root'));
      await tester.pumpAndSettle();
      expect(find.text('Detail Page'), findsOneWidget);

      await tester.tap(find.text('Detail Page'));
      await tester.pumpAndSettle();

      await tapMenuLabel(tester, 'Delete playlist');
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(repo.deletedIds, [42]);
      expect(updatedCount, 1);
      expect(find.text('Detail Page'), findsNothing);
      expect(find.text('Library Root'), findsOneWidget);
    },
  );

  group('context menu Go-to navigation closes full player overlay', () {
    Future<GoRouter> pumpShellAndRouter(
      WidgetTester tester, {
      required Widget Function(BuildContext) fullPlayerBody,
    }) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final rootKey = GlobalKey<NavigatorState>();
      final router = GoRouter(
        navigatorKey: rootKey,
        initialLocation: '/',
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (context, state, shell) => Scaffold(
              body: shell,
              bottomNavigationBar: TextButton(
                onPressed: () {
                  Navigator.of(context, rootNavigator: true).push(
                    trackFullPlayerRoute(
                      MaterialPageRoute<void>(
                        fullscreenDialog: true,
                        builder: (playerCtx) =>
                            Scaffold(body: fullPlayerBody(playerCtx)),
                      ),
                    ),
                  );
                },
                child: const Text('Open Full Player'),
              ),
            ),
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/',
                    builder: (context, _) => Scaffold(
                      body: Column(
                        children: [
                          TextButton(
                            onPressed: () => ContextMenuSheet.showForSong(
                              context,
                              videoId: 'vid1',
                              title: 'Song Outside',
                              artist: 'Artist 1',
                              artistId: 'art1',
                              albumId: 'alb1',
                            ),
                            child: const Text('Outside Song Menu'),
                          ),
                        ],
                      ),
                    ),
                    routes: [
                      GoRoute(
                        path: 'artist/:artistId',
                        builder: (ctx, state) => Scaffold(
                          body: Column(
                            children: [
                              Text(
                                'ARTIST:${state.pathParameters['artistId']}',
                              ),
                              TextButton(
                                onPressed: () => Navigator.of(ctx).pop(),
                                child: const Text('Back'),
                              ),
                            ],
                          ),
                        ),
                      ),
                      GoRoute(
                        path: 'album/:albumId',
                        builder: (ctx, state) => Scaffold(
                          body: Column(
                            children: [
                              Text('ALBUM:${state.pathParameters['albumId']}'),
                              TextButton(
                                onPressed: () => Navigator.of(ctx).pop(),
                                child: const Text('Back'),
                              ),
                            ],
                          ),
                        ),
                      ),
                      GoRoute(
                        path: 'playlist/:playlistId',
                        builder: (_, state) => Scaffold(
                          body: Text(
                            'PLAYLIST:${state.pathParameters['playlistId']}',
                          ),
                        ),
                      ),
                      GoRoute(
                        path: 'podcast/:browseId',
                        builder: (_, state) => Scaffold(
                          body: Text(
                            'PODCAST:${state.pathParameters['browseId']}',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            isOfflineProvider.overrideWithValue(false),
            libraryRepositoryProvider.overrideWithValue(
              _RecordingLibraryRepository(),
            ),
            downloadedIdsProvider.overrideWithValue(const <String>{}),
            likedAlbumProvider.overrideWith((ref, id) => Stream.value(null)),
            followedArtistProvider.overrideWith(
              (ref, id) => Stream.value(null),
            ),
            likedPlaylistProvider.overrideWith((ref, id) => Stream.value(null)),
            likedPodcastProvider.overrideWith((ref, id) => Stream.value(null)),
            likedEpisodeProvider.overrideWith((ref, id) => Stream.value(null)),
            ..._songMenuOverrides(),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('en'),
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      return router;
    }

    testWidgets(
      'song, multi-artist, album, artist, playlist, podcast, and episode menus dismiss full player and show destination',
      (tester) async {
        await pumpShellAndRouter(
          tester,
          fullPlayerBody: (playerCtx) => Column(
            children: [
              const Text('FULL_PLAYER_OVERLAY'),
              TextButton(
                onPressed: () => ContextMenuSheet.showForSong(
                  playerCtx,
                  videoId: 'vid_s1',
                  title: 'Suggested Song',
                  artist: 'Artist One',
                  artistId: 'art_one',
                  albumId: 'alb_one',
                ),
                child: const Text('Song Menu'),
              ),
              TextButton(
                onPressed: () => ContextMenuSheet.showForSong(
                  playerCtx,
                  videoId: 'vid_s2',
                  title: 'Collab Song',
                  artist: 'Artist A, Artist B',
                  artists: [
                    ArtistBasic(artistId: 'art_a', name: 'Artist A'),
                    ArtistBasic(artistId: 'art_b', name: 'Artist B'),
                  ],
                ),
                child: const Text('Collab Song Menu'),
              ),
              TextButton(
                onPressed: () => ContextMenuSheet.showForAlbum(
                  playerCtx,
                  albumId: 'alb_two',
                  name: 'Album Two',
                  artist: 'Artist Two',
                  artistId: 'art_two',
                ),
                child: const Text('Album Menu'),
              ),
              TextButton(
                onPressed: () => ContextMenuSheet.showForArtist(
                  playerCtx,
                  artistId: 'art_three',
                  name: 'Artist Three',
                ),
                child: const Text('Artist Menu'),
              ),
              TextButton(
                onPressed: () => ContextMenuSheet.showForPlaylist(
                  playerCtx,
                  playlistId: 'pl_one',
                  name: 'Playlist One',
                ),
                child: const Text('Playlist Menu'),
              ),
              TextButton(
                onPressed: () => ContextMenuSheet.showForPodcast(
                  playerCtx,
                  browseId: 'pod_one',
                  name: 'Podcast One',
                ),
                child: const Text('Podcast Menu'),
              ),
              TextButton(
                onPressed: () => ContextMenuSheet.showForEpisode(
                  playerCtx,
                  videoId: 'ep_1',
                  name: 'Episode 1',
                  podcastBrowseId: 'pod_two',
                ),
                child: const Text('Episode Menu'),
              ),
            ],
          ),
        );

        Future<void> openPlayerAndMenu(String buttonLabel) async {
          await tester.tap(find.text('Open Full Player'));
          await tester.pumpAndSettle();
          expect(find.text('FULL_PLAYER_OVERLAY'), findsOneWidget);
          await tester.tap(find.text(buttonLabel));
          await tester.pumpAndSettle();
        }

        // Single song -> Go to Artist
        await openPlayerAndMenu('Song Menu');
        await tapMenuLabel(tester, 'Go to Artist');
        expect(find.text('FULL_PLAYER_OVERLAY'), findsNothing);
        expect(find.text('ARTIST:art_one'), findsOneWidget);
        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();

        // Single song -> Go to Album
        await openPlayerAndMenu('Song Menu');
        await tapMenuLabel(tester, 'Go to Album');
        expect(find.text('FULL_PLAYER_OVERLAY'), findsNothing);
        expect(find.text('ALBUM:alb_one'), findsOneWidget);
        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();

        // Multi-artist song -> Go to Artists -> pick second artist
        await openPlayerAndMenu('Collab Song Menu');
        await tapMenuLabel(tester, 'Go to Artists');
        await tester.tap(find.text('Artist B'));
        await tester.pumpAndSettle();
        expect(find.text('FULL_PLAYER_OVERLAY'), findsNothing);
        expect(find.text('ARTIST:art_b'), findsOneWidget);
        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();

        // Album card menu -> Go to Album
        await openPlayerAndMenu('Album Menu');
        await tapMenuLabel(tester, 'Go to Album');
        expect(find.text('FULL_PLAYER_OVERLAY'), findsNothing);
        expect(find.text('ALBUM:alb_two'), findsOneWidget);
        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();

        // Artist card menu -> Go to Artist
        await openPlayerAndMenu('Artist Menu');
        await tapMenuLabel(tester, 'Go to Artist');
        expect(find.text('FULL_PLAYER_OVERLAY'), findsNothing);
        expect(find.text('ARTIST:art_three'), findsOneWidget);
        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();

        // Playlist card menu -> Go to Playlist
        await openPlayerAndMenu('Playlist Menu');
        await tapMenuLabel(tester, 'Go to Playlist');
        expect(find.text('FULL_PLAYER_OVERLAY'), findsNothing);
        expect(find.text('PLAYLIST:pl_one'), findsOneWidget);
        tester.state<NavigatorState>(find.byType(Navigator).last).pop();
        await tester.pumpAndSettle();

        // Podcast menu -> Go to Podcast
        await openPlayerAndMenu('Podcast Menu');
        await tapMenuLabel(tester, 'Go to Podcast');
        expect(find.text('FULL_PLAYER_OVERLAY'), findsNothing);
        expect(find.text('PODCAST:pod_one'), findsOneWidget);
        tester.state<NavigatorState>(find.byType(Navigator).last).pop();
        await tester.pumpAndSettle();

        // Episode menu (without custom callback) -> Go to Podcast
        await openPlayerAndMenu('Episode Menu');
        await tapMenuLabel(tester, 'Go to Podcast');
        expect(find.text('FULL_PLAYER_OVERLAY'), findsNothing);
        expect(find.text('PODCAST:pod_two'), findsOneWidget);
      },
    );

    testWidgets(
      'navigating from outside or on top of an existing detail route keeps shell history intact',
      (tester) async {
        final router = await pumpShellAndRouter(
          tester,
          fullPlayerBody: (playerCtx) => Column(
            children: [
              const Text('FULL_PLAYER_OVERLAY'),
              TextButton(
                onPressed: () => ContextMenuSheet.showForSong(
                  playerCtx,
                  videoId: 'vid_s1',
                  title: 'Suggested Song',
                  artist: 'Artist One',
                  artistId: 'art_one',
                ),
                child: const Text('Song Menu'),
              ),
            ],
          ),
        );

        // 1) Outside full player: / -> Go to Artist -> Back -> /.
        await tester.tap(find.text('Outside Song Menu'));
        await tester.pumpAndSettle();
        await tapMenuLabel(tester, 'Go to Artist');

        expect(find.text('ARTIST:art1'), findsOneWidget);
        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();
        expect(find.text('Outside Song Menu'), findsOneWidget);

        // 2) Push /album/alb_prev, open full player above it, Go to Artist -> Back returns to /album/alb_prev.
        router.push('/album/alb_prev');
        await tester.pumpAndSettle();
        expect(find.text('ALBUM:alb_prev'), findsOneWidget);

        await tester.tap(find.text('Open Full Player'));
        await tester.pumpAndSettle();
        expect(find.text('FULL_PLAYER_OVERLAY'), findsOneWidget);

        await tester.tap(find.text('Song Menu'));
        await tester.pumpAndSettle();
        await tapMenuLabel(tester, 'Go to Artist');

        expect(find.text('FULL_PLAYER_OVERLAY'), findsNothing);
        expect(find.text('ARTIST:art_one'), findsOneWidget);

        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();
        expect(find.text('ALBUM:alb_prev'), findsOneWidget);
      },
    );
  });
}

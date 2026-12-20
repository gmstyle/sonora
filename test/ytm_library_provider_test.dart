import 'dart:async';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonora/domain/repositories/music_repository.dart';
import 'package:sonora/presentation/features/ytm_library/providers/ytm_library_provider.dart';
import 'package:sonora/presentation/providers/music_repository_provider.dart';
import 'package:sonora/presentation/providers/youtube_account_provider.dart';

class _FakeFeedRepository extends Fake implements MusicRepository {
  final List<(String, String?, String?)> requests = [];
  Completer<LibraryPageResult>? pendingCompleter;
  late LibraryPageResult Function(
    String browseId,
    String? params,
    String? continuation,
  )
  handler;

  @override
  Future<LibraryPageResult> getLibraryPage({
    String browseId = feMusicLibraryLanding,
    String? params,
    String? continuation,
  }) {
    requests.add((browseId, params, continuation));
    if (pendingCompleter != null) {
      final c = pendingCompleter!;
      pendingCompleter = null;
      return c.future;
    }
    return Future.value(handler(browseId, params, continuation));
  }
}

class _FakeYoutubeAccount extends YoutubeAccountNotifier {
  _FakeYoutubeAccount(this.initialSignedIn);

  final bool initialSignedIn;

  @override
  YoutubeAccountState build() => YoutubeAccountState(signedIn: initialSignedIn);
}

void main() {
  final landingChips = [
    LibraryFilterChip(
      title: 'Playlists',
      browseId: feMusicLikedPlaylists,
      isSelected: false,
    ),
    LibraryFilterChip(
      title: 'Artists',
      browseId: feMusicLibraryArtists,
      isSelected: false,
    ),
  ];

  final sortOptions = [
    LibrarySortOption(
      title: 'Recent activity',
      continuation: 'sort_recent',
      isSelected: true,
    ),
    LibrarySortOption(
      title: 'A to Z',
      continuation: 'sort_az',
      isSelected: false,
    ),
  ];

  test('stays idle when signed out without calling repository', () async {
    final repo = _FakeFeedRepository()
      ..handler = (_, _, _) => LibraryPageResult(items: const []);
    final container = ProviderContainer(
      overrides: [
        musicRepositoryProvider.overrideWithValue(repo),
        youtubeAccountProvider.overrideWith(() => _FakeYoutubeAccount(false)),
      ],
    );
    addTearDown(container.dispose);

    final state = container.read(ytmLibraryFeedProvider);
    await Future<void>.delayed(Duration.zero);

    expect(state.isLoading, isFalse);
    expect(state.items, isEmpty);
    expect(repo.requests, isEmpty);
  });

  test(
    'loads landing, switches chips, sorts, paginates, and filters',
    () async {
      final playlist = PlaylistDetailed(
        type: 'PLAYLIST',
        playlistId: 'PL_1',
        name: 'Night Drive',
        artists: [ArtistBasic(name: 'Gabriele')],
        thumbnails: const [],
      );
      final album = AlbumDetailed(
        type: 'ALBUM',
        albumId: 'MPREb_1',
        playlistId: 'OLAK_1',
        name: 'Discovery',
        artists: [ArtistBasic(name: 'Daft Punk')],
        thumbnails: const [],
      );
      final artist = ArtistDetailed(
        type: 'ARTIST',
        artistId: 'UC_dp',
        name: 'Daft Punk',
        thumbnails: const [],
      );
      final pod = PodcastDetailed(
        type: 'PODCAST',
        browseId: 'MPSP_1',
        name: 'Tech Cast',
        author: 'Host Name',
        thumbnails: const [],
      );

      final repo = _FakeFeedRepository()
        ..handler = (browseId, _, continuation) {
          if (continuation == 'page_2') {
            return LibraryPageResult(items: [pod]);
          }
          if (continuation == 'sort_az') {
            return LibraryPageResult(items: [album]);
          }
          if (browseId == feMusicLibraryArtists) {
            return LibraryPageResult(
              chips: [
                LibraryFilterChip(
                  title: 'Artists',
                  browseId: feMusicLibraryLanding,
                  isSelected: true,
                ),
              ],
              items: [artist],
            );
          }
          return LibraryPageResult(
            chips: landingChips,
            sortOptions: sortOptions,
            items: [playlist],
            continuation: 'page_2',
          );
        };

      final container = ProviderContainer(
        overrides: [
          musicRepositoryProvider.overrideWithValue(repo),
          youtubeAccountProvider.overrideWith(() => _FakeYoutubeAccount(true)),
        ],
      );
      addTearDown(container.dispose);

      container.read(ytmLibraryFeedProvider);
      await Future<void>.delayed(Duration.zero);

      var state = container.read(ytmLibraryFeedProvider);
      expect(state.isLoading, isFalse);
      expect(state.items, [playlist]);
      expect(state.chips, hasLength(2));
      expect(state.continuation, 'page_2');

      // Pagination appends items and clears continuation.
      await container.read(ytmLibraryFeedProvider.notifier).loadMore();
      state = container.read(ytmLibraryFeedProvider);
      expect(state.items, [playlist, pod]);
      expect(state.continuation, isNull);

      // Search filters across titles & podcast author.
      container.read(ytmLibraryFeedProvider.notifier).setSearchQuery('host');
      expect(container.read(ytmLibraryFeedProvider).filteredItems, [pod]);
      container.read(ytmLibraryFeedProvider.notifier).setSearchQuery('');

      // Sort keeps header chips when continuation omits them.
      await container
          .read(ytmLibraryFeedProvider.notifier)
          .selectSort(sortOptions[1]);
      state = container.read(ytmLibraryFeedProvider);
      expect(state.items, [album]);
      expect(state.chips, hasLength(2));
      expect(state.sortOptions[1].isSelected, isTrue);

      // Chip selection switches browseId and preserves all category chips.
      await container
          .read(ytmLibraryFeedProvider.notifier)
          .selectChip(landingChips[1]);
      state = container.read(ytmLibraryFeedProvider);
      expect(state.items, [artist]);
      expect(state.selectedBrowseId, feMusicLibraryArtists);
      expect(state.chips, hasLength(2));
      expect(state.chips[0].title, 'Playlists');
      expect(state.chips[0].isSelected, isFalse);
      expect(state.chips[0].browseId, feMusicLikedPlaylists);
      expect(state.chips[1].title, 'Artists');
      expect(state.chips[1].isSelected, isTrue);
      expect(state.chips[1].browseId, feMusicLibraryArtists);

      // Tapping an already-selected chip returns to landing.
      await container
          .read(ytmLibraryFeedProvider.notifier)
          .selectChip(state.chips[1]);
      state = container.read(ytmLibraryFeedProvider);
      expect(state.selectedBrowseId, feMusicLibraryLanding);
      expect(state.chips.every((c) => !c.isSelected), isTrue);
    },
  );

  test(
    'drops stale in-flight response when newer chip load finishes first',
    () async {
      final slowFirst = Completer<LibraryPageResult>();
      final fastArtist = ArtistDetailed(
        type: 'ARTIST',
        artistId: 'UC_fast',
        name: 'Fast Artist',
        thumbnails: const [],
      );

      final repo = _FakeFeedRepository()
        ..pendingCompleter = slowFirst
        ..handler = (_, _, _) => LibraryPageResult(items: [fastArtist]);

      final container = ProviderContainer(
        overrides: [
          musicRepositoryProvider.overrideWithValue(repo),
          youtubeAccountProvider.overrideWith(() => _FakeYoutubeAccount(true)),
        ],
      );
      addTearDown(container.dispose);

      container.read(ytmLibraryFeedProvider);
      await Future<void>.delayed(Duration.zero);

      await container
          .read(ytmLibraryFeedProvider.notifier)
          .selectChip(landingChips[1]);

      slowFirst.complete(
        LibraryPageResult(
          items: [
            ArtistDetailed(
              type: 'ARTIST',
              artistId: 'UC_stale',
              name: 'Stale Artist',
              thumbnails: const [],
            ),
          ],
        ),
      );
      await Future<void>.delayed(Duration.zero);

      final state = container.read(ytmLibraryFeedProvider);
      expect(state.items, [fastArtist]);
    },
  );

  test(
    'maps the create-playlist tile and drops unsupported create tiles',
    () async {
      PlaylistDetailed createTile(String name) => PlaylistDetailed(
        type: 'PLAYLIST',
        playlistId: '',
        name: name,
        artists: const [],
        thumbnails: const [],
      );
      final createPlaylist = createTile('Nuova playlist');
      final createPodcast = createTile('Nuovo podcast');
      final realPlaylist = PlaylistDetailed(
        type: 'PLAYLIST',
        playlistId: 'PL_1',
        name: 'Night Drive',
        artists: const [],
        thumbnails: const [],
      );

      final repo = _FakeFeedRepository()
        ..handler = (browseId, _, _) {
          return switch (browseId) {
            feMusicLikedPlaylists => LibraryPageResult(
              items: [createPlaylist, realPlaylist],
            ),
            feMusicLibraryPodcasts => LibraryPageResult(items: [createPodcast]),
            _ => LibraryPageResult(items: [createTile('Nuova playlist')]),
          };
        };

      final container = ProviderContainer(
        overrides: [
          musicRepositoryProvider.overrideWithValue(repo),
          youtubeAccountProvider.overrideWith(() => _FakeYoutubeAccount(true)),
        ],
      );
      addTearDown(container.dispose);

      container.read(ytmLibraryFeedProvider);
      await Future<void>.delayed(Duration.zero);

      // Empty-id tiles on the landing feed are never rendered.
      expect(container.read(ytmLibraryFeedProvider).items, isEmpty);

      final notifier = container.read(ytmLibraryFeedProvider.notifier);
      await notifier.selectChip(
        LibraryFilterChip(
          title: 'Playlists',
          browseId: feMusicLikedPlaylists,
          isSelected: false,
        ),
      );
      var items = container.read(ytmLibraryFeedProvider).items;
      expect(items, hasLength(2));
      expect(items.first, isA<YtmLibraryQuickActionItem>());
      expect(
        (items.first as YtmLibraryQuickActionItem).action,
        YtmLibraryQuickAction.createPlaylist,
      );
      expect(items.last, same(realPlaylist));

      await notifier.selectChip(
        LibraryFilterChip(
          title: 'Podcasts',
          browseId: feMusicLibraryPodcasts,
          isSelected: false,
        ),
      );
      items = container.read(ytmLibraryFeedProvider).items;
      expect(items, isEmpty);
    },
  );

  test('insertCreatedPlaylist shows after quick action, survives stale refresh, and reconciles with server / rename / delete', () async {
    final existing = PlaylistDetailed(
      type: 'PLAYLIST',
      playlistId: 'PL_existing',
      name: 'Existing',
      artists: const [],
      thumbnails: const [],
    );
    final createTile = PlaylistDetailed(
      type: 'PLAYLIST',
      playlistId: '',
      name: 'New playlist',
      artists: const [],
      thumbnails: const [],
    );
    var serverHasCreated = false;
    final serverCreated = PlaylistDetailed(
      type: 'PLAYLIST',
      playlistId: 'PL_new',
      name: 'Fresh Mix (Server)',
      artists: [ArtistBasic(name: 'You')],
      thumbnails: const [],
    );

    final repo = _FakeFeedRepository()
      ..handler = (browseId, _, _) {
        if (browseId == feMusicLikedPlaylists) {
          return LibraryPageResult(
            items: [createTile, if (serverHasCreated) serverCreated, existing],
          );
        }
        return LibraryPageResult(items: [existing]);
      };

    final container = ProviderContainer(
      overrides: [
        musicRepositoryProvider.overrideWithValue(repo),
        youtubeAccountProvider.overrideWith(() => _FakeYoutubeAccount(true)),
      ],
    );
    addTearDown(container.dispose);

    container.read(ytmLibraryFeedProvider);
    await Future<void>.delayed(Duration.zero);

    final notifier = container.read(ytmLibraryFeedProvider.notifier);
    await notifier.selectChip(
      LibraryFilterChip(
        title: 'Playlists',
        browseId: feMusicLikedPlaylists,
        isSelected: false,
      ),
    );

    notifier.insertCreatedPlaylist(
      playlistId: 'VLPL_new',
      title: 'Fresh Mix',
      authorName: 'Gabriele',
    );
    var items = container.read(ytmLibraryFeedProvider).items;
    expect(items, hasLength(3));
    expect(items[0], isA<YtmLibraryQuickActionItem>());
    expect((items[1] as PlaylistDetailed).playlistId, 'PL_new');
    expect((items[1] as PlaylistDetailed).name, 'Fresh Mix');
    expect(items[2], same(existing));

    // Stale backend refresh still keeps the newly created playlist visible.
    await notifier.refresh();
    items = container.read(ytmLibraryFeedProvider).items;
    expect(items, hasLength(3));
    expect((items[1] as PlaylistDetailed).playlistId, 'PL_new');

    // Rename updates the optimistic entry immediately.
    notifier.applyPlaylistRenamed('PL_new', 'Renamed Fresh Mix');
    expect(
      (container.read(ytmLibraryFeedProvider).items[1] as PlaylistDetailed)
          .name,
      'Renamed Fresh Mix',
    );

    // Once backend catches up, server item replaces the optimistic one cleanly.
    serverHasCreated = true;
    await notifier.refresh();
    items = container.read(ytmLibraryFeedProvider).items;
    expect(items, hasLength(3));
    expect(items[1], same(serverCreated));

    // Delete removes it immediately from state.
    notifier.applyPlaylistDeleted('PL_new');
    items = container.read(ytmLibraryFeedProvider).items;
    expect(items, hasLength(2));
    expect(items[1], same(existing));
  });

  test(
    'selectBrowseId switches to history and applyHistoryItemRemoved drops row',
    () async {
      final song1 = SongDetailed(
        type: 'SONG',
        videoId: 'vid11111111',
        name: 'First',
        artists: const [],
        thumbnails: const [],
        feedbackToken: 'tok_1',
      );
      final song2 = SongDetailed(
        type: 'SONG',
        videoId: 'vid22222222',
        name: 'Second',
        artists: const [],
        thumbnails: const [],
        feedbackToken: 'tok_2',
      );

      final repo = _FakeFeedRepository()
        ..handler = (browseId, _, _) {
          if (browseId == feMusicHistory) {
            return LibraryPageResult(items: [song1, song2]);
          }
          return LibraryPageResult(chips: landingChips, items: const []);
        };

      final container = ProviderContainer(
        overrides: [
          musicRepositoryProvider.overrideWithValue(repo),
          youtubeAccountProvider.overrideWith(() => _FakeYoutubeAccount(true)),
        ],
      );
      addTearDown(container.dispose);

      container.read(ytmLibraryFeedProvider);
      await Future<void>.delayed(Duration.zero);

      final notifier = container.read(ytmLibraryFeedProvider.notifier);
      await notifier.selectBrowseId(feMusicHistory);

      final afterSelect = container.read(ytmLibraryFeedProvider);
      expect(afterSelect.selectedBrowseId, feMusicHistory);
      expect(afterSelect.items, [song1, song2]);
      expect(afterSelect.chips.every((c) => !c.isSelected), isTrue);

      notifier.applyHistoryItemRemoved('tok_1');
      expect(container.read(ytmLibraryFeedProvider).items, [song2]);
    },
  );
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/library_repository_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../../domain/models/library_models.dart';

enum LibrarySortType {
  alphabetical,
  alphabeticalReverse,
  recentlyAdded,
  leastRecentlyAdded,
}

const _kSortTypeKey = 'librarySortType';

class LibrarySortTypeNotifier extends Notifier<LibrarySortType> {
  @override
  LibrarySortType build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final index =
        prefs.getInt(_kSortTypeKey) ?? LibrarySortType.recentlyAdded.index;
    if (index >= 0 && index < LibrarySortType.values.length) {
      return LibrarySortType.values[index];
    }
    return LibrarySortType.recentlyAdded;
  }

  void update(LibrarySortType value) {
    state = value;
    ref.read(sharedPreferencesProvider).setInt(_kSortTypeKey, value.index);
  }
}

final librarySortTypeProvider =
    NotifierProvider<LibrarySortTypeNotifier, LibrarySortType>(
      LibrarySortTypeNotifier.new,
    );

final likedSongsProvider = StreamProvider<List<LikedSongModel>>((ref) {
  final repo = ref.watch(libraryRepositoryProvider);
  return repo.watchAllLikedSongs();
});

final sortedLikedSongsProvider = Provider<AsyncValue<List<LikedSongModel>>>((
  ref,
) {
  final songsAsync = ref.watch(likedSongsProvider);
  final sortType = ref.watch(librarySortTypeProvider);

  return songsAsync.whenData((songs) {
    final list = List<LikedSongModel>.from(songs);

    switch (sortType) {
      case LibrarySortType.alphabetical:
        list.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
      case LibrarySortType.alphabeticalReverse:
        list.sort(
          (a, b) => b.title.toLowerCase().compareTo(a.title.toLowerCase()),
        );
      case LibrarySortType.recentlyAdded:
        list.sort((a, b) => b.addedAt.compareTo(a.addedAt));
      case LibrarySortType.leastRecentlyAdded:
        list.sort((a, b) => a.addedAt.compareTo(b.addedAt));
    }
    return list;
  });
});

final followedArtistsProvider = StreamProvider<List<FollowedArtistModel>>((
  ref,
) {
  final repo = ref.watch(libraryRepositoryProvider);
  return repo.watchAllFollowedArtists();
});

final sortedFollowedArtistsProvider =
    Provider<AsyncValue<List<FollowedArtistModel>>>((ref) {
      final artistsAsync = ref.watch(followedArtistsProvider);
      final sortType = ref.watch(librarySortTypeProvider);

      return artistsAsync.whenData((artists) {
        final list = List<FollowedArtistModel>.from(artists);

        switch (sortType) {
          case LibrarySortType.alphabetical:
            list.sort(
              (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
            );
          case LibrarySortType.alphabeticalReverse:
            list.sort(
              (a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()),
            );
          case LibrarySortType.recentlyAdded:
            list.sort((a, b) => b.addedAt.compareTo(a.addedAt));
          case LibrarySortType.leastRecentlyAdded:
            list.sort((a, b) => a.addedAt.compareTo(b.addedAt));
        }
        return list;
      });
    });

final playlistsProvider = StreamProvider<List<LocalPlaylistModel>>((ref) {
  final repo = ref.watch(libraryRepositoryProvider);
  return repo.watchAllPlaylists();
});

final sortedPlaylistsProvider = Provider<AsyncValue<List<LocalPlaylistModel>>>((
  ref,
) {
  final playlistsAsync = ref.watch(playlistsProvider);
  final sortType = ref.watch(librarySortTypeProvider);

  return playlistsAsync.whenData((playlists) {
    final list = List<LocalPlaylistModel>.from(playlists);

    switch (sortType) {
      case LibrarySortType.alphabetical:
        list.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
      case LibrarySortType.alphabeticalReverse:
        list.sort(
          (a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()),
        );
      case LibrarySortType.recentlyAdded:
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case LibrarySortType.leastRecentlyAdded:
        list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    }
    return list;
  });
});

final playlistEntriesProvider =
    StreamProvider.family<List<PlaylistEntryModel>, int>((ref, playlistId) {
      final repo = ref.watch(libraryRepositoryProvider);
      return repo.watchPlaylistEntries(playlistId);
    });

const int kHistoryPageSize = 50;

class HistoryPageLimitNotifier extends Notifier<int> {
  @override
  int build() {
    ref.watch(librarySortTypeProvider);
    return kHistoryPageSize;
  }

  void loadMore() => state = state + kHistoryPageSize;

  void reset() => state = kHistoryPageSize;
}

final historyPageLimitProvider =
    NotifierProvider<HistoryPageLimitNotifier, int>(
      HistoryPageLimitNotifier.new,
    );

final historyTotalCountProvider = StreamProvider<int>((ref) {
  final repo = ref.watch(libraryRepositoryProvider);
  return repo.watchHistoryCount();
});

final libraryHistoryProvider = StreamProvider<List<HistoryModel>>((ref) {
  final repo = ref.watch(libraryRepositoryProvider);
  final sortType = ref.watch(librarySortTypeProvider);
  final limit = ref.watch(historyPageLimitProvider);

  final sortOrder = switch (sortType) {
    LibrarySortType.recentlyAdded => HistorySortOrder.newestFirst,
    LibrarySortType.leastRecentlyAdded => HistorySortOrder.oldestFirst,
    LibrarySortType.alphabetical => HistorySortOrder.titleAsc,
    LibrarySortType.alphabeticalReverse => HistorySortOrder.titleDesc,
  };
  return repo.watchHistory(limit: limit, sort: sortOrder);
});

final sortedHistoryProvider = Provider<AsyncValue<List<HistoryModel>>>((ref) {
  return ref.watch(libraryHistoryProvider);
});

final likedAlbumsProvider = StreamProvider<List<LikedAlbumModel>>((ref) {
  final repo = ref.watch(libraryRepositoryProvider);
  return repo.watchAllLikedAlbums();
});

final sortedLikedAlbumsProvider = Provider<AsyncValue<List<LikedAlbumModel>>>((
  ref,
) {
  final albumsAsync = ref.watch(likedAlbumsProvider);
  final sortType = ref.watch(librarySortTypeProvider);

  return albumsAsync.whenData((albums) {
    final list = List<LikedAlbumModel>.from(albums);

    switch (sortType) {
      case LibrarySortType.alphabetical:
        list.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
      case LibrarySortType.alphabeticalReverse:
        list.sort(
          (a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()),
        );
      case LibrarySortType.recentlyAdded:
        list.sort((a, b) => b.addedAt.compareTo(a.addedAt));
      case LibrarySortType.leastRecentlyAdded:
        list.sort((a, b) => a.addedAt.compareTo(b.addedAt));
    }
    return list;
  });
});

final likedPlaylistsProvider = StreamProvider<List<LikedPlaylistModel>>((ref) {
  final repo = ref.watch(libraryRepositoryProvider);
  return repo.watchAllLikedPlaylists();
});

final sortedLikedPlaylistsProvider =
    Provider<AsyncValue<List<LikedPlaylistModel>>>((ref) {
      final playlistsAsync = ref.watch(likedPlaylistsProvider);
      final sortType = ref.watch(librarySortTypeProvider);

      return playlistsAsync.whenData((playlists) {
        final list = List<LikedPlaylistModel>.from(playlists);

        switch (sortType) {
          case LibrarySortType.alphabetical:
            list.sort(
              (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
            );
          case LibrarySortType.alphabeticalReverse:
            list.sort(
              (a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()),
            );
          case LibrarySortType.recentlyAdded:
            list.sort((a, b) => b.addedAt.compareTo(a.addedAt));
          case LibrarySortType.leastRecentlyAdded:
            list.sort((a, b) => a.addedAt.compareTo(b.addedAt));
        }
        return list;
      });
    });

final likedPodcastsProvider = StreamProvider<List<LikedPodcastModel>>((ref) {
  final repo = ref.watch(libraryRepositoryProvider);
  return repo.watchAllLikedPodcasts();
});

final sortedLikedPodcastsProvider =
    Provider<AsyncValue<List<LikedPodcastModel>>>((ref) {
      final podcastsAsync = ref.watch(likedPodcastsProvider);
      final sortType = ref.watch(librarySortTypeProvider);

      return podcastsAsync.whenData((podcasts) {
        final list = List<LikedPodcastModel>.from(podcasts);

        switch (sortType) {
          case LibrarySortType.alphabetical:
            list.sort(
              (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
            );
          case LibrarySortType.alphabeticalReverse:
            list.sort(
              (a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()),
            );
          case LibrarySortType.recentlyAdded:
            list.sort((a, b) => b.addedAt.compareTo(a.addedAt));
          case LibrarySortType.leastRecentlyAdded:
            list.sort((a, b) => a.addedAt.compareTo(b.addedAt));
        }
        return list;
      });
    });

enum LibrarySource { local, ytMusic, downloads }

LibrarySource? librarySourceFromQuery(String? value) => switch (value) {
  'local' => LibrarySource.local,
  'ytmusic' => LibrarySource.ytMusic,
  'downloads' => LibrarySource.downloads,
  _ => null,
};

class LibrarySourceNotifier extends Notifier<LibrarySource> {
  @override
  LibrarySource build() => LibrarySource.local;

  void update(LibrarySource value) {
    if (state != value) {
      state = value;
    }
  }
}

final librarySourceProvider =
    NotifierProvider<LibrarySourceNotifier, LibrarySource>(
      LibrarySourceNotifier.new,
    );

enum LibraryTab {
  favorites,
  artists,
  playlists,
  albums,
  podcasts,
  history,
  mixes;

  /// Always-visible Library chrome tabs.
  static const List<LibraryTab> primaryTabs = [
    favorites,
    artists,
    playlists,
    albums,
  ];

  /// Tabs reachable via the overflow ("More" / "Altro") menu.
  static const List<LibraryTab> overflowTabs = [podcasts, history, mixes];

  bool get isPrimary => primaryTabs.contains(this);

  bool get isOverflow => overflowTabs.contains(this);

  /// Tabs that support list/grid view switching in [LibraryHeaderControls].
  bool get supportsListGridView => switch (this) {
    artists || playlists || albums || podcasts || mixes => true,
    _ => false,
  };

  bool get showsHeaderControls => true;

  bool get showsClearHistory => this == history;
}

class HistorySelectionState {
  final bool isSelecting;
  final Set<String> selectedIds;

  const HistorySelectionState({
    this.isSelecting = false,
    this.selectedIds = const <String>{},
  });
}

class HistorySelectionNotifier extends Notifier<HistorySelectionState> {
  @override
  HistorySelectionState build() => const HistorySelectionState();

  void enterSelection([String? initialVideoId]) {
    state = HistorySelectionState(
      isSelecting: true,
      selectedIds: initialVideoId != null ? {initialVideoId} : const <String>{},
    );
  }

  void exitSelection() {
    if (!state.isSelecting && state.selectedIds.isEmpty) return;
    state = const HistorySelectionState();
  }

  void toggle(String videoId) {
    if (!state.isSelecting) return;
    final next = Set<String>.from(state.selectedIds);
    if (!next.remove(videoId)) {
      next.add(videoId);
    }
    state = HistorySelectionState(
      isSelecting: true,
      selectedIds: Set<String>.unmodifiable(next),
    );
  }

  void selectAll(Iterable<String> videoIds) {
    if (!state.isSelecting) return;
    state = HistorySelectionState(
      isSelecting: true,
      selectedIds: Set<String>.unmodifiable(videoIds),
    );
  }

  void clearSelection() {
    if (!state.isSelecting) return;
    state = const HistorySelectionState(isSelecting: true);
  }
}

final historySelectionProvider =
    NotifierProvider<HistorySelectionNotifier, HistorySelectionState>(
      HistorySelectionNotifier.new,
    );

class LibraryActiveTabNotifier extends Notifier<LibraryTab> {
  @override
  LibraryTab build() => LibraryTab.favorites;

  /// Selects [value] and switches [librarySourceProvider] back to
  /// [LibrarySource.local] so Home "See all" shortcuts always reveal the tab.
  void update(LibraryTab value) {
    if (state == LibraryTab.history && value != LibraryTab.history) {
      ref.read(historySelectionProvider.notifier).exitSelection();
    }
    ref.read(librarySourceProvider.notifier).update(LibrarySource.local);
    state = value;
  }
}

final libraryActiveTabProvider =
    NotifierProvider<LibraryActiveTabNotifier, LibraryTab>(
      LibraryActiveTabNotifier.new,
    );

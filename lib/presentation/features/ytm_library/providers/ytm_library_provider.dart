import 'dart:async';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/ytm_ids.dart';
import '../../../providers/music_repository_provider.dart';
import '../../../providers/youtube_account_provider.dart';

/// Action represented by one of YouTube Music's own "create" tiles.
enum YtmLibraryQuickAction { createPlaylist }

/// Local stand-in for a library grid tile that opens a UI action instead of
/// navigating to an entity (for example "New playlist").
class YtmLibraryQuickActionItem {
  final YtmLibraryQuickAction action;

  const YtmLibraryQuickActionItem(this.action);
}

/// Immutable view state for the remote YouTube Music library section.
class YtmLibraryFeedState {
  final String selectedBrowseId;
  final String? selectedParams;
  final List<LibraryFilterChip> chips;
  final List<LibrarySortOption> sortOptions;
  final List<Object> items;
  final String? continuation;
  final bool isLoading;
  final bool isLoadingMore;
  final Object? error;
  final String searchQuery;

  const YtmLibraryFeedState({
    this.selectedBrowseId = feMusicLibraryLanding,
    this.selectedParams,
    this.chips = const [],
    this.sortOptions = const [],
    this.items = const [],
    this.continuation,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
    this.searchQuery = '',
  });

  List<Object> get filteredItems {
    final q = searchQuery.trim().toLowerCase();
    if (q.isEmpty) return items;
    return items
        .where((item) => _matchesQuery(item, q))
        .toList(growable: false);
  }

  YtmLibraryFeedState copyWith({
    String? selectedBrowseId,
    Object? selectedParams = _sentinel,
    List<LibraryFilterChip>? chips,
    List<LibrarySortOption>? sortOptions,
    List<Object>? items,
    Object? continuation = _sentinel,
    bool? isLoading,
    bool? isLoadingMore,
    Object? error = _sentinel,
    String? searchQuery,
  }) {
    return YtmLibraryFeedState(
      selectedBrowseId: selectedBrowseId ?? this.selectedBrowseId,
      selectedParams: identical(selectedParams, _sentinel)
          ? this.selectedParams
          : selectedParams as String?,
      chips: chips ?? this.chips,
      sortOptions: sortOptions ?? this.sortOptions,
      items: items ?? this.items,
      continuation: identical(continuation, _sentinel)
          ? this.continuation
          : continuation as String?,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: identical(error, _sentinel) ? this.error : error,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

const Object _sentinel = Object();

bool _matchesQuery(Object item, String query) {
  return switch (item) {
    SongDetailed s =>
      s.name.toLowerCase().contains(query) ||
          s.artists.any((a) => a.name.toLowerCase().contains(query)) ||
          (s.album?.name.toLowerCase().contains(query) ?? false),
    VideoDetailed v =>
      v.name.toLowerCase().contains(query) ||
          v.artists.any((a) => a.name.toLowerCase().contains(query)),
    PlaylistDetailed p =>
      p.name.toLowerCase().contains(query) ||
          p.artists.any((a) => a.name.toLowerCase().contains(query)),
    AlbumDetailed a =>
      a.name.toLowerCase().contains(query) ||
          a.artists.any((ar) => ar.name.toLowerCase().contains(query)),
    ArtistDetailed ar => ar.name.toLowerCase().contains(query),
    PodcastDetailed pod =>
      pod.name.toLowerCase().contains(query) ||
          (pod.author?.toLowerCase().contains(query) ?? false),
    EpisodeDetailed ep =>
      ep.name.toLowerCase().contains(query) ||
          (ep.podcastName?.toLowerCase().contains(query) ?? false),
    _ => true,
  };
}

/// Replaces YouTube Music's action tiles (empty playlist ids) with local
/// quick actions, and drops the ones Sonora cannot run yet.
List<Object> _withQuickActions(List<Object> items, String browseId) {
  final mapped = <Object>[];
  var addedCreatePlaylist = false;
  for (final item in items) {
    if (item is PlaylistDetailed && item.playlistId.isEmpty) {
      if (browseId == feMusicLikedPlaylists && !addedCreatePlaylist) {
        mapped.add(
          const YtmLibraryQuickActionItem(YtmLibraryQuickAction.createPlaylist),
        );
        addedCreatePlaylist = true;
      }
      // The podcasts grid carries an "add podcast by URL" tile. Sonora has no
      // add-by-URL flow, so skip it rather than render a dead row.
      continue;
    }
    mapped.add(item);
  }
  return mapped;
}

class YtmLibraryFeedNotifier extends Notifier<YtmLibraryFeedState> {
  static const _recentCreateTtl = Duration(seconds: 60);

  int _loadVersion = 0;
  int? _lastSessionGeneration;
  final Map<String, ({PlaylistDetailed playlist, DateTime createdAt})>
  _recentlyCreated = {};

  @override
  YtmLibraryFeedState build() {
    final account = ref.watch(
      youtubeAccountProvider.select((s) => (s.signedIn, s.sessionGeneration)),
    );
    _loadVersion++;
    if (!account.$1) {
      _recentlyCreated.clear();
      _lastSessionGeneration = account.$2;
      return const YtmLibraryFeedState();
    }
    if (_lastSessionGeneration != account.$2) {
      _recentlyCreated.clear();
    }
    final previous = _lastSessionGeneration == account.$2 ? stateOrNull : null;
    _lastSessionGeneration = account.$2;
    final browseId = previous?.selectedBrowseId ?? feMusicLibraryLanding;
    final params = previous?.selectedParams;
    final version = _loadVersion;
    Future.microtask(() {
      if (version == _loadVersion) {
        unawaited(
          _fetchPage(
            browseId: browseId,
            params: params,
            preserveHeader: previous != null && previous.chips.isNotEmpty,
          ),
        );
      }
    });
    return YtmLibraryFeedState(
      selectedBrowseId: browseId,
      selectedParams: params,
      chips: previous?.chips ?? const [],
      sortOptions: previous?.sortOptions ?? const [],
      items: previous?.items ?? const [],
      isLoading: true,
    );
  }

  Future<void> _fetchPage({
    required String browseId,
    String? params,
    String? continuation,
    bool preserveHeader = false,
  }) async {
    final version = ++_loadVersion;
    state = state.copyWith(
      selectedBrowseId: browseId,
      selectedParams: params,
      isLoading: true,
      isLoadingMore: false,
      error: null,
    );

    try {
      final res = await ref
          .read(musicRepositoryProvider)
          .getLibraryPage(
            browseId: browseId,
            params: params,
            continuation: continuation,
          );
      if (version != _loadVersion) return;
      final resolvedChips = _resolveChips(
        incoming: res.chips,
        existing: state.chips,
        browseId: browseId,
        params: params,
        preserveHeader: preserveHeader,
      );
      state = state.copyWith(
        selectedBrowseId: browseId,
        selectedParams: params,
        chips: resolvedChips,
        sortOptions: preserveHeader && res.sortOptions.isEmpty
            ? state.sortOptions
            : res.sortOptions,
        items: _mergeRecentlyCreated(
          _withQuickActions(res.items, browseId),
          browseId,
        ),
        continuation: res.continuation,
        isLoading: false,
        error: null,
      );
    } catch (e, st) {
      debugPrint('YtmLibraryFeedNotifier._fetchPage failed: $e\n$st');
      if (version != _loadVersion) return;
      state = state.copyWith(isLoading: false, error: e);
    }
  }

  List<LibraryFilterChip> _resolveChips({
    required List<LibraryFilterChip> incoming,
    required List<LibraryFilterChip> existing,
    required String browseId,
    String? params,
    required bool preserveHeader,
  }) {
    if (browseId == feMusicLibraryLanding) {
      if (incoming.isNotEmpty && incoming.length >= existing.length) {
        return incoming;
      }
      if (preserveHeader && existing.isNotEmpty) {
        return _markSelectedChip(existing, browseId: null, params: null);
      }
      return incoming;
    }

    if (existing.isNotEmpty && existing.length > incoming.length) {
      return _markSelectedChip(existing, browseId: browseId, params: params);
    }
    if (preserveHeader && incoming.isEmpty && existing.isNotEmpty) {
      return _markSelectedChip(existing, browseId: browseId, params: params);
    }
    return incoming;
  }

  List<LibraryFilterChip> _markSelectedChip(
    List<LibraryFilterChip> chips, {
    required String? browseId,
    required String? params,
  }) {
    return chips
        .map(
          (c) => LibraryFilterChip(
            title: c.title,
            browseId: c.browseId,
            params: c.params,
            isSelected:
                browseId != null &&
                c.browseId == browseId &&
                c.params == params,
          ),
        )
        .toList(growable: false);
  }

  Future<void> refresh() async {
    if (!ref.read(youtubeAccountProvider).signedIn) return;
    await _fetchPage(
      browseId: state.selectedBrowseId,
      params: state.selectedParams,
      preserveHeader: state.chips.isNotEmpty,
    );
  }

  Future<void> selectChip(LibraryFilterChip chip) async {
    if (!ref.read(youtubeAccountProvider).signedIn) return;
    if (chip.isSelected) {
      await selectLanding();
      return;
    }
    final targetBrowseId = chip.browseId.isNotEmpty
        ? chip.browseId
        : feMusicLibraryLanding;
    state = state.copyWith(
      chips: _markSelectedChip(
        state.chips,
        browseId: targetBrowseId,
        params: chip.params,
      ),
    );
    await _fetchPage(
      browseId: targetBrowseId,
      params: chip.params,
      preserveHeader: true,
    );
  }

  Future<void> selectLanding() async {
    if (!ref.read(youtubeAccountProvider).signedIn) return;
    state = state.copyWith(
      chips: _markSelectedChip(state.chips, browseId: null, params: null),
    );
    await _fetchPage(browseId: feMusicLibraryLanding, preserveHeader: true);
  }

  /// Switches the feed to a specific library [browseId] (such as [feMusicHistory])
  /// without requiring a matching filter chip from the landing response.
  Future<void> selectBrowseId(String browseId) async {
    if (!ref.read(youtubeAccountProvider).signedIn) return;
    if (state.selectedBrowseId == browseId &&
        state.selectedParams == null &&
        state.error == null &&
        state.items.isNotEmpty &&
        !state.isLoading) {
      return;
    }
    state = state.copyWith(
      chips: _markSelectedChip(state.chips, browseId: browseId, params: null),
    );
    await _fetchPage(browseId: browseId, preserveHeader: true);
  }

  Future<void> selectSort(LibrarySortOption option) async {
    if (!ref.read(youtubeAccountProvider).signedIn) return;
    if (option.continuation.isEmpty) return;

    final updatedOptions = state.sortOptions
        .map(
          (o) => LibrarySortOption(
            title: o.title,
            continuation: o.continuation,
            isSelected: o.continuation == option.continuation,
          ),
        )
        .toList(growable: false);

    final version = ++_loadVersion;
    state = state.copyWith(
      sortOptions: updatedOptions,
      isLoading: true,
      isLoadingMore: false,
      error: null,
    );

    try {
      final res = await ref
          .read(musicRepositoryProvider)
          .getLibraryPage(
            browseId: state.selectedBrowseId,
            params: state.selectedParams,
            continuation: option.continuation,
          );
      if (version != _loadVersion) return;
      state = state.copyWith(
        chips: res.chips.isNotEmpty ? res.chips : state.chips,
        sortOptions: res.sortOptions.isNotEmpty
            ? res.sortOptions
            : updatedOptions,
        items: _mergeRecentlyCreated(
          _withQuickActions(res.items, state.selectedBrowseId),
          state.selectedBrowseId,
        ),
        continuation: res.continuation,
        isLoading: false,
        error: null,
      );
    } catch (e, st) {
      debugPrint('YtmLibraryFeedNotifier.selectSort failed: $e\n$st');
      if (version != _loadVersion) return;
      state = state.copyWith(isLoading: false, error: e);
    }
  }

  Future<void> loadMore() async {
    final token = state.continuation;
    if (token == null ||
        token.isEmpty ||
        state.isLoading ||
        state.isLoadingMore ||
        !ref.read(youtubeAccountProvider).signedIn) {
      return;
    }

    final version = _loadVersion;
    state = state.copyWith(isLoadingMore: true);
    try {
      final res = await ref
          .read(musicRepositoryProvider)
          .getLibraryPage(
            browseId: state.selectedBrowseId,
            params: state.selectedParams,
            continuation: token,
          );
      if (version != _loadVersion) return;
      final mapped = _withQuickActions(res.items, state.selectedBrowseId);
      final existingPlaylistIds = <String>{
        for (final item in state.items)
          if (item is PlaylistDetailed) normalizeYtmPlaylistId(item.playlistId),
      };
      final alreadyHasQuickAction = state.items.any(
        (item) => item is YtmLibraryQuickActionItem,
      );
      final appended = <Object>[];
      for (final item in mapped) {
        if (alreadyHasQuickAction && item is YtmLibraryQuickActionItem) {
          continue;
        }
        if (item is PlaylistDetailed) {
          final cleanId = normalizeYtmPlaylistId(item.playlistId);
          _recentlyCreated.remove(cleanId);
          if (existingPlaylistIds.contains(cleanId)) continue;
        }
        appended.add(item);
      }
      state = state.copyWith(
        items: [...state.items, ...appended],
        continuation: res.continuation,
        isLoadingMore: false,
      );
    } catch (e, st) {
      debugPrint('YtmLibraryFeedNotifier.loadMore failed: $e\n$st');
      if (version != _loadVersion) return;
      state = state.copyWith(isLoadingMore: false);
    }
  }

  void setSearchQuery(String query) {
    if (state.searchQuery == query) return;
    state = state.copyWith(searchQuery: query);
  }

  /// Optimistically inserts a newly created playlist so it is immediately
  /// visible while YouTube Music's browse index catches up.
  void insertCreatedPlaylist({
    required String playlistId,
    required String title,
    String? authorName,
  }) {
    final cleanId = normalizeYtmPlaylistId(playlistId);
    final trimmed = title.trim();
    if (cleanId.isEmpty || trimmed.isEmpty) return;

    final author = authorName?.trim() ?? '';
    final created = PlaylistDetailed(
      type: 'PLAYLIST',
      playlistId: cleanId,
      name: trimmed,
      artists: author.isNotEmpty ? [ArtistBasic(name: author)] : const [],
      thumbnails: const [],
    );
    _recentlyCreated[cleanId] = (playlist: created, createdAt: DateTime.now());
    state = state.copyWith(
      items: _mergeRecentlyCreated(state.items, state.selectedBrowseId),
    );
  }

  /// Optimistically updates a renamed playlist in the current feed.
  void applyPlaylistRenamed(String playlistId, String title) {
    final cleanId = normalizeYtmPlaylistId(playlistId);
    final trimmed = title.trim();
    if (cleanId.isEmpty || trimmed.isEmpty) return;

    final recent = _recentlyCreated[cleanId];
    if (recent != null) {
      _recentlyCreated[cleanId] = (
        playlist: _copyPlaylistWithName(recent.playlist, trimmed),
        createdAt: recent.createdAt,
      );
    }

    var changed = false;
    final updated = <Object>[];
    for (final item in state.items) {
      if (item is PlaylistDetailed &&
          normalizeYtmPlaylistId(item.playlistId) == cleanId) {
        changed = true;
        updated.add(_copyPlaylistWithName(item, trimmed));
      } else {
        updated.add(item);
      }
    }
    if (changed) {
      state = state.copyWith(items: updated);
    }
  }

  PlaylistDetailed _copyPlaylistWithName(
    PlaylistDetailed playlist,
    String name,
  ) {
    return PlaylistDetailed(
      type: playlist.type,
      playlistId: playlist.playlistId,
      name: name,
      artists: playlist.artists,
      thumbnails: playlist.thumbnails,
      isExplicit: playlist.isExplicit,
    );
  }

  /// Optimistically removes a deleted playlist from the current feed.
  void applyPlaylistDeleted(String playlistId) {
    final cleanId = normalizeYtmPlaylistId(playlistId);
    if (cleanId.isEmpty) return;
    _recentlyCreated.remove(cleanId);
    final filtered = state.items
        .where(
          (item) =>
              item is! PlaylistDetailed ||
              normalizeYtmPlaylistId(item.playlistId) != cleanId,
        )
        .toList(growable: false);
    if (filtered.length != state.items.length) {
      state = state.copyWith(items: filtered);
    }
  }

  /// Optimistically removes a history item identified by [feedbackToken].
  void applyHistoryItemRemoved(String feedbackToken) {
    final trimmed = feedbackToken.trim();
    if (trimmed.isEmpty) return;
    final filtered = state.items
        .where((item) => item is! SongDetailed || item.feedbackToken != trimmed)
        .toList(growable: false);
    if (filtered.length != state.items.length) {
      state = state.copyWith(items: filtered);
    }
  }

  List<Object> _mergeRecentlyCreated(List<Object> items, String browseId) {
    final now = DateTime.now();
    _recentlyCreated.removeWhere(
      (_, entry) => now.difference(entry.createdAt) > _recentCreateTtl,
    );

    final presentIds = <String>{};
    for (final item in items) {
      if (item is PlaylistDetailed) {
        final cleanId = normalizeYtmPlaylistId(item.playlistId);
        presentIds.add(cleanId);
        _recentlyCreated.remove(cleanId);
      }
    }

    if ((browseId != feMusicLikedPlaylists &&
            browseId != feMusicLibraryLanding) ||
        _recentlyCreated.isEmpty) {
      return items;
    }

    final pending =
        _recentlyCreated.entries
            .where((e) => !presentIds.contains(e.key))
            .toList()
          ..sort((a, b) => b.value.createdAt.compareTo(a.value.createdAt));
    if (pending.isEmpty) return items;

    var insertAt = 0;
    while (insertAt < items.length &&
        items[insertAt] is YtmLibraryQuickActionItem) {
      insertAt++;
    }

    return <Object>[
      ...items.sublist(0, insertAt),
      for (final entry in pending) entry.value.playlist,
      ...items.sublist(insertAt),
    ];
  }
}

final ytmLibraryFeedProvider =
    NotifierProvider<YtmLibraryFeedNotifier, YtmLibraryFeedState>(
      YtmLibraryFeedNotifier.new,
    );

import 'dart:async';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/music_repository_provider.dart';
import '../../../providers/youtube_account_provider.dart';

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

class YtmLibraryFeedNotifier extends Notifier<YtmLibraryFeedState> {
  int _loadVersion = 0;
  int? _lastSessionGeneration;

  @override
  YtmLibraryFeedState build() {
    final account = ref.watch(
      youtubeAccountProvider.select((s) => (s.signedIn, s.sessionGeneration)),
    );
    _loadVersion++;
    if (!account.$1) {
      _lastSessionGeneration = account.$2;
      return const YtmLibraryFeedState();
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
        items: res.items,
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
        items: res.items,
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
      state = state.copyWith(
        items: [...state.items, ...res.items],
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
}

final ytmLibraryFeedProvider =
    NotifierProvider<YtmLibraryFeedNotifier, YtmLibraryFeedState>(
      YtmLibraryFeedNotifier.new,
    );

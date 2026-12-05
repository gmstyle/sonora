import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/artists_utils.dart';
import 'get_playlist_suggestions_use_case_provider.dart';
import 'library_notifier.dart';
import 'ytm_library_notifier.dart';

/// Stable family key identifying which playlist owns a suggestions list.
sealed class PlaylistSuggestionsKey {
  const PlaylistSuggestionsKey();
}

final class YtmPlaylistSuggestionsKey extends PlaylistSuggestionsKey {
  final String playlistId;

  YtmPlaylistSuggestionsKey(String playlistId)
    : playlistId = normalizeYtmPlaylistId(playlistId);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is YtmPlaylistSuggestionsKey && other.playlistId == playlistId);

  @override
  int get hashCode => Object.hash('ytm', playlistId);
}

final class LocalPlaylistSuggestionsKey extends PlaylistSuggestionsKey {
  final int playlistId;

  const LocalPlaylistSuggestionsKey(this.playlistId);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalPlaylistSuggestionsKey && other.playlistId == playlistId);

  @override
  int get hashCode => Object.hash('local', playlistId);
}

class PlaylistSuggestionsState {
  final List<VideoDetailed> tracks;
  final String? continuation;
  final bool isLoading;
  final bool isRefreshing;
  final bool initialized;
  final Set<String> addingVideoIds;

  const PlaylistSuggestionsState({
    this.tracks = const [],
    this.continuation,
    this.isLoading = false,
    this.isRefreshing = false,
    this.initialized = false,
    this.addingVideoIds = const {},
  });

  static const _sentinel = Object();

  PlaylistSuggestionsState copyWith({
    List<VideoDetailed>? tracks,
    Object? continuation = _sentinel,
    bool? isLoading,
    bool? isRefreshing,
    bool? initialized,
    Set<String>? addingVideoIds,
  }) {
    return PlaylistSuggestionsState(
      tracks: tracks ?? this.tracks,
      continuation: identical(continuation, _sentinel)
          ? this.continuation
          : continuation as String?,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      initialized: initialized ?? this.initialized,
      addingVideoIds: addingVideoIds ?? this.addingVideoIds,
    );
  }
}

class PlaylistSuggestionsNotifier extends Notifier<PlaylistSuggestionsState> {
  PlaylistSuggestionsNotifier(this.key);

  final PlaylistSuggestionsKey key;
  int _refreshCount = 0;
  int _requestVersion = 0;

  @override
  PlaylistSuggestionsState build() => const PlaylistSuggestionsState();

  /// Loads the initial batch once per provider lifetime.
  Future<void> ensureLoaded({
    required String playlistName,
    required Set<String> existingVideoIds,
    String? initialContinuation,
    required bool isOffline,
  }) async {
    if (state.initialized || state.isLoading) return;
    await _fetch(
      playlistName: playlistName,
      existingVideoIds: existingVideoIds,
      continuation: initialContinuation,
      isOffline: isOffline,
      isRefresh: false,
    );
  }

  /// Fetches a refreshed batch while keeping current suggestions visible.
  Future<void> refresh({
    required String playlistName,
    required Set<String> existingVideoIds,
    required bool isOffline,
  }) async {
    if (state.isLoading || state.isRefreshing) return;
    _refreshCount++;
    await _fetch(
      playlistName: playlistName,
      existingVideoIds: existingVideoIds,
      continuation: state.continuation,
      isOffline: isOffline,
      isRefresh: true,
    );
  }

  Future<void> _fetch({
    required String playlistName,
    required Set<String> existingVideoIds,
    required String? continuation,
    required bool isOffline,
    required bool isRefresh,
  }) async {
    final version = ++_requestVersion;
    final exclude = isRefresh
        ? {for (final t in state.tracks) t.videoId}
        : const <String>{};

    state = state.copyWith(isLoading: !isRefresh, isRefreshing: isRefresh);

    final useCase = ref.read(getPlaylistSuggestionsUseCaseProvider);
    try {
      switch (key) {
        case YtmPlaylistSuggestionsKey(:final playlistId):
          final batch = await useCase.forYtmPlaylist(
            playlistId: playlistId,
            playlistName: playlistName,
            existingVideoIds: existingVideoIds,
            continuation: continuation,
            excludeVideoIds: exclude,
            refreshCount: _refreshCount,
          );
          if (!ref.mounted || version != _requestVersion) return;
          state = state.copyWith(
            tracks: batch.tracks,
            continuation: batch.continuation,
            isLoading: false,
            isRefreshing: false,
            initialized: true,
          );
        case LocalPlaylistSuggestionsKey():
          final tracks = await useCase.forLocalPlaylist(
            playlistName: playlistName,
            existingVideoIds: existingVideoIds,
            isOffline: isOffline,
            excludeVideoIds: exclude,
            refreshCount: _refreshCount,
          );
          if (!ref.mounted || version != _requestVersion) return;
          state = state.copyWith(
            tracks: tracks,
            continuation: null,
            isLoading: false,
            isRefreshing: false,
            initialized: true,
          );
      }
    } catch (e, st) {
      debugPrint('PlaylistSuggestionsNotifier._fetch failed: $e\n$st');
      if (!ref.mounted || version != _requestVersion) return;
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        initialized: true,
      );
    }
  }

  /// Adds [track] to the target playlist and removes it from suggestions on
  /// success. Returns `true` if added.
  Future<bool> addTrack({
    required VideoDetailed track,
    VoidCallback? onLocalUpdated,
  }) async {
    final videoId = track.videoId;
    if (videoId.isEmpty || state.addingVideoIds.contains(videoId)) {
      return false;
    }

    state = state.copyWith(addingVideoIds: {...state.addingVideoIds, videoId});

    var ok = false;
    try {
      switch (key) {
        case YtmPlaylistSuggestionsKey(:final playlistId):
          ok = await ref
              .read(ytmLibraryActionsProvider.notifier)
              .addVideosToPlaylist(playlistId, [videoId]);
        case LocalPlaylistSuggestionsKey(:final playlistId):
          await ref
              .read(libraryNotifierProvider.notifier)
              .addEntryToPlaylist(
                playlistId,
                videoId,
                title: track.name,
                artist: displayArtists(track.artists),
                artistsJson: encodeArtistsJson(track.artists),
                thumbnailUrl: track.thumbnails.isNotEmpty
                    ? track.thumbnails.last.url
                    : null,
                duration: track.duration,
                isVideo: track.type == 'VIDEO',
                isExplicit: track.isExplicit,
              );
          onLocalUpdated?.call();
          ok = true;
      }
    } catch (e, st) {
      debugPrint('PlaylistSuggestionsNotifier.addTrack failed: $e\n$st');
      ok = false;
    }

    if (!ref.mounted) return ok;
    final nextAdding = {...state.addingVideoIds}..remove(videoId);
    final nextTracks = ok
        ? state.tracks.where((t) => t.videoId != videoId).toList()
        : state.tracks;
    state = state.copyWith(tracks: nextTracks, addingVideoIds: nextAdding);
    return ok;
  }
}

final playlistSuggestionsProvider = NotifierProvider.autoDispose
    .family<
      PlaylistSuggestionsNotifier,
      PlaylistSuggestionsState,
      PlaylistSuggestionsKey
    >(PlaylistSuggestionsNotifier.new);

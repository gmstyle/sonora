import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/playlist/providers/playlist_provider.dart';
import '../features/ytm_library/providers/ytm_library_provider.dart';
import '../shared/widgets/context_menu/song_full_provider.dart';
import 'connectivity_provider.dart';
import 'music_repository_provider.dart';
import 'youtube_account_provider.dart';

String normalizeYtmPlaylistId(String id) {
  if (id.startsWith('VL')) return id.substring(2);
  if (id.startsWith('MPSP')) return id.substring(4);
  return id;
}

String normalizeYtmChannelId(String channelId) {
  if (channelId.startsWith('MPLA')) return channelId.substring(4);
  return channelId;
}

/// Session-scoped optimistic state and in-flight keys for YTM mutations.
class YtmLibraryActionsState {
  final Set<String> pendingKeys;
  final Map<String, LikeStatus> songRatings;
  final Map<String, bool> artistSubscriptions;
  final Map<String, bool> savedCollections;

  const YtmLibraryActionsState({
    this.pendingKeys = const {},
    this.songRatings = const {},
    this.artistSubscriptions = const {},
    this.savedCollections = const {},
  });

  bool isPending(String key) => pendingKeys.contains(key);

  bool? songLiked(String videoId) {
    final status = songRatings[videoId];
    if (status == null) return null;
    return status == LikeStatus.like;
  }

  bool? artistSubscribed(String channelId) =>
      artistSubscriptions[normalizeYtmChannelId(channelId)];

  bool? collectionSaved(String collectionId) =>
      savedCollections[normalizeYtmPlaylistId(collectionId)];

  YtmLibraryActionsState copyWith({
    Set<String>? pendingKeys,
    Map<String, LikeStatus>? songRatings,
    Map<String, bool>? artistSubscriptions,
    Map<String, bool>? savedCollections,
  }) {
    return YtmLibraryActionsState(
      pendingKeys: pendingKeys ?? this.pendingKeys,
      songRatings: songRatings ?? this.songRatings,
      artistSubscriptions: artistSubscriptions ?? this.artistSubscriptions,
      savedCollections: savedCollections ?? this.savedCollections,
    );
  }
}

/// Executes authenticated YouTube Music library mutations with optimistic state.
class YtmLibraryNotifier extends Notifier<YtmLibraryActionsState> {
  @override
  YtmLibraryActionsState build() {
    ref.watch(
      youtubeAccountProvider.select((s) => (s.signedIn, s.sessionGeneration)),
    );
    return const YtmLibraryActionsState();
  }

  bool get _canMutate =>
      ref.read(youtubeAccountProvider).signedIn && !ref.read(isOfflineProvider);

  void _addPending(String key) {
    state = state.copyWith(pendingKeys: {...state.pendingKeys, key});
  }

  void _removePending(String key) {
    final next = {...state.pendingKeys}..remove(key);
    state = state.copyWith(pendingKeys: next);
  }

  /// Sets the like rating on a YouTube Music song (`LikeStatus.like` / `indifferent`).
  Future<bool> rateSong(String videoId, LikeStatus status) async {
    if (!_canMutate || videoId.isEmpty) return false;
    final key = 'song:$videoId';
    if (state.isPending(key)) return false;

    final hadPrevious = state.songRatings.containsKey(videoId);
    final previous = state.songRatings[videoId];

    state = state.copyWith(
      pendingKeys: {...state.pendingKeys, key},
      songRatings: {...state.songRatings, videoId: status},
    );

    try {
      await ref.read(musicRepositoryProvider).rateSong(videoId, status);
      _refreshLibraryFeed();
      _invalidatePlaylist('LM');
      ref.invalidate(songFullProvider(videoId));
      return true;
    } catch (e, st) {
      debugPrint('YtmLibraryNotifier.rateSong failed: $e\n$st');
      final rolledBack = {...state.songRatings};
      if (hadPrevious && previous != null) {
        rolledBack[videoId] = previous;
      } else {
        rolledBack.remove(videoId);
      }
      state = state.copyWith(songRatings: rolledBack);
      return false;
    } finally {
      _removePending(key);
    }
  }

  /// Saves (`LikeStatus.like`) or removes (`LikeStatus.indifferent`) an album,
  /// playlist, or podcast collection on YouTube Music.
  Future<bool> rateCollection(String collectionId, LikeStatus status) async {
    final cleanId = normalizeYtmPlaylistId(collectionId);
    if (!_canMutate || cleanId.isEmpty) return false;
    final key = 'collection:$cleanId';
    if (state.isPending(key)) return false;

    final hadPrevious = state.savedCollections.containsKey(cleanId);
    final previous = state.savedCollections[cleanId];
    final nextSaved = status == LikeStatus.like;

    state = state.copyWith(
      pendingKeys: {...state.pendingKeys, key},
      savedCollections: {...state.savedCollections, cleanId: nextSaved},
    );

    try {
      await ref.read(musicRepositoryProvider).ratePlaylist(cleanId, status);
      _refreshLibraryFeed();
      ref.invalidate(playlistProvider(cleanId));
      return true;
    } catch (e, st) {
      debugPrint('YtmLibraryNotifier.rateCollection failed: $e\n$st');
      final rolledBack = {...state.savedCollections};
      if (hadPrevious && previous != null) {
        rolledBack[cleanId] = previous;
      } else {
        rolledBack.remove(cleanId);
      }
      state = state.copyWith(savedCollections: rolledBack);
      return false;
    } finally {
      _removePending(key);
    }
  }

  /// Subscribes or unsubscribes to an artist channel on YouTube Music.
  Future<bool> setArtistSubscription(
    String channelId, {
    required bool subscribed,
  }) async {
    final cleanId = normalizeYtmChannelId(channelId);
    if (!_canMutate || cleanId.isEmpty) return false;
    final key = 'artist:$cleanId';
    if (state.isPending(key)) return false;

    final hadPrevious = state.artistSubscriptions.containsKey(cleanId);
    final previous = state.artistSubscriptions[cleanId];

    state = state.copyWith(
      pendingKeys: {...state.pendingKeys, key},
      artistSubscriptions: {...state.artistSubscriptions, cleanId: subscribed},
    );

    try {
      await ref
          .read(musicRepositoryProvider)
          .setArtistSubscription(cleanId, subscribed: subscribed);
      _refreshLibraryFeed();
      return true;
    } catch (e, st) {
      debugPrint('YtmLibraryNotifier.setArtistSubscription failed: $e\n$st');
      final rolledBack = {...state.artistSubscriptions};
      if (hadPrevious && previous != null) {
        rolledBack[cleanId] = previous;
      } else {
        rolledBack.remove(cleanId);
      }
      state = state.copyWith(artistSubscriptions: rolledBack);
      return false;
    } finally {
      _removePending(key);
    }
  }

  /// Creates a new playlist on YouTube Music and returns its playlist id, or null on failure.
  Future<String?> createPlaylist(
    String title, {
    PlaylistPrivacy privacy = PlaylistPrivacy.private,
    List<String> videoIds = const [],
    String? description,
  }) async {
    final trimmed = title.trim();
    if (!_canMutate || trimmed.isEmpty) return null;
    const key = 'createPlaylist';
    if (state.isPending(key)) return null;

    _addPending(key);
    try {
      final createdId = await ref
          .read(musicRepositoryProvider)
          .createYtmPlaylist(
            trimmed,
            privacy: privacy,
            videoIds: videoIds,
            description: description,
          );
      _refreshLibraryFeed();
      for (final vid in videoIds) {
        ref.invalidate(ytmPlaylistTargetsProvider(vid));
      }
      return createdId;
    } catch (e, st) {
      debugPrint('YtmLibraryNotifier.createPlaylist failed: $e\n$st');
      return null;
    } finally {
      _removePending(key);
    }
  }

  void _refreshLibraryFeed() {
    ref.invalidate(ytmLibraryFeedProvider);
  }

  void _invalidatePlaylist(String cleanId, {bool includeVideos = true}) {
    for (final key in {cleanId, 'VL$cleanId'}) {
      ref.invalidate(playlistProvider(key));
      if (includeVideos) {
        ref.invalidate(playlistVideosProvider(key));
      }
    }
  }

  /// Adds one or more videos to a YouTube Music playlist.
  Future<bool> addVideosToPlaylist(
    String playlistId,
    List<String> videoIds,
  ) async {
    final cleanId = normalizeYtmPlaylistId(playlistId);
    if (!_canMutate || cleanId.isEmpty || videoIds.isEmpty) return false;
    final key = 'add:$cleanId:${videoIds.join(',')}';
    if (state.isPending(key)) return false;

    _addPending(key);
    try {
      await ref
          .read(musicRepositoryProvider)
          .addVideosToYtmPlaylist(cleanId, videoIds);
      _refreshLibraryFeed();
      _invalidatePlaylist(cleanId);
      for (final vid in videoIds) {
        ref.invalidate(ytmPlaylistTargetsProvider(vid));
      }
      return true;
    } catch (e, st) {
      debugPrint('YtmLibraryNotifier.addVideosToPlaylist failed: $e\n$st');
      return false;
    } finally {
      _removePending(key);
    }
  }

  /// Removes a video entry (identified by `setVideoId`) from an editable YTM playlist.
  Future<bool> removeVideoFromPlaylist(
    String playlistId, {
    required String setVideoId,
    String? videoId,
  }) async {
    final cleanId = normalizeYtmPlaylistId(playlistId);
    if (!_canMutate || cleanId.isEmpty || setVideoId.isEmpty) return false;
    final key = 'remove:$cleanId:$setVideoId';
    if (state.isPending(key)) return false;

    _addPending(key);
    try {
      await ref
          .read(musicRepositoryProvider)
          .removeVideoFromYtmPlaylist(
            cleanId,
            setVideoId: setVideoId,
            videoId: videoId,
          );
      _refreshLibraryFeed();
      _invalidatePlaylist(cleanId);
      if (videoId != null && videoId.isNotEmpty) {
        ref.invalidate(ytmPlaylistTargetsProvider(videoId));
      }
      return true;
    } catch (e, st) {
      debugPrint('YtmLibraryNotifier.removeVideoFromPlaylist failed: $e\n$st');
      return false;
    } finally {
      _removePending(key);
    }
  }

  /// Renames an editable YouTube Music playlist.
  Future<bool> renamePlaylist(String playlistId, String title) async {
    final cleanId = normalizeYtmPlaylistId(playlistId);
    final trimmed = title.trim();
    if (!_canMutate || cleanId.isEmpty || trimmed.isEmpty) return false;
    final key = 'rename:$cleanId';
    if (state.isPending(key)) return false;

    _addPending(key);
    try {
      await ref
          .read(musicRepositoryProvider)
          .renameYtmPlaylist(cleanId, trimmed);
      _refreshLibraryFeed();
      _invalidatePlaylist(cleanId, includeVideos: false);
      return true;
    } catch (e, st) {
      debugPrint('YtmLibraryNotifier.renamePlaylist failed: $e\n$st');
      return false;
    } finally {
      _removePending(key);
    }
  }

  /// Deletes an owned YouTube Music playlist.
  Future<bool> deletePlaylist(String playlistId) async {
    final cleanId = normalizeYtmPlaylistId(playlistId);
    if (!_canMutate || cleanId.isEmpty) return false;
    final key = 'delete:$cleanId';
    if (state.isPending(key)) return false;

    _addPending(key);
    try {
      await ref.read(musicRepositoryProvider).deleteYtmPlaylist(cleanId);
      _refreshLibraryFeed();
      ref.invalidate(playlistProvider(cleanId));
      return true;
    } catch (e, st) {
      debugPrint('YtmLibraryNotifier.deletePlaylist failed: $e\n$st');
      return false;
    } finally {
      _removePending(key);
    }
  }
}

final ytmLibraryActionsProvider =
    NotifierProvider<YtmLibraryNotifier, YtmLibraryActionsState>(
      YtmLibraryNotifier.new,
    );

/// Fetches the user's editable YouTube Music playlists for a candidate song.
final ytmPlaylistTargetsProvider =
    FutureProvider.family<List<PlaylistAddTarget>, String>((
      ref,
      videoId,
    ) async {
      final account = ref.watch(
        youtubeAccountProvider.select((s) => (s.signedIn, s.sessionGeneration)),
      );
      if (!account.$1) return const [];
      return ref.read(musicRepositoryProvider).getAddToPlaylistTargets(videoId);
    });

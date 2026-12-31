import 'dart:async';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/ytm_ids.dart';
import '../features/artist/providers/artist_provider.dart';
import '../features/player/audio_handler.dart';
import '../features/playlist/providers/playlist_provider.dart';
import '../features/ytm_library/providers/ytm_library_provider.dart';
import '../shared/widgets/context_menu/song_full_provider.dart';
import 'connectivity_provider.dart';
import 'music_repository_provider.dart';
import 'player_provider.dart';
import 'youtube_account_provider.dart';

export '../../core/utils/ytm_ids.dart'
    show normalizeYtmPlaylistId, normalizeYtmChannelId, isYtmSystemPlaylistId;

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

  SonoraAudioHandler? _tryReadAudioHandler() {
    try {
      return ref.read(audioHandlerProvider);
    } catch (_) {
      return null;
    }
  }

  /// Syncs song like state changed from Android Auto without firing HTTP requests.
  void syncExternalSongLike(String videoId, bool isLiked) {
    if (videoId.isEmpty) return;
    state = state.copyWith(
      songRatings: {
        ...state.songRatings,
        videoId: isLiked ? LikeStatus.like : LikeStatus.indifferent,
      },
    );
  }

  /// Syncs artist subscription state changed from Android Auto.
  void syncExternalArtistSubscription(String channelId, bool subscribed) {
    final cleanId = normalizeYtmChannelId(channelId);
    if (cleanId.isEmpty) return;
    state = state.copyWith(
      artistSubscriptions: {...state.artistSubscriptions, cleanId: subscribed},
    );
  }

  /// Syncs album/playlist/podcast saved state changed from Android Auto.
  void syncExternalCollectionSaved(String collectionId, bool saved) {
    final cleanId = normalizeYtmPlaylistId(collectionId);
    if (cleanId.isEmpty) return;
    state = state.copyWith(
      savedCollections: {...state.savedCollections, cleanId: saved},
    );
  }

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
      _tryReadAudioHandler()?.notifyYtmSongLikeChanged(
        videoId,
        status == LikeStatus.like,
      );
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
      _tryReadAudioHandler()?.notifyYtmCollectionChanged(
        collectionId: cleanId,
        isSaved: nextSaved,
        browseIds: const [
          feMusicLikedAlbums,
          feMusicLikedPlaylists,
          feMusicLibraryPodcasts,
        ],
      );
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
  ///
  /// For Official Artist Channels, [channelId] (`subscribeButtonRenderer.channelId`)
  /// may differ from [artistId] (the browse id). The mutation posts [channelId]
  /// when provided, while optimistic state and cache invalidation track both ids.
  Future<bool> setArtistSubscription(
    String artistId, {
    required bool subscribed,
    String? channelId,
  }) async {
    final cleanArtistId = normalizeYtmChannelId(artistId.trim());
    final rawChannel = channelId?.trim();
    final cleanChannelId = (rawChannel != null && rawChannel.isNotEmpty)
        ? normalizeYtmChannelId(rawChannel)
        : cleanArtistId;
    if (!_canMutate || cleanChannelId.isEmpty) return false;
    final trackedIds = <String>{
      if (cleanArtistId.isNotEmpty) cleanArtistId,
      cleanChannelId,
    };
    final pendingKeys = <String>{for (final id in trackedIds) 'artist:$id'};
    if (pendingKeys.any(state.isPending)) return false;

    final hadEntries = <String, bool>{
      for (final id in trackedIds)
        id: state.artistSubscriptions.containsKey(id),
    };
    final previousEntries = <String, bool?>{
      for (final id in trackedIds) id: state.artistSubscriptions[id],
    };

    state = state.copyWith(
      pendingKeys: {...state.pendingKeys, ...pendingKeys},
      artistSubscriptions: {
        ...state.artistSubscriptions,
        for (final id in trackedIds) id: subscribed,
      },
    );

    try {
      await ref
          .read(musicRepositoryProvider)
          .setArtistSubscription(cleanChannelId, subscribed: subscribed);
      _refreshLibraryFeed();
      _invalidateArtist(trackedIds);
      _tryReadAudioHandler()?.notifyYtmCollectionChanged(
        artistIds: trackedIds,
        isSubscribed: subscribed,
        browseIds: const [feMusicLibrarySubscriptions],
      );
      return true;
    } catch (e, st) {
      debugPrint('YtmLibraryNotifier.setArtistSubscription failed: $e\n$st');
      final rolledBack = {...state.artistSubscriptions};
      for (final id in trackedIds) {
        final previous = previousEntries[id];
        if (hadEntries[id] == true && previous != null) {
          rolledBack[id] = previous;
        } else {
          rolledBack.remove(id);
        }
      }
      state = state.copyWith(artistSubscriptions: rolledBack);
      return false;
    } finally {
      state = state.copyWith(
        pendingKeys: state.pendingKeys.difference(pendingKeys),
      );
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
      if (createdId.isNotEmpty && ref.read(ytmLibraryFeedProvider.exists)) {
        final authorName = ref
            .read(youtubeAccountInfoProvider)
            .asData
            ?.value
            ?.name;
        ref
            .read(ytmLibraryFeedProvider.notifier)
            .insertCreatedPlaylist(
              playlistId: createdId,
              title: trimmed,
              authorName: authorName,
            );
      }
      _refreshLibraryFeed();
      ref.invalidate(ytmPlaylistTargetsProvider);
      _tryReadAudioHandler()?.notifyYtmCollectionChanged(
        browseIds: const [feMusicLikedPlaylists],
        playlistId: createdId.isNotEmpty ? createdId : null,
      );
      return createdId;
    } catch (e, st) {
      debugPrint('YtmLibraryNotifier.createPlaylist failed: $e\n$st');
      return null;
    } finally {
      _removePending(key);
    }
  }

  void _refreshLibraryFeed() {
    if (!ref.read(ytmLibraryFeedProvider.exists)) return;
    unawaited(ref.read(ytmLibraryFeedProvider.notifier).refresh());
  }

  void _invalidateArtist(Iterable<String> ids) {
    final keys = <String>{
      for (final id in ids) ...[id, 'MPLA$id'],
    };
    for (final key in keys) {
      ref.invalidate(artistProvider(key));
    }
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
    if (!_canMutate ||
        cleanId.isEmpty ||
        isYtmSystemPlaylistId(cleanId) ||
        videoIds.isEmpty) {
      return false;
    }
    final key = 'add:$cleanId:${videoIds.join(',')}';
    if (state.isPending(key)) return false;

    _addPending(key);
    try {
      await ref
          .read(musicRepositoryProvider)
          .addVideosToYtmPlaylist(cleanId, videoIds);
      _afterPlaylistVideosMutated(cleanId);
      return true;
    } catch (e, st) {
      if (e.toString().contains('STATUS_FAILED') &&
          await _playlistAlreadyContainsAll(cleanId, videoIds)) {
        _afterPlaylistVideosMutated(cleanId);
        return true;
      }
      debugPrint('YtmLibraryNotifier.addVideosToPlaylist failed: $e\n$st');
      return false;
    } finally {
      _removePending(key);
    }
  }

  void _afterPlaylistVideosMutated(String cleanId) {
    _refreshLibraryFeed();
    _invalidatePlaylist(cleanId);
    ref.invalidate(ytmPlaylistTargetsProvider);
    _tryReadAudioHandler()?.notifyYtmCollectionChanged(
      browseIds: const [feMusicLikedPlaylists],
      playlistId: cleanId,
    );
  }

  Future<bool> _playlistAlreadyContainsAll(
    String cleanId,
    List<String> videoIds,
  ) async {
    try {
      final videos = await ref
          .read(musicRepositoryProvider)
          .getPlaylistVideos(cleanId);
      final existing = {for (final v in videos) v.videoId};
      return videoIds.every(existing.contains);
    } catch (_) {
      return false;
    }
  }

  /// Removes a video from an editable YTM playlist by looking up its
  /// `setVideoId` first.
  Future<bool> removeVideoByIdFromPlaylist(
    String playlistId,
    String videoId,
  ) async {
    final cleanId = normalizeYtmPlaylistId(playlistId);
    if (!_canMutate ||
        cleanId.isEmpty ||
        isYtmSystemPlaylistId(cleanId) ||
        videoId.isEmpty) {
      return false;
    }
    final lookupKey = 'removeById:$cleanId:$videoId';
    if (state.isPending(lookupKey)) return false;

    _addPending(lookupKey);
    try {
      final videos = await ref
          .read(musicRepositoryProvider)
          .getPlaylistVideos(cleanId);
      String? setVideoId;
      for (final v in videos) {
        if (v.videoId == videoId &&
            v.setVideoId != null &&
            v.setVideoId!.isNotEmpty) {
          setVideoId = v.setVideoId;
          break;
        }
      }
      if (setVideoId == null) return false;
      return await removeVideoFromPlaylist(
        cleanId,
        setVideoId: setVideoId,
        videoId: videoId,
      );
    } catch (e, st) {
      debugPrint(
        'YtmLibraryNotifier.removeVideoByIdFromPlaylist failed: $e\n$st',
      );
      return false;
    } finally {
      _removePending(lookupKey);
    }
  }

  /// Removes a video entry (identified by `setVideoId`) from an editable YTM playlist.
  Future<bool> removeVideoFromPlaylist(
    String playlistId, {
    required String setVideoId,
    String? videoId,
  }) async {
    final cleanId = normalizeYtmPlaylistId(playlistId);
    if (!_canMutate ||
        cleanId.isEmpty ||
        isYtmSystemPlaylistId(cleanId) ||
        setVideoId.isEmpty) {
      return false;
    }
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
      _afterPlaylistVideosMutated(cleanId);
      return true;
    } catch (e, st) {
      debugPrint('YtmLibraryNotifier.removeVideoFromPlaylist failed: $e\n$st');
      return false;
    } finally {
      _removePending(key);
    }
  }

  /// Edits metadata (`title`, `description`, and/or `privacy`) of an editable
  /// YouTube Music playlist.
  Future<bool> editPlaylist(
    String playlistId, {
    String? title,
    String? description,
    PlaylistPrivacy? privacy,
  }) async {
    final cleanId = normalizeYtmPlaylistId(playlistId);
    final trimmedTitle = title?.trim();
    if (!_canMutate ||
        cleanId.isEmpty ||
        isYtmSystemPlaylistId(cleanId) ||
        (title == null && description == null && privacy == null) ||
        (title != null && trimmedTitle!.isEmpty)) {
      return false;
    }
    final key = 'edit:$cleanId';
    if (state.isPending(key)) return false;

    _addPending(key);
    try {
      await ref
          .read(musicRepositoryProvider)
          .editYtmPlaylist(
            cleanId,
            title: trimmedTitle,
            description: description,
            privacy: privacy,
          );
      if (trimmedTitle != null && ref.read(ytmLibraryFeedProvider.exists)) {
        ref
            .read(ytmLibraryFeedProvider.notifier)
            .applyPlaylistRenamed(cleanId, trimmedTitle);
      }
      _refreshLibraryFeed();
      _invalidatePlaylist(cleanId, includeVideos: false);
      ref.invalidate(ytmPlaylistTargetsProvider);
      _tryReadAudioHandler()?.notifyYtmCollectionChanged(
        browseIds: const [feMusicLikedPlaylists],
        playlistId: cleanId,
      );
      return true;
    } catch (e, st) {
      debugPrint('YtmLibraryNotifier.editPlaylist failed: $e\n$st');
      return false;
    } finally {
      _removePending(key);
    }
  }

  /// Moves a track entry (identified by `setVideoId`) inside an editable YTM
  /// playlist before [beforeSetVideoId], or to the end when null/empty.
  Future<bool> movePlaylistVideo(
    String playlistId, {
    required String setVideoId,
    String? beforeSetVideoId,
  }) async {
    final cleanId = normalizeYtmPlaylistId(playlistId);
    final trimmedSetId = setVideoId.trim();
    if (!_canMutate ||
        cleanId.isEmpty ||
        isYtmSystemPlaylistId(cleanId) ||
        trimmedSetId.isEmpty) {
      return false;
    }
    final key = 'move:$cleanId';
    if (state.isPending(key)) return false;

    _addPending(key);
    try {
      await ref
          .read(musicRepositoryProvider)
          .moveYtmPlaylistVideo(
            cleanId,
            setVideoId: trimmedSetId,
            beforeSetVideoId: beforeSetVideoId?.trim(),
          );
      _invalidatePlaylist(cleanId);
      _tryReadAudioHandler()?.notifyYtmCollectionChanged(
        browseIds: const [feMusicLikedPlaylists],
        playlistId: cleanId,
      );
      return true;
    } catch (e, st) {
      debugPrint('YtmLibraryNotifier.movePlaylistVideo failed: $e\n$st');
      return false;
    } finally {
      _removePending(key);
    }
  }

  /// Removes an item from the user's YouTube Music history.
  Future<bool> removeHistoryItem(String feedbackToken) async {
    final trimmed = feedbackToken.trim();
    if (!_canMutate || trimmed.isEmpty) return false;
    final key = 'removeHistory:$trimmed';
    if (state.isPending(key)) return false;

    _addPending(key);
    try {
      await ref.read(musicRepositoryProvider).removeYtmHistoryItem(trimmed);
      if (ref.read(ytmLibraryFeedProvider.exists)) {
        ref
            .read(ytmLibraryFeedProvider.notifier)
            .applyHistoryItemRemoved(trimmed);
      }
      return true;
    } catch (e, st) {
      debugPrint('YtmLibraryNotifier.removeHistoryItem failed: $e\n$st');
      return false;
    } finally {
      _removePending(key);
    }
  }

  /// Renames an editable YouTube Music playlist.
  Future<bool> renamePlaylist(String playlistId, String title) async {
    final cleanId = normalizeYtmPlaylistId(playlistId);
    final trimmed = title.trim();
    if (!_canMutate ||
        cleanId.isEmpty ||
        isYtmSystemPlaylistId(cleanId) ||
        trimmed.isEmpty) {
      return false;
    }
    final key = 'rename:$cleanId';
    if (state.isPending(key)) return false;

    _addPending(key);
    try {
      await ref
          .read(musicRepositoryProvider)
          .renameYtmPlaylist(cleanId, trimmed);
      if (ref.read(ytmLibraryFeedProvider.exists)) {
        ref
            .read(ytmLibraryFeedProvider.notifier)
            .applyPlaylistRenamed(cleanId, trimmed);
      }
      _refreshLibraryFeed();
      _invalidatePlaylist(cleanId, includeVideos: false);
      ref.invalidate(ytmPlaylistTargetsProvider);
      _tryReadAudioHandler()?.notifyYtmCollectionChanged(
        browseIds: const [feMusicLikedPlaylists],
        playlistId: cleanId,
      );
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
    if (!_canMutate || cleanId.isEmpty || isYtmSystemPlaylistId(cleanId)) {
      return false;
    }
    final key = 'delete:$cleanId';
    if (state.isPending(key)) return false;

    _addPending(key);
    try {
      await ref.read(musicRepositoryProvider).deleteYtmPlaylist(cleanId);
      if (ref.read(ytmLibraryFeedProvider.exists)) {
        ref.read(ytmLibraryFeedProvider.notifier).applyPlaylistDeleted(cleanId);
      }
      _refreshLibraryFeed();
      _invalidatePlaylist(cleanId);
      ref.invalidate(ytmPlaylistTargetsProvider);
      _tryReadAudioHandler()?.notifyYtmCollectionChanged(
        browseIds: const [feMusicLikedPlaylists],
      );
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
final ytmPlaylistTargetsProvider = FutureProvider.autoDispose
    .family<List<PlaylistAddTarget>, String>((ref, videoId) async {
      final account = ref.watch(
        youtubeAccountProvider.select((s) => (s.signedIn, s.sessionGeneration)),
      );
      if (!account.$1) return const [];
      final raw = await ref
          .read(musicRepositoryProvider)
          .getAddToPlaylistTargets(videoId);
      return raw
          .where((target) => !isYtmSystemPlaylistId(target.playlistId))
          .toList(growable: false);
    });

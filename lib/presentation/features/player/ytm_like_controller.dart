import 'dart:async';
import 'dart:developer' as dev;

import 'package:audio_service/audio_service.dart';
import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';

import '../../../domain/models/queue_track.dart';
import '../../../domain/repositories/music_repository.dart';
import 'android_auto/aa_media_id.dart';

/// Kind of YouTube Music library mutation initiated outside Riverpod UI
/// (e.g. Android Auto Now Playing / browse actions).
enum YtmMutationKind {
  songLike,
  artistSubscription,
  albumSaved,
  playlistSaved,
  podcastSaved,
}

/// Lightweight event emitted by [SonoraAudioHandler] when Android Auto
/// mutates the signed-in user's YouTube Music library.
class YtmMutationEvent {
  final YtmMutationKind kind;
  final String entityId;
  final bool isActive;

  const YtmMutationEvent({
    required this.kind,
    required this.entityId,
    required this.isActive,
  });
}

/// Tracks and toggles the active track's YouTube Music like status for the
/// notification / Android Auto Now Playing controls.
///
/// Mirrors [LikeController] without holding a back-reference to
/// [SonoraAudioHandler] or depending on Riverpod.
class YtmLikeController {
  final MusicRepository _musicRepo;
  final Future<bool> Function() _isYtmSignedIn;
  final bool Function() _isOffline;
  final void Function() _onStateChanged;
  final void Function(YtmMutationEvent)? _onMutation;
  final void Function(String parentMediaId)? _onNotifyChildrenChanged;

  bool _isSignedIn = false;
  bool _isCurrentSongLiked = false;
  String? _currentVideoId;
  int _checkSeq = 0;
  final Map<String, bool> _likeCache = {};
  final Set<String> _inFlight = {};

  YtmLikeController({
    required this._musicRepo,
    required this._isYtmSignedIn,
    required this._isOffline,
    required this._onStateChanged,
    this._onMutation,
    this._onNotifyChildrenChanged,
  });

  bool get isSignedIn => _isSignedIn;
  bool get isCurrentSongLiked => _isCurrentSongLiked;

  Future<void> refreshSessionState(MediaItem? currentItem) async {
    final seq = ++_checkSeq;
    final signedIn = await _isYtmSignedIn();
    if (seq != _checkSeq) return;
    _isSignedIn = signedIn;
    _likeCache.clear();
    _isCurrentSongLiked = false;
    _onStateChanged();
    if (_isSignedIn && currentItem != null) {
      await checkCurrentSongLiked(currentItem);
    }
  }

  Future<void> checkCurrentSongLiked(MediaItem? item) async {
    final seq = ++_checkSeq;
    final signedIn = await _isYtmSignedIn();
    if (seq != _checkSeq) return;

    final signInChanged = _isSignedIn != signedIn;
    _isSignedIn = signedIn;

    if (item == null || !signedIn || _isOffline()) {
      final changed = signInChanged || _isCurrentSongLiked;
      _currentVideoId = item != null
          ? QueueTrack.fromMediaItem(item).videoId
          : null;
      _isCurrentSongLiked = false;
      if (changed) _onStateChanged();
      return;
    }

    final track = QueueTrack.fromMediaItem(item);
    _currentVideoId = track.videoId;
    if (track.isEpisode || track.videoId.isEmpty) {
      final changed = signInChanged || _isCurrentSongLiked;
      _isCurrentSongLiked = false;
      if (changed) _onStateChanged();
      return;
    }

    if (_likeCache.containsKey(track.videoId)) {
      _isCurrentSongLiked = _likeCache[track.videoId]!;
      _onStateChanged();
      return;
    }

    _isCurrentSongLiked = false;
    _onStateChanged();

    try {
      final song = await _musicRepo.getSong(track.videoId);
      if (seq != _checkSeq || _currentVideoId != track.videoId) return;
      final liked = song.likeStatus == LikeStatus.like;
      _likeCache[track.videoId] = liked;
      if (_isCurrentSongLiked != liked) {
        _isCurrentSongLiked = liked;
        _onStateChanged();
      }
    } catch (e) {
      dev.log(
        '[YtmLikeController] getSong check failed for ${track.videoId}: $e',
      );
    }
  }

  Future<bool> toggleCurrentSongLike(MediaItem? item) async {
    if (item == null || _isOffline()) return false;
    final signedIn = await _isYtmSignedIn();
    _isSignedIn = signedIn;
    if (!signedIn) {
      _isCurrentSongLiked = false;
      _onStateChanged();
      return false;
    }

    final track = QueueTrack.fromMediaItem(item);
    final videoId = track.videoId;
    if (track.isEpisode || videoId.isEmpty || _inFlight.contains(videoId)) {
      return false;
    }

    final hadPrev = _likeCache.containsKey(videoId);
    final prev = _likeCache[videoId] ?? _isCurrentSongLiked;
    final next = !prev;

    _inFlight.add(videoId);
    _likeCache[videoId] = next;
    if (_currentVideoId == null || _currentVideoId == videoId) {
      _currentVideoId = videoId;
      _isCurrentSongLiked = next;
    }
    _onStateChanged();

    try {
      await _musicRepo.rateSong(
        videoId,
        next ? LikeStatus.like : LikeStatus.indifferent,
      );
      _onNotifyChildrenChanged?.call(AaMediaId.ytmLikedSongs);
      _onMutation?.call(
        YtmMutationEvent(
          kind: YtmMutationKind.songLike,
          entityId: videoId,
          isActive: next,
        ),
      );
      return true;
    } catch (e, st) {
      dev.log('[YtmLikeController] rateSong failed for $videoId: $e\n$st');
      if (hadPrev) {
        _likeCache[videoId] = prev;
      } else {
        _likeCache.remove(videoId);
      }
      if (_currentVideoId == videoId) {
        _isCurrentSongLiked = prev;
      }
      _onStateChanged();
      return false;
    } finally {
      _inFlight.remove(videoId);
    }
  }

  void applyExternalLike(String videoId, bool isLiked) {
    if (videoId.isEmpty) return;
    _likeCache[videoId] = isLiked;
    if (_currentVideoId == videoId && _isCurrentSongLiked != isLiked) {
      _isCurrentSongLiked = isLiked;
      _onStateChanged();
    }
  }

  void reset() {
    _checkSeq++;
    _isSignedIn = false;
    _isCurrentSongLiked = false;
    _currentVideoId = null;
    _likeCache.clear();
    _inFlight.clear();
    _onStateChanged();
  }
}

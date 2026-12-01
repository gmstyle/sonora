import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';

import '../../../domain/models/queue_track.dart';
import 'playback_engine.dart';
import 'player_media_controls.dart';

/// Projects engine player state into audio_service [PlaybackState], with
/// dedupe so Android Auto / notification hosts are not spammed.
///
/// Does not hold a back-reference to [SonoraAudioHandler]; stream accessors and
/// restore state are injected as narrow callbacks.
class PlaybackStatePublisher {
  final PlaybackEngine _engine;
  final PlaybackState Function() _getPlaybackState;
  final void Function(PlaybackState) _setPlaybackState;
  final bool Function() _isRestoring;
  final bool Function() _isResolving;
  final Duration Function() _savedPosition;
  final bool Function() _isLiked;
  final bool Function() _isYtmSignedIn;
  final bool Function() _isYtmLiked;
  final bool Function() _isCurrentEpisode;
  final bool Function() _isOffline;
  final void Function() _onBecameReady;
  final bool Function() _isCastConnected;
  final bool Function() _isCastSessionPlaying;
  final Duration? Function() _castPosition;

  Duration _lastPosition = Duration.zero;
  String? _lastEmittedMediaItemId;
  Duration? lastEmittedDuration;
  AudioProcessingState? _lastEmittedProcessingState;
  bool? _lastEmittedPlaying;

  PlaybackStatePublisher({
    required this._engine,
    required this._getPlaybackState,
    required this._setPlaybackState,
    required this._isRestoring,
    required this._isResolving,
    required this._savedPosition,
    required this._isLiked,
    bool Function()? isYtmSignedIn,
    bool Function()? isYtmLiked,
    bool Function()? isCurrentEpisode,
    bool Function()? isOffline,
    required this._onBecameReady,
    bool Function()? isCastConnected,
    bool Function()? isCastSessionPlaying,
    Duration? Function()? castPosition,
  }) : _isYtmSignedIn = isYtmSignedIn ?? _alwaysFalse,
       _isYtmLiked = isYtmLiked ?? _alwaysFalse,
       _isCurrentEpisode = isCurrentEpisode ?? _alwaysFalse,
       _isOffline = isOffline ?? _alwaysFalse,
       _isCastConnected = isCastConnected ?? _alwaysFalse,
       _isCastSessionPlaying = isCastSessionPlaying ?? _alwaysFalse,
       _castPosition = castPosition ?? _alwaysNullDuration;

  static bool _alwaysFalse() => false;
  static Duration? _alwaysNullDuration() => null;

  bool _effectivePlaying() {
    if (_isCastConnected()) return _isCastSessionPlaying();
    return _engine.state.playing;
  }

  Duration _effectivePosition() {
    if (_isCastConnected()) {
      return _castPosition() ?? _engine.state.position;
    }
    return _engine.state.position;
  }

  String? get lastEmittedMediaItemId => _lastEmittedMediaItemId;

  /// True while playlist may be transiently empty (open / replace / restore).
  /// Publishing [AudioProcessingState.idle] in that window stops the Android
  /// MediaSession (`audio_service` calls `_stop()` on idle), which kills
  /// Android Auto transport controls until a process restart.
  bool get isSuppressingIdle => _isRestoring() || _isResolving();

  /// Forces the next [updatePlaybackState] to emit even if processing/playing
  /// appear unchanged. Used after cast URL swaps, pause/play races, etc.
  void invalidate() {
    _lastEmittedProcessingState = null;
    _lastEmittedPlaying = null;
  }

  void noteEmittedMediaItem(MediaItem item, {QueueTrack? track}) {
    final t = track ?? QueueTrack.fromMediaItem(item);
    _lastEmittedMediaItemId = t.videoId;
    lastEmittedDuration = t.duration;
  }

  /// Maps raw player flags to an [AudioProcessingState].
  ///
  /// When [playlistEmpty] is true and [suppressingIdle] is true (open / URL
  /// replace / restore), returns [AudioProcessingState.buffering] instead of
  /// [AudioProcessingState.idle] so `audio_service` does not tear down the
  /// MediaSession.
  @visibleForTesting
  static AudioProcessingState resolveProcessingState({
    required bool buffering,
    required bool completed,
    required bool playlistEmpty,
    required bool suppressingIdle,
  }) {
    if (buffering) {
      return AudioProcessingState.buffering;
    }
    if (completed) {
      return AudioProcessingState.completed;
    }
    if (playlistEmpty) {
      if (suppressingIdle) {
        return AudioProcessingState.buffering;
      }
      return AudioProcessingState.idle;
    }
    return AudioProcessingState.ready;
  }

  AudioProcessingState getProcessingState() {
    return resolveProcessingState(
      buffering: _engine.state.buffering,
      completed: _engine.state.completed,
      playlistEmpty: _engine.state.playlist.medias.isEmpty,
      suppressingIdle: isSuppressingIdle,
    );
  }

  void updatePlaybackState() {
    final enginePlaying = _engine.state.playing;
    // Dropping the only playing=true event during URL resolve left the mini
    // player stuck on shimmer (PlaybackState.playing frozen false).
    if (!_isCastConnected() &&
        (_isRestoring() || _isResolving()) &&
        !enginePlaying) {
      return;
    }

    final processing = getProcessingState();
    final playing = _effectivePlaying();

    if (processing == AudioProcessingState.ready) {
      _onBecameReady();
    }

    final current = _getPlaybackState();
    final clearError =
        processing == AudioProcessingState.ready &&
        playing &&
        current.errorMessage != null;

    final stateUnchanged =
        processing == _lastEmittedProcessingState &&
        playing == _lastEmittedPlaying &&
        !clearError;
    if (stateUnchanged) return;

    _lastEmittedProcessingState = processing;
    _lastEmittedPlaying = playing;

    final updatedState = current.copyWith(
      processingState: processing,
      playing: playing,
      updatePosition: _effectivePosition(),
      speed: _engine.state.rate,
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
        MediaAction.setRating,
      },
      androidCompactActionIndices: const [0, 1, 2],
    );

    final nextControls = PlayerMediaControls.build(
      updatedState,
      isLiked: _isLiked(),
      isEpisode: _isCurrentEpisode(),
      isOffline: _isOffline(),
      isYtmSignedIn: _isYtmSignedIn(),
      isYtmLiked: _isYtmLiked(),
      speed: _engine.state.rate,
    );
    if (clearError) {
      _setPlaybackState(
        PlaybackState(
          controls: nextControls,
          androidCompactActionIndices: updatedState.androidCompactActionIndices,
          systemActions: updatedState.systemActions,
          processingState: updatedState.processingState,
          playing: updatedState.playing,
          updatePosition: updatedState.updatePosition,
          bufferedPosition: updatedState.bufferedPosition,
          speed: updatedState.speed,
          repeatMode: updatedState.repeatMode,
          shuffleMode: updatedState.shuffleMode,
          captioningEnabled: updatedState.captioningEnabled,
          queueIndex: updatedState.queueIndex,
        ),
      );
    } else {
      _setPlaybackState(updatedState.copyWith(controls: nextControls));
    }
  }

  void updateState(
    PlaybackState Function(PlaybackState) update, {
    Duration? forcePosition,
  }) {
    final current = _getPlaybackState();
    final updated = update(current);
    final position =
        forcePosition ??
        (_isCastConnected()
            ? _effectivePosition()
            : (_isRestoring() ? _savedPosition() : _engine.state.position));
    _setPlaybackState(
      updated.copyWith(updatePosition: position, speed: _engine.state.rate),
    );
  }

  void onBufferedPositionChanged(Duration position) {
    final prev = _getPlaybackState().bufferedPosition;
    if ((position - prev).abs() >= const Duration(seconds: 2)) {
      updateState((s) => s.copyWith(bufferedPosition: position));
    }
  }

  void handlePositionTick(Duration pos) {
    final jumpedBackward =
        pos < _lastPosition - const Duration(milliseconds: 500);
    final advancedEnough = pos >= _lastPosition + const Duration(seconds: 1);
    if (jumpedBackward || advancedEnough) {
      final playing = _effectivePlaying();
      updateState(
        (s) => s.copyWith(
          playing: playing,
          processingState: getProcessingState(),
          queueIndex: _engine.state.playlist.index,
        ),
      );
    }
    _lastPosition = pos;
  }

  /// Publishes a non-idle [AudioProcessingState.loading] while cold restore is
  /// still resolving the stream URL. Android Auto hides the now-playing UI on
  /// [AudioProcessingState.idle] / STATE_NONE — so we must leave idle as soon
  /// as we know which track will resume.
  void publishConnecting({required int queueIndex, Duration? position}) {
    final current = _getPlaybackState();
    final updated = current.copyWith(
      processingState: AudioProcessingState.loading,
      playing: false,
      queueIndex: queueIndex,
      updatePosition:
          position ??
          (_isRestoring() ? _savedPosition() : _engine.state.position),
      speed: _engine.state.rate,
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
        MediaAction.setRating,
      },
      androidCompactActionIndices: const [0, 1, 2],
    );
    _lastEmittedProcessingState = AudioProcessingState.loading;
    _lastEmittedPlaying = false;
    _setPlaybackState(
      updated.copyWith(
        controls: PlayerMediaControls.build(
          updated,
          isLiked: _isLiked(),
          isEpisode: _isCurrentEpisode(),
          isOffline: _isOffline(),
          isYtmSignedIn: _isYtmSignedIn(),
          isYtmLiked: _isYtmLiked(),
          speed: _engine.state.rate,
        ),
      ),
    );
  }
}

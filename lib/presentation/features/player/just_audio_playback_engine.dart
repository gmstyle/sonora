import 'dart:async';
import 'dart:developer' as dev;
import 'dart:io';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import 'playback_engine.dart';

/// [PlaybackEngine] backed by just_audio (ExoPlayer on Android, libmpv via
/// `just_audio_media_kit` on Linux).
///
/// Shuffle is **not** applied at the engine: [SkipNavigator] owns skip order,
/// and `just_audio_media_kit` ignores `shuffleOrder` anyway.
class JustAudioPlaybackEngine implements PlaybackEngine {
  final AudioPlayer _player;
  final AndroidEqualizer? androidEqualizer;

  final _shuffleOut = StreamController<bool>.broadcast();
  final _repeatOut = StreamController<EngineRepeatMode>.broadcast();

  JustAudioPlaybackEngine(this._player, {this.androidEqualizer});

  factory JustAudioPlaybackEngine.create() {
    AndroidEqualizer? eq;
    AudioPipeline? pipeline;
    if (Platform.isAndroid) {
      eq = AndroidEqualizer();
      pipeline = AudioPipeline(androidAudioEffects: [eq]);
    }
    // Recommended just_audio + audio_service defaults: interruptions,
    // session activation and Android audio attributes are handled by
    // just_audio. Call [configureSession] once at startup (music()).
    final player = AudioPlayer(
      maxSkipsOnError: 0,
      useLazyPreparation: true,
      audioPipeline: pipeline,
    );
    return JustAudioPlaybackEngine(player, androidEqualizer: eq);
  }

  /// Official `just_audio` + `audio_service` setup: configure the shared
  /// session as music once. Do not `setActive` here — `AudioPlayer.play`
  /// activates it. Cast is the exception (`CastPlaybackController`).
  static Future<void> configureSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
    } catch (e) {
      dev.log('[AudioHandler] Failed to configure audio session: $e');
    }
  }

  static AudioSource toSource(EngineMedia media) {
    if (isPlaceholderAudioUri(media.uri)) {
      return SilenceAudioSource(
        duration: const Duration(seconds: 1),
        tag: media,
      );
    }
    return AudioSource.uri(Uri.parse(media.uri), tag: media);
  }

  static EngineMedia fromSource(IndexedAudioSource source) {
    final tag = source.tag;
    if (tag is EngineMedia) return tag;
    final uri = source is UriAudioSource ? source.uri.toString() : '';
    return EngineMedia(uri: uri);
  }

  static LoopMode repeatToJa(EngineRepeatMode mode) {
    return switch (mode) {
      EngineRepeatMode.none => LoopMode.off,
      EngineRepeatMode.one => LoopMode.one,
      EngineRepeatMode.all => LoopMode.all,
    };
  }

  static EngineRepeatMode repeatFromJa(LoopMode mode) {
    return switch (mode) {
      LoopMode.off => EngineRepeatMode.none,
      LoopMode.one => EngineRepeatMode.one,
      LoopMode.all => EngineRepeatMode.all,
    };
  }

  EnginePlaylist _snapshotPlaylist() {
    return EnginePlaylist(
      index: _player.currentIndex ?? 0,
      medias: _player.sequence.map(fromSource).toList(),
    );
  }

  bool _isBuffering(ProcessingState state) =>
      state == ProcessingState.loading || state == ProcessingState.buffering;

  @override
  PlaybackEngineState get state {
    final processing = _player.processingState;
    return PlaybackEngineState(
      playlist: _snapshotPlaylist(),
      position: _player.position,
      duration: _player.duration ?? Duration.zero,
      bufferedPosition: _player.bufferedPosition,
      playing: _player.playing,
      buffering: _isBuffering(processing),
      completed: processing == ProcessingState.completed,
      rate: _player.speed,
      volume: _player.volume,
    );
  }

  @override
  Stream<bool> get playingStream => _player.playingStream;

  @override
  Stream<bool> get bufferingStream =>
      _player.processingStateStream.map(_isBuffering);

  @override
  Stream<bool> get completedStream =>
      _player.processingStateStream.map((s) => s == ProcessingState.completed);

  @override
  Stream<EnginePlaylist> get playlistStream => _player.sequenceStateStream.map(
    (s) => EnginePlaylist(
      index: s.currentIndex ?? 0,
      medias: s.sequence.map(fromSource).toList(),
    ),
  );

  @override
  Stream<Duration> get durationStream =>
      _player.durationStream.map((d) => d ?? Duration.zero);

  @override
  Stream<Duration> get positionStream => _player.positionStream;

  @override
  Stream<Duration> get bufferedPositionStream => _player.bufferedPositionStream;

  @override
  Stream<bool> get shuffleStream => _shuffleOut.stream;

  @override
  Stream<EngineRepeatMode> get repeatModeStream => _repeatOut.stream;

  @override
  Stream<String> get errorStream =>
      _player.errorStream.map((e) => e.message ?? 'Player error ${e.code}');

  /// Upper bound for Linux `mpv` source loading when `just_audio_media_kit`
  /// stalls without emitting either ready or an error event.
  @visibleForTesting
  static const Duration linuxOpenTimeout = Duration(seconds: 45);

  /// Races [loadFuture] against [errorStream] and [timeout].
  ///
  /// `just_audio_media_kit`'s `MediaKitPlayer.load()` never completes its
  /// internal `_loadCompleter` when `mpv` emits an error while opening a
  /// source. Racing against `errorStream` lets [open] fail immediately instead
  /// of hanging forever (and absorbs any late interruption error from
  /// [loadFuture] once the race has settled).
  @visibleForTesting
  static Future<void> awaitLoadOrError({
    required Future<Object?> loadFuture,
    required Stream<Object> errorStream,
    required Duration timeout,
  }) async {
    final completer = Completer<void>();
    final errorSub = errorStream.listen((error) {
      if (!completer.isCompleted) {
        completer.completeError(error);
      }
    });
    // Attach a completion handler up front so a subsequent interruption of
    // loadFuture (e.g. PlayerInterruptedException) never leaks unhandled.
    unawaited(
      loadFuture.then(
        (_) {
          if (!completer.isCompleted) completer.complete();
        },
        onError: (Object error, StackTrace stackTrace) {
          if (!completer.isCompleted) {
            completer.completeError(error, stackTrace);
          }
        },
      ),
    );
    try {
      await completer.future.timeout(timeout);
    } finally {
      await errorSub.cancel();
    }
  }

  @override
  Future<void> open(
    List<EngineMedia> medias, {
    int index = 0,
    bool play = true,
    Duration position = Duration.zero,
  }) async {
    if (medias.isEmpty) {
      await _player.stop();
      await _player.clearAudioSources();
      return;
    }
    final clamped = index.clamp(0, medias.length - 1);
    final loadFuture = _player.setAudioSources(
      medias.map(toSource).toList(),
      initialIndex: clamped,
      initialPosition: position,
      preload: true,
    );
    if (Platform.isLinux) {
      await awaitLoadOrError(
        loadFuture: loadFuture,
        errorStream: _player.errorStream,
        timeout: linuxOpenTimeout,
      );
    } else {
      await loadFuture;
    }
    if (play) {
      // just_audio's play() Future completes only on pause/stop/track end,
      // not when playback has started. Awaiting it here froze cold restore
      // (isRestoring stuck, mini player shimmer) while audio was already
      // playing.
      unawaited(_player.play());
    } else {
      await _player.pause();
    }
  }

  @override
  Future<void> add(EngineMedia media) =>
      _player.addAudioSource(toSource(media));

  @override
  Future<void> remove(int index) => _player.removeAudioSourceAt(index);

  @override
  Future<void> replace(int index, EngineMedia media) async {
    final len = _player.audioSources.length;
    if (index < 0 || index >= len) return;
    final current = _player.currentIndex;
    final pos = _player.position;
    await _player.removeAudioSourceAt(index);
    // just_audio_media_kit concatenatingInsertAll moves from `length` (one
    // past the last index), so the reinserted source stays at the end of the
    // mpv playlist while just_audio's sequence looks unchanged. Look-ahead
    // then shows track N and mpv plays N+1. Append + move uses the path that
    // already compensates for mpv's playlist-move indexes.
    if (Platform.isLinux) {
      await _player.addAudioSource(toSource(media));
      final last = _player.audioSources.length - 1;
      if (last != index) {
        await _player.moveAudioSource(last, index);
      }
    } else {
      await _player.insertAudioSource(index, toSource(media));
    }
    // just_audio_media_kit: removing a source *before* the current one
    // decrements currentIndex; inserting it back does not increment it,
    // so the engine silently moves to the previous track (restore x → x-1).
    if (current != null &&
        index < current &&
        _player.currentIndex == current - 1) {
      await _player.seek(pos, index: current);
    }
  }

  @override
  Future<void> move(int from, int to) {
    if (from == to) return Future.value();
    return _player.moveAudioSource(from, to);
  }

  @override
  Future<void> jump(int index) => _player.seek(Duration.zero, index: index);

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  @override
  Future<void> setVolume(double volume) =>
      _player.setVolume(volume.clamp(0.0, 1.0));

  @override
  Future<void> setShuffle(bool enabled) async {
    if (!_shuffleOut.isClosed) _shuffleOut.add(enabled);
  }

  @override
  Future<void> setRepeatMode(EngineRepeatMode mode) async {
    await _player.setLoopMode(repeatToJa(mode));
    if (!_repeatOut.isClosed) _repeatOut.add(mode);
  }

  @override
  Future<void> dispose() async {
    await _shuffleOut.close();
    await _repeatOut.close();
    await _player.dispose();
  }
}

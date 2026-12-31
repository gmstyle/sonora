import 'dart:async';
import 'dart:developer' as dev;
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/utils/platform_utils.dart';
import '../../../domain/repositories/queue_repository.dart';

import 'package:audio_service/audio_service.dart';
import 'package:audio_service_platform_interface/audio_service_platform_interface.dart';
import 'package:collection/collection.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dart_ytmusic_api/dart_ytmusic_api.dart'
    show
        feMusicLikedAlbums,
        feMusicLikedPlaylists,
        feMusicLibraryPodcasts,
        feMusicLibrarySubscriptions;

import '../../../core/utils/connectivity_utils.dart';
import 'just_audio_playback_engine.dart';
import 'playback_engine.dart';
import '../../../data/datasources/remote/stream_datasource.dart';
import '../../../data/services/local_audio_proxy_server.dart';
import '../../../data/services/media_cache_service.dart';
import '../../../domain/models/library_models.dart';
import '../../../domain/repositories/ask_storage_repository.dart';
import '../../../domain/repositories/library_repository.dart';
import '../../../domain/repositories/llm_completion_repository.dart';
import '../../../domain/repositories/music_repository.dart';
import '../../../domain/usecases/player/play_video_id_use_case.dart';
import '../../../domain/usecases/player/start_radio_use_case.dart';

import 'package:dart_cast/dart_cast.dart';

import '../../providers/cast_provider.dart';
import '../../../data/services/cast_service.dart';

import 'android_auto/aa_l10n.dart';
import 'android_auto/aa_media_id.dart';
import 'android_auto_browser_controller.dart';
import 'cast_playback_controller.dart';
import 'equalizer_controller.dart';
import 'headless_session_coordinator.dart';
import 'like_controller.dart';
import 'play_error.dart';
import 'player_media_controls.dart';
import 'playback_intent_controller.dart';
import 'playback_recovery_controller.dart';
import 'playback_restore_controller.dart';
import 'playback_state_publisher.dart';
import 'playback_volume_controller.dart';
import 'playlist_open_coordinator.dart';
import 'queue_controller.dart';
import 'skip_navigator.dart';
import 'track_transition_coordinator.dart';
import 'track_url_resolver.dart';
import 'ytm_like_controller.dart';

export 'playback_restore_controller.dart' show RestoreStatus;
export 'play_error.dart' show PlayErrorEvent, PlayErrorKind;
export 'ytm_like_controller.dart' show YtmMutationEvent, YtmMutationKind;

import '../../../domain/models/queue_section.dart';
import '../../../domain/models/queue_track.dart';
import '../../../domain/models/media_quality.dart';
import '../../providers/settings_provider.dart';

class SonoraAudioHandler extends BaseAudioHandler {
  final JustAudioPlaybackEngine _engine = JustAudioPlaybackEngine.create();
  final PlayVideoIdUseCase _playVideoIdUseCase;
  final StreamDatasource _streamDatasource;
  final SharedPreferences _prefs;
  final QueueRepository _queueRepo;
  final LocalAudioProxyServer? _proxyServer;
  late final StartRadioUseCase _startRadioUseCase;

  late final CastPlaybackController _castController;
  late final AndroidAutoBrowserController _browserController;
  late final EqualizerController _equalizerController;
  late final QueueController _queueController;
  late final LikeController _likeController;
  late final YtmLikeController _ytmLikeController;
  late final PlaybackVolumeController _volumeController;
  late final PlaybackStatePublisher _statePublisher;
  late final SkipNavigator _skipNavigator;
  late final TrackUrlResolver _urlResolver;
  late final PlaybackRecoveryController _recoveryController;
  late final PlaybackRestoreController _restoreController;
  late final PlaylistOpenCoordinator _playlistOpener;
  late final TrackTransitionCoordinator _transitions;
  late final HeadlessSessionCoordinator _headlessCoordinator;
  final Future<bool> Function() _isYtmSignedIn;

  final _ytmMutationsController =
      StreamController<YtmMutationEvent>.broadcast();
  final _uiPosition = StreamController<Duration>.broadcast();
  final _uiDuration = StreamController<Duration?>.broadcast();
  final _volumeStream =
      StreamController<({double volume, bool muted})>.broadcast();

  Stream<YtmMutationEvent> get ytmMutations => _ytmMutationsController.stream;

  void _emitYtmMutation(YtmMutationEvent event) {
    if (!_ytmMutationsController.isClosed) {
      _ytmMutationsController.add(event);
    }
  }

  StreamSubscription<Duration>? _engineUiPosSub;
  StreamSubscription<Duration>? _engineUiDurSub;
  StreamSubscription<PlayErrorEvent>? _headlessPlayErrorSub;
  StreamSubscription<bool>? _headlessCompletedSub;
  StreamSubscription<bool>? _headlessPlayingSub;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  bool _isNetworkDisconnected = false;

  /// Single [Connectivity] instance shared across the entire player module.
  /// Avoids multiple platform-channel registrations for the same signal.
  static Connectivity get _sharedConnectivity => ConnectivityUtils.connectivity;

  PlaybackEngine get engine => _engine;

  Future<void> _castResolvedMedia({
    required String url,
    required String title,
    String? videoId,
    String? artist,
    String? album,
    String? artworkUrl,
  }) async {
    String? targetUrl;
    if (videoId != null && videoId.isNotEmpty && _proxyServer != null) {
      targetUrl = await _proxyServer.getCastStreamUrlForVideo(
        videoId,
        audioQuality: _queueController.streamAudioQuality,
      );
    }
    if (targetUrl == null) {
      final uri = Uri.tryParse(url);
      final isRawSabr =
          (uri != null &&
              uri.path == '/videoplayback' &&
              uri.queryParameters.containsKey('sabr')) ||
          (videoId != null &&
              _streamDatasource.cachedSabrStream(
                    videoId,
                    audioQuality: _queueController.streamAudioQuality,
                  ) !=
                  null);
      if (!isRawSabr) {
        targetUrl = url;
      }
    }
    if (targetUrl == null || targetUrl.isEmpty) return;
    await _castController.castService?.castMedia(
      url: targetUrl,
      title: title,
      artist: artist,
      album: album,
      artworkUrl: artworkUrl,
    );
  }

  /// Syncs stream quality prefs used when building proxy URLs.
  /// Rebuilds in-memory sources when quality actually changes so the current
  /// playlist picks up new proxy URLs.
  void updateStreamPrefs({MediaQuality? streamAudioQuality}) {
    final audioChanged =
        streamAudioQuality != null &&
        streamAudioQuality != _queueController.streamAudioQuality;
    _queueController.updateStreamPrefs(streamAudioQuality: streamAudioQuality);
    if (audioChanged) {
      unawaited(_playlistOpener.rebuildMedia());
    }
  }

  /// When true, [skipToQueueItem] landed on a track while the user was paused;
  /// [_enforceForcedOfflineAt] must not auto-resume.
  bool _offlineSkipStayPaused = false;

  bool _isForcedOffline() => _prefs.getBool(kOfflineModeKey) ?? false;

  bool _isOfflineEffective() => _isForcedOffline() || _isNetworkDisconnected;

  Future<void> _initConnectivityTracking() async {
    try {
      final initial = await _sharedConnectivity.checkConnectivity();
      _applyConnectivityResults(initial, rebuild: false);
    } catch (_) {}
    if (_isStopping) return;
    _connectivitySub = _sharedConnectivity.onConnectivityChanged.listen(
      (results) => _applyConnectivityResults(results, rebuild: true),
    );
  }

  void _applyConnectivityResults(
    List<ConnectivityResult> results, {
    required bool rebuild,
  }) {
    final disconnected =
        results.isEmpty ||
        (results.length == 1 && results.contains(ConnectivityResult.none));
    if (disconnected == _isNetworkDisconnected) return;
    _isNetworkDisconnected = disconnected;
    if (rebuild) {
      _transitions.rebuildControls();
      _notifyAndroidAutoParents(const [
        AaMediaId.library,
        AaMediaId.ytmLibrary,
        AaMediaId.suggested,
      ]);
      if (!disconnected) {
        unawaited(
          _ytmLikeController.checkCurrentSongLiked(mediaItem.valueOrNull),
        );
      }
    }
  }

  /// Called when Settings offline mode turns on mid-session.
  ///
  /// Keeps the current track playing (stream or download). Subsequent
  /// skips / auto-advance enforce downloads-only via [skipToQueueItem] and
  /// [TrackTransitionCoordinator] — no queue prune, no mid-track interrupt.
  Future<void> onForcedOfflineActivated() async {
    // Prefetch / resolve already honor isForcedOffline on the next look-ahead.
    // In-flight transparent cache writes are cancelled so we stop touching the
    // network for upcoming tracks while the current one finishes.
    final playlist = _engine.state.playlist;
    final index = playlist.index;
    for (var i = 0; i < playlist.medias.length; i++) {
      if (i == index) continue;
      final item = playlist.medias[i].mediaItem;
      if (item == null) continue;
      final videoId = QueueTrack.fromMediaItem(item).videoId;
      if (videoId.isNotEmpty) {
        MediaCacheService.instance.cancelDownload(videoId);
      }
    }
  }

  /// Stops playback when offline mode cannot play [videoId] (not a download).
  Future<void> _stopForForcedOfflineUnplayable({
    required String videoId,
    required String title,
  }) async {
    _intent.setUserWantsPlaying(false);
    await _engine.stop();
    _recoveryController.reportPlayError(
      videoId,
      title,
      kind: PlayErrorKind.network,
      skippedToNext: false,
    );
  }

  /// After an auto-advance (or index change) in offline mode: keep playing only
  /// if the new current slot is a library download (resolve from DB if needed).
  Future<void> _enforceForcedOfflineAt(int index) async {
    if (!(_prefs.getBool(kOfflineModeKey) ?? false)) return;
    final playlist = _engine.state.playlist;
    if (index < 0 || index >= playlist.medias.length) return;
    if (_engine.state.playlist.index != index) return;

    final media = playlist.medias[index];
    final item = media.mediaItem;
    if (item == null) return;
    final track = QueueTrack.fromMediaItem(item);
    final videoId = track.videoId;
    final title = item.title;
    final stayPaused = _offlineSkipStayPaused;
    _offlineSkipStayPaused = false;

    String fileUrl;
    try {
      // Always go through the single playback URL entry point.
      fileUrl = await _playVideoIdUseCase.resolveUrl(videoId);
    } catch (_) {
      if (_engine.state.playlist.index != index) return;
      await _stopForForcedOfflineUnplayable(videoId: videoId, title: title);
      return;
    }

    if (_engine.state.playlist.index != index) return;

    final engineUri = _engine.state.playlist.medias[index].uri;
    final engineIsDownloadFile =
        engineUri.startsWith('file://') &&
        !MediaCacheService.isMediaCacheUri(engineUri);
    final needsSwap = !engineIsDownloadFile || engineUri != fileUrl;

    if (needsSwap) {
      final updatedItem = track
          .copyWith(url: fileUrl, needsUrl: false)
          .toMediaItem(item);
      await _queueController.replaceAt(
        index,
        _queueController.toMedia(updatedItem),
      );
      if (_engine.state.playlist.index != index) return;
      await _engine.jump(index);
    }

    // Natural auto-advance often clears [userWantsPlaying] on a brief
    // playing=false gap; still resume when the next slot is a download.
    // Explicit pause + skip sets [stayPaused] so we leave the player paused.
    if (stayPaused) return;
    if (!_engine.state.playing) {
      _intent.setUserWantsPlaying(true);
      await play();
    }
  }

  Future<void> _persistPlaybackPointer() async {
    // During cold restore, engine seek is async: endResolving used to
    // persist position 0 and wipe the just-restored pointer before seek landed.
    if (_restoreController.isRestoring) return;

    final playlist = _engine.state.playlist;
    final index = playlist.index;
    if (index < 0) return;
    String? videoId;
    if (index < playlist.medias.length) {
      final item = playlist.medias[index].mediaItem;
      if (item != null) {
        videoId = QueueTrack.fromMediaItem(item).videoId;
      }
    }
    await _queueRepo.persistPlaybackPointer(
      currentIndex: index,
      videoId: videoId,
      position: _isCastConnected()
          ? (_castController.lastCastPosition ?? _engine.state.position)
          : _engine.state.position,
    );
  }

  bool _isStopping = false;

  /// What the user wants playback to be doing, as opposed to what the engine is
  /// doing. See [PlaybackIntentController] for the full truth table.
  final PlaybackIntentController _intent = PlaybackIntentController();

  Stream<PlayErrorEvent> get onPlayError => _recoveryController.onPlayError;

  static Future<bool> _neverSignedIn() async => false;

  SonoraAudioHandler({
    required MusicRepository musicRepo,
    required LibraryRepository libraryRepo,
    required PlayVideoIdUseCase playVideoIdUseCase,
    required this._streamDatasource,
    required this._prefs,
    required this._queueRepo,
    this._proxyServer,
    Future<bool> Function()? isYtmSignedIn,
    AskStorageRepository? askStorageRepo,
    LlmCompletionRepository? llmCompletionRepo,
  }) : _playVideoIdUseCase = playVideoIdUseCase,
       _isYtmSignedIn = isYtmSignedIn ?? _neverSignedIn {
    _startRadioUseCase = StartRadioUseCase(musicRepo, playVideoIdUseCase);

    _likeController = LikeController(
      libraryRepo: libraryRepo,
      onLikeChanged: () => _transitions.rebuildControls(),
    );

    _ytmLikeController = YtmLikeController(
      musicRepo: musicRepo,
      isYtmSignedIn: _isYtmSignedIn,
      isOffline: _isOfflineEffective,
      onStateChanged: () => _transitions.rebuildControls(),
      onMutation: _emitYtmMutation,
      onNotifyChildrenChanged: (parentId) {
        if (parentId == AaMediaId.ytmLikedSongs) {
          _browserController.invalidateYtmLibrary(likedSongs: true);
        }
        _notifyAndroidAutoParents([parentId]);
      },
    );

    _equalizerController = EqualizerController(
      equalizer: _engine.androidEqualizer,
    );

    _queueController = QueueController(
      engine: _engine,
      queueRepo: _queueRepo,
      getQueue: () => queue.value,
      getShuffleMode: () => playbackState.value.shuffleMode,
      getRepeatMode: () => playbackState.value.repeatMode,
      updateQueueStream: (items) => queue.add(items),
      proxyServer: _proxyServer,
      isForcedOffline: () => _prefs.getBool(kOfflineModeKey) ?? false,
      streamAudioQuality: MediaQuality.fromStorage(
        readStreamAudioQualityPref(_prefs),
      ),
    );

    _queueController.onResolvingIdle = () {
      unawaited(_persistPlaybackPointer());
    };

    // After QueueController so userQueue/upNextQueue callbacks are valid.
    _browserController = AndroidAutoBrowserController(
      musicRepo: musicRepo,
      libraryRepo: libraryRepo,
      playVideoIdUseCase: playVideoIdUseCase,
      connectivity: _sharedConnectivity,
      isForcedOffline: () => _prefs.getBool(kOfflineModeKey) ?? false,
      isYtmSignedIn: _isYtmSignedIn,
      onYtmMutation: _emitYtmMutation,
      prefs: _prefs,
      askStorageRepo: askStorageRepo,
      llmCompletionRepo: llmCompletionRepo,
      userQueue: () => _queueController.userQueue,
      upNextQueue: () => _queueController.upNextQueue,
      currentMediaItem: () => mediaItem.valueOrNull,
      awaitReady: () => _restoreController.awaitReady(),
      playNow: (items, {int initialIndex = 0, bool Function()? shouldAbort}) =>
          playNow(items, initialIndex: initialIndex, shouldAbort: shouldAbort),
      resumePlayback: play,
      downloadFileExists: (path) => File(path).exists(),
    );

    _headlessCoordinator = HeadlessSessionCoordinator(
      libraryRepo: libraryRepo,
      startRadioUseCase: _startRadioUseCase,
      prefs: _prefs,
      isRestoring: () => _restoreController.isRestoring,
      isOffline: _isOfflineEffective,
      getQueue: () => queue.value,
      getCurrentIndex: () => _engine.state.playlist.index,
      getUpNextStartIndex: () => _queueController.upNextStartIndex,
      getRepeatMode: () => playbackState.value.repeatMode,
      appendUpNext: appendUpNext,
      skipToQueueItem: skipToQueueItem,
      play: play,
    );

    // Volume must be constructed before cast so CastPlaybackController can
    // receive it; isCastConnected is late-bound and safe once cast is assigned.
    _volumeController = PlaybackVolumeController(
      engine: _engine,
      isCastConnected: () =>
          _castController.castState?.connectionState ==
          CastConnectionState.connected,
    );
    _castController = CastPlaybackController(
      engine: _engine,
      volumeController: _volumeController,
      playVideoIdUseCase: _playVideoIdUseCase,
      userWantsPlaying: () => _intent.userWantsPlaying,
      currentMediaItem: () => mediaItem.value,
      lanCastUrl: _queueController.lanCastUrlFor,
    );
    _statePublisher = PlaybackStatePublisher(
      engine: _engine,
      getPlaybackState: () => playbackState.value,
      setPlaybackState: (state) => playbackState.add(state),
      isRestoring: () => _restoreController.isRestoring,
      isResolving: () => _queueController.isResolvingItem,
      savedPosition: () => _restoreController.savedPosition,
      isLiked: () => _likeController.isCurrentSongLiked,
      isYtmSignedIn: () => _ytmLikeController.isSignedIn,
      isYtmLiked: () => _ytmLikeController.isCurrentSongLiked,
      isCurrentEpisode: () => _likeController.isCurrentEpisode,
      isOffline: _isOfflineEffective,
      onBecameReady: () => _recoveryController.resetRetryCount(),
      isCastConnected: _isCastConnected,
      isCastSessionPlaying: () => _castController.isRemotePlaying,
      castPosition: () => _castController.lastCastPosition,
    );
    _castController.onTransportChanged = _onCastTransportChanged;
    _castController.onCastPosition = _onCastPosition;
    _castController.onCastDuration = _onCastDuration;
    _castController.onInterruptionPause = _pause;
    _castController.onInterruptionResume = play;
    _castController.onRemoteTrackEnded = _onCastRemoteEnded;
    _skipNavigator = SkipNavigator();
    _urlResolver = TrackUrlResolver(
      engine: _engine,
      playVideoIdUseCase: _playVideoIdUseCase,
      streamDatasource: _streamDatasource,
      queueController: _queueController,
      volumeController: _volumeController,
      statePublisher: _statePublisher,
      isCastConnected: () =>
          _castController.castState?.connectionState ==
          CastConnectionState.connected,
      userWantsPlaying: () => _intent.userWantsPlaying,
      isStopping: () => _isStopping,
      isRestoring: () => _restoreController.isRestoring,
      requestPlay: play,
      onResolveFailed: (videoId, title, kind) => _recoveryController
          .handlePlaybackConnectionFailure(videoId, title, kind: kind),
      emitMediaItem: (item) => mediaItem.add(item),
      setPausedForConnection: (v) => _castController.pausedForConnection = v,
      castMedia:
          ({
            required String url,
            required String title,
            String? videoId,
            String? artist,
            String? album,
            String? artworkUrl,
          }) => _castResolvedMedia(
            url: url,
            title: title,
            videoId: videoId,
            artist: artist,
            album: album,
            artworkUrl: artworkUrl,
          ),
      waitForCastPlaying: () async {
        await _castController.waitForCastSessionState(
          _castController.castService!,
          SessionState.playing,
        );
      },
      castPause: () async {
        await _castController.castService?.pause();
      },
      isForcedOffline: () => _prefs.getBool(kOfflineModeKey) ?? false,
    );
    _recoveryController = PlaybackRecoveryController(
      engine: _engine,
      playVideoIdUseCase: _playVideoIdUseCase,
      queueController: _queueController,
      volumeController: _volumeController,
      statePublisher: _statePublisher,
      urlResolver: _urlResolver,
      connectivity: _sharedConnectivity,
      isForcedOffline: () => _prefs.getBool(kOfflineModeKey) ?? false,
      userWantsPlaying: () => _intent.userWantsPlaying,
      isStopping: () => _isStopping,
      requestPlay: play,
      skipToQueueItem: skipToQueueItem,
      isCastConnected: () =>
          _castController.castState?.connectionState ==
          CastConnectionState.connected,
      setPausedForConnection: (v) => _castController.pausedForConnection = v,
      castMedia:
          ({
            required String url,
            required String title,
            String? videoId,
            String? artist,
            String? album,
            String? artworkUrl,
          }) => _castResolvedMedia(
            url: url,
            title: title,
            videoId: videoId,
            artist: artist,
            album: album,
            artworkUrl: artworkUrl,
          ),
      waitForCastPlaying: () async {
        await _castController.waitForCastSessionState(
          _castController.castService!,
          SessionState.playing,
        );
      },
      castPause: () async {
        await _castController.castService?.pause();
      },
    );
    _restoreController = PlaybackRestoreController(
      engine: _engine,
      prefs: _prefs,
      queueRepo: _queueRepo,
      queueController: _queueController,
      urlResolver: _urlResolver,
      statePublisher: _statePublisher,
      playVideoIdUseCase: _playVideoIdUseCase,
      setUserWantsPlaying: _intent.setUserWantsPlaying,
      emitMediaItem: (item) => mediaItem.add(item),
      applyShuffleMode: (shuffleMode) async {
        await _engine.setShuffle(shuffleMode == AudioServiceShuffleMode.all);
        _statePublisher.updateState(
          (s) => s.copyWith(shuffleMode: shuffleMode),
        );
      },
      applyRepeatMode: (repeatMode) async {
        final engineRepeat = switch (repeatMode) {
          AudioServiceRepeatMode.none => EngineRepeatMode.none,
          AudioServiceRepeatMode.one => EngineRepeatMode.one,
          AudioServiceRepeatMode.all ||
          AudioServiceRepeatMode.group => EngineRepeatMode.all,
        };
        await _engine.setRepeatMode(engineRepeat);
        _statePublisher.updateState((s) => s.copyWith(repeatMode: repeatMode));
      },
      updateQueueStream: (items) => queue.add(items),
      setIsStopping: (v) => _isStopping = v,
      onRestoreReady: _notifyAndroidAutoResumption,
    );
    _playlistOpener = PlaylistOpenCoordinator(
      engine: _engine,
      queueController: _queueController,
      queueRepo: _queueRepo,
      volumeController: _volumeController,
      statePublisher: _statePublisher,
      intent: _intent,
      playVideoIdUseCase: _playVideoIdUseCase,
      emitQueue: (items) => queue.add(items),
      isStopping: () => _isStopping,
      setIsStopping: (v) => _isStopping = v,
      log: dev.log,
    );
    _transitions = TrackTransitionCoordinator(
      engine: _engine,
      intent: _intent,
      queueController: _queueController,
      skipNavigator: _skipNavigator,
      statePublisher: _statePublisher,
      queueRepo: _queueRepo,
      recoveryController: () => _recoveryController,
      likeController: _likeController,
      ytmLikeController: _ytmLikeController,
      castController: () => _castController,
      urlResolver: _urlResolver,
      volumeController: _volumeController,
      currentMediaItem: () => mediaItem.value,
      emitMediaItem: (item) => mediaItem.add(item),
      isStopping: () => _isStopping,
      isRestoring: () => _restoreController.isRestoring,
      isShuffleAll: () =>
          playbackState.value.shuffleMode == AudioServiceShuffleMode.all,
      isRepeatOne: () =>
          playbackState.value.repeatMode == AudioServiceRepeatMode.one,
      isOffline: _isOfflineEffective,
      skipToNext: skipToNext,
      skipToQueueItem: skipToQueueItem,
      isForcedOffline: _isForcedOffline,
      enforceForcedOfflineAt: _enforceForcedOfflineAt,
      onTrackChanged: (item) {
        if (!QueueTrack.fromMediaItem(item).isEpisode &&
            _engine.state.rate != 1.0) {
          unawaited(setSpeed(1.0));
        }
        unawaited(_headlessCoordinator.onTrackChanged(item));
      },
    );

    unawaited(_initConnectivityTracking());
    unawaited(_ytmLikeController.refreshSessionState(mediaItem.valueOrNull));
    unawaited(JustAudioPlaybackEngine.configureSession());
    unawaited(_castController.listenForAudioInterruptions());
    _transitions.setupListeners();
    _recoveryController.startListening();
    _headlessPlayErrorSub = _recoveryController.onPlayError.listen((event) {
      if (event.skippedToNext) return;
      final l10n = resolveAaL10n();
      final msg = event.kind == PlayErrorKind.network
          ? l10n.aaErrorOffline
          : l10n.aaErrorPlaybackFailed;
      _statePublisher.updateState((s) => s.copyWith(errorMessage: msg));
    });
    _headlessPlayingSub = _engine.playingStream.listen((playing) {
      if (playing &&
          _statePublisher.getProcessingState() == AudioProcessingState.ready) {
        unawaited(
          _headlessCoordinator.maybePrefetchUpNext(mediaItem.valueOrNull),
        );
      }
    });
    _headlessCompletedSub = _engine.completedStream.listen((completed) {
      if (!completed) return;
      final idx = _engine.state.playlist.index;
      final len = _engine.state.playlist.medias.length;
      if (len > 0 && idx >= len - 1) {
        unawaited(
          _headlessCoordinator.fetchUpNextAndAdvance(mediaItem.valueOrNull),
        );
      }
    });
    _engineUiPosSub = _engine.positionStream.listen((pos) {
      if (_isCastConnected()) return;
      if (!_uiPosition.isClosed) _uiPosition.add(pos);
    });
    _engineUiDurSub = _engine.durationStream.listen((d) {
      if (_isCastConnected()) return;
      if (!_uiDuration.isClosed) {
        _uiDuration.add(d == Duration.zero ? null : d);
      }
    });
    unawaited(_restoreController.ensureReady());

    // Inizializza l'equalizzatore all'avvio in base alle impostazioni persistite
    final eqEnabled = _prefs.getBool(kEqualizerEnabledKey) ?? false;
    final eqGainsStr =
        _prefs.getStringList(kEqualizerGainsKey) ??
        ['0.0', '0.0', '0.0', '0.0', '0.0'];
    final eqGains = eqGainsStr.map((s) => double.tryParse(s) ?? 0.0).toList();
    unawaited(
      _equalizerController.setEqualizer(enabled: eqEnabled, gains: eqGains),
    );
  }

  Future<void> updateCastState(
    CastState state,
    SonoraCastService service,
  ) async {
    if (state.connectionState == CastConnectionState.connected) {
      await _proxyServer?.enableLanCast();
    }
    await _castController.updateCastState(state, service);
    if (state.connectionState == CastConnectionState.disconnected ||
        state.connectionState == CastConnectionState.error) {
      await _proxyServer?.disableLanCast();
    }
  }

  Future<void> setEqualizer({
    required bool enabled,
    required List<double> gains,
  }) async {
    await _equalizerController.setEqualizer(enabled: enabled, gains: gains);
  }

  /// Stream of [RestoreStatus] changes. [PlayerNotifier] subscribes here to
  /// drive the shimmer / loading UI and block interactive controls.
  Stream<RestoreStatus> get restoreStatusStream =>
      _restoreController.restoreStatusStream;

  /// The current restore status (synchronous read for initial state).
  RestoreStatus get currentRestoreStatus =>
      _restoreController.currentRestoreStatus;

  /// The playback position restored from disk.  Available as soon as
  /// [RestoreStatus.restoring] is emitted; used by [PlayerNotifier] to
  /// pre-populate the seek bar before the player has actually seeked.
  Duration get savedPosition => _restoreController.savedPosition;

  bool _isCastConnected() =>
      _castController.castState?.connectionState ==
      CastConnectionState.connected;

  void _onCastTransportChanged() {
    if (_isCastConnected()) {
      final remote = _castController.remoteSessionState;
      if (remote == SessionState.playing) {
        _intent.onPlayAccepted();
      } else if (remote == SessionState.paused) {
        _intent.onPauseApplied();
      }
    }
    _statePublisher.invalidate();
    _statePublisher.updatePlaybackState();
  }

  void _onCastPosition(Duration pos) {
    if (!_uiPosition.isClosed) _uiPosition.add(pos);
    _statePublisher.handlePositionTick(pos);
  }

  void _onCastDuration(Duration d) {
    if (d > Duration.zero && !_uiDuration.isClosed) {
      _uiDuration.add(d);
    }
  }

  void _onCastRemoteEnded() {
    if (!_isCastConnected() || !_intent.userWantsPlaying) return;

    final repeat = playbackState.value.repeatMode;
    if (repeat == AudioServiceRepeatMode.one) {
      final item = mediaItem.value;
      final state = _castController.castState;
      final service = _castController.castService;
      if (item != null && state != null && service != null) {
        unawaited(
          _castController.castSong(
            item,
            state,
            service,
            startPosition: Duration.zero,
          ),
        );
      }
      return;
    }

    final len = _engine.state.playlist.medias.length;
    final index = _engine.state.playlist.index;
    final shuffle =
        playbackState.value.shuffleMode == AudioServiceShuffleMode.all;
    final repeatAll =
        repeat == AudioServiceRepeatMode.all ||
        repeat == AudioServiceRepeatMode.group;
    if (len == 0) return;
    if (index >= len - 1 && !shuffle && !repeatAll) {
      _statePublisher.updateState(
        (s) => s.copyWith(
          processingState: AudioProcessingState.completed,
          playing: false,
        ),
      );
      return;
    }
    unawaited(skipToNext());
  }

  Stream<Duration?> get durationStream => _uiDuration.stream;

  Stream<Duration> get positionStream => _uiPosition.stream;

  double get userVolume => _volumeController.userVolume;

  bool get isMuted => _volumeController.isMuted;

  Stream<({double volume, bool muted})> get volumeStream =>
      _volumeStream.stream;

  void setUserVolume(double volume) {
    _volumeController.setUserVolume(volume);
    if (!_volumeStream.isClosed) {
      _volumeStream.add((
        volume: _volumeController.userVolume,
        muted: _volumeController.isMuted,
      ));
    }
  }

  void setMuted(bool muted) {
    _volumeController.setMuted(muted);
    if (!_volumeStream.isClosed) {
      _volumeStream.add((
        volume: _volumeController.userVolume,
        muted: _volumeController.isMuted,
      ));
    }
  }

  void toggleMute() => setMuted(!_volumeController.isMuted);

  Future<void> toggleCurrentLike() => _toggleCurrentLike();

  @override
  Future<void> play() async {
    _intent.onPlayAccepted();
    _isStopping = false;
    _castController.cancelResumeOnInterruptionEnd();

    if (!_engine.state.playing) {
      _statePublisher.updateState(
        (s) => s.copyWith(processingState: AudioProcessingState.buffering),
      );
    }

    // Align MediaSession / Android Auto play with opening the phone UI:
    // [ensureReady] refreshes a stale stream URL while the process is still
    // alive (warm path). [awaitReady] alone only waits if a restore is already
    // in flight. Keep [clearPauseTimestamp] after that so the idle-staleness
    // check can still see the last pause time.
    await _restoreController.ensureReady();
    await _restoreController.awaitReady();
    _restoreController.clearPauseTimestamp();

    if (_isCastConnected()) {
      // just_audio is paused while casting, so it will not activate the
      // session. audio_session documents setActive(true) for that case.
      await _castController.activateAudioSession();
      await _castController.castService?.play();
      return;
    }
    await _engine.play();
  }

  /// AA/AAOS call this when the media source becomes active. Native audio_service
  /// activates the MediaSession first; we finish restore and publish paused
  /// metadata so the now-playing chrome appears without requiring a browse tap.
  @override
  Future<void> prepare() async {
    await _restoreController.awaitReady();
    final playlist = _engine.state.playlist;
    final idx = playlist.index;
    if (mediaItem.valueOrNull == null &&
        idx >= 0 &&
        idx < playlist.medias.length) {
      final item = playlist.medias[idx].mediaItem;
      if (item != null) {
        mediaItem.add(item);
      }
    }
    _statePublisher.invalidate();
    _statePublisher.updatePlaybackState();
  }

  void _notifyAndroidAutoResumption() =>
      _notifyAndroidAutoParents(const ['recent']);

  void _notifyAndroidAutoParents(Iterable<String> parentIds) {
    if (!isAndroid) return;
    for (final parentId in parentIds.toSet()) {
      unawaited(
        AudioServicePlatform.instance
            .notifyChildrenChanged(
              NotifyChildrenChangedRequest(parentMediaId: parentId),
            )
            .catchError((Object e) {
              dev.log('[AA] notifyChildrenChanged($parentId) failed: $e');
            }),
      );
    }
  }

  @override
  Future<void> pause() async {
    _castController.cancelResumeOnInterruptionEnd();
    await _pause();
    _statePublisher.invalidate();
    _statePublisher.updatePlaybackState();
  }

  Future<void> _pause() async {
    _intent.onPauseApplied();
    _restoreController.markPaused();
    await _engine.pause();
    if (_castController.castState?.connectionState ==
        CastConnectionState.connected) {
      await _castController.castService?.pause();
    }
    await _prefs.setInt(
      'last_pause_timestamp',
      DateTime.now().millisecondsSinceEpoch,
    );
    await _persistPlaybackPointer();
  }

  @override
  Future<void> stop() async {
    _intent.onStop();
    _restoreController.markPaused();
    if (_castController.castState?.connectionState ==
        CastConnectionState.connected) {
      try {
        await _castController.castService?.disconnect();
      } catch (_) {}
    }
    _castController.cancelResumeOnInterruptionEnd();
    await _prefs.setInt(
      'last_pause_timestamp',
      DateTime.now().millisecondsSinceEpoch,
    );
    await _persistPlaybackPointer();
    _isStopping = true;
    _urlResolver.cancelLookahead();
    _volumeController.endTransitionMute();
    await _engine.stop();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) async {
    await _engine.seek(position);
    _statePublisher.updateState((s) => s, forcePosition: position);
    if (_castController.castState?.connectionState ==
        CastConnectionState.connected) {
      await _castController.castService?.seek(position);
    }
  }

  @override
  Future<void> skipToNext() async {
    await _restoreController.awaitReady();

    final len = _engine.state.playlist.medias.length;
    if (len == 0) return;

    final currentIndex = _engine.state.playlist.index;
    final currentTarget = _skipNavigator.resolveCurrentTarget(
      currentIndex,
      len,
    );
    final shuffle =
        playbackState.value.shuffleMode == AudioServiceShuffleMode.all;
    final repeatAll =
        playbackState.value.repeatMode == AudioServiceRepeatMode.all ||
        playbackState.value.repeatMode == AudioServiceRepeatMode.group;
    final nextIndex = SkipNavigator.computeNextIndex(
      length: len,
      currentTarget: currentTarget,
      shuffle: shuffle,
      repeatAll: repeatAll,
    );

    _skipNavigator.targetSkipIndex = nextIndex;
    await skipToQueueItem(nextIndex);
  }

  @override
  Future<void> skipToPrevious() async {
    await _restoreController.awaitReady();

    final len = _engine.state.playlist.medias.length;
    if (len == 0) return;

    // Standard behavior: if we've played more than 3 seconds of the current track,
    // "skip previous" just restarts the current track. While casting, the local
    // engine is paused at 0, so use the remote position.
    final position = _isCastConnected()
        ? (_castController.lastCastPosition ?? _engine.state.position)
        : _engine.state.position;
    if (position.inSeconds >= 3) {
      await seek(Duration.zero);
      return;
    }

    final currentIndex = _engine.state.playlist.index;
    final currentTarget = _skipNavigator.resolveCurrentTarget(
      currentIndex,
      len,
    );
    final shuffle =
        playbackState.value.shuffleMode == AudioServiceShuffleMode.all;
    final repeatAll =
        playbackState.value.repeatMode == AudioServiceRepeatMode.all ||
        playbackState.value.repeatMode == AudioServiceRepeatMode.group;
    final historyIndex = shuffle ? _skipNavigator.popHistory() : null;
    final prevIndex = SkipNavigator.computePreviousIndex(
      length: len,
      currentTarget: currentTarget,
      shuffle: shuffle,
      repeatAll: repeatAll,
      historyIndex: historyIndex,
    );

    // If the calculated previous index is the same as the current one
    // (e.g. at the start of the queue with repeat-all off), just restart.
    if (prevIndex == currentIndex) {
      await seek(Duration.zero);
      return;
    }

    _skipNavigator.targetSkipIndex = prevIndex;
    _skipNavigator.beginBackward();
    try {
      await skipToQueueItem(prevIndex);
    } finally {
      _skipNavigator.endBackward();
    }
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    await _restoreController.awaitReady();

    final playlist = _engine.state.playlist;
    if (index < 0 || index >= playlist.medias.length) return;

    // Remember pause intent before the jump so offline enforce does not resume.
    _offlineSkipStayPaused = !_intent.userWantsPlaying;

    _volumeController.prepareTransitionMute();

    try {
      final currentIndex = playlist.index;
      if (playbackState.value.shuffleMode == AudioServiceShuffleMode.all &&
          currentIndex >= 0 &&
          currentIndex != index &&
          !_skipNavigator.isGoingBackward) {
        _skipNavigator.recordForwardSkip(currentIndex);
      }

      var media = playlist.medias[index];
      var item = media.mediaItem;
      var track = item != null ? QueueTrack.fromMediaItem(item) : null;

      // Offline mode: only the target track may play, and only if resolveUrl
      // returns a library download (throws otherwise). Do not hunt further.
      if (_prefs.getBool(kOfflineModeKey) ?? false) {
        final videoId = track?.videoId ?? item?.id ?? '';
        final title = item?.title ?? 'Track';
        if (videoId.isEmpty) {
          _offlineSkipStayPaused = false;
          _volumeController.endTransitionMute();
          await _stopForForcedOfflineUnplayable(videoId: '', title: title);
          return;
        }
        try {
          final url = await _playVideoIdUseCase.resolveUrl(videoId);
          final base = track ?? QueueTrack.fromMediaItem(item!);
          final updatedItem = base
              .copyWith(url: url, needsUrl: false)
              .toMediaItem(item!);
          await _queueController.replaceAt(
            index,
            _queueController.toMedia(updatedItem),
          );
          media = _engine.state.playlist.medias[index];
          item = media.mediaItem;
          track = item != null ? QueueTrack.fromMediaItem(item) : null;
        } catch (_) {
          _offlineSkipStayPaused = false;
          _volumeController.endTransitionMute();
          await _stopForForcedOfflineUnplayable(videoId: videoId, title: title);
          return;
        }
      }

      // Proxy/file URIs are already playable even when extras still say
      // needsUrl. Waiting on YouTube resolve here is what made shuffled
      // skips take 1–2s — lookahead only prefetches sequential +1/+2/+3.
      final mustResolveBeforeJump =
          track?.needsUrl == true && isPlaceholderAudioUri(media.uri);

      if (mustResolveBeforeJump) {
        _statePublisher.updateState(
          (s) => s.copyWith(processingState: AudioProcessingState.buffering),
        );
        await _urlResolver.resolveSinglePendingItem(
          index,
          treatAsCurrent: true,
        );

        // Verify the resolve actually produced a playable URI before
        // jumping. On failure the engine is still on the dummy placeholder —
        // jumping there would leave playback silently doing nothing.
        final refreshed = _engine.state.playlist;
        final refreshedMedia = index < refreshed.medias.length
            ? refreshed.medias[index]
            : null;
        if (refreshedMedia == null ||
            isPlaceholderAudioUri(refreshedMedia.uri)) {
          _offlineSkipStayPaused = false;
          _volumeController.endTransitionMute();
          // Resolve failed while playlist.index may still be the previous
          // track (treatAsCurrent resolve before jump), so the resolver's
          // onResolveFailed path may not run. Advance past this index and
          // emit a single PlayErrorEvent from advancePastUnplayable.
          await _recoveryController.advancePastUnplayable(
            index,
            videoId: track?.videoId ?? item?.id ?? '',
            title: item?.title ?? '',
            kind: _urlResolver.lastResolveFailureKind ?? PlayErrorKind.unknown,
          );
          return;
        }
      }

      await _engine.jump(index);
      // If the user wanted playback but the player is still paused after the
      // jump (e.g., tap an item while paused), resume — but only when not in
      // cast mode, since castSong (fired from _onPlaylistChanged) owns resumption.
      if (_intent.userWantsPlaying &&
          !_engine.state.playing &&
          _castController.castState?.connectionState !=
              CastConnectionState.connected) {
        await play();
      }
    } catch (e) {
      _offlineSkipStayPaused = false;
      _volumeController.endTransitionMute();
      rethrow;
    }
  }

  void setCrossfadeDuration(Duration duration) {
    _volumeController.setCrossfadeDuration(duration);
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    final enabled = shuffleMode == AudioServiceShuffleMode.all;
    await _engine.setShuffle(enabled);
    if (shuffleMode == AudioServiceShuffleMode.none) {
      _skipNavigator.clearHistory();
    }
    _statePublisher.updateState((s) => s.copyWith(shuffleMode: shuffleMode));
    unawaited(_queueRepo.persistPlaybackModes(shuffleMode: shuffleMode));
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    final engineRepeat = switch (repeatMode) {
      AudioServiceRepeatMode.none => EngineRepeatMode.none,
      AudioServiceRepeatMode.one => EngineRepeatMode.one,
      AudioServiceRepeatMode.all ||
      AudioServiceRepeatMode.group => EngineRepeatMode.all,
    };
    await _engine.setRepeatMode(engineRepeat);
    _statePublisher.updateState((s) => s.copyWith(repeatMode: repeatMode));
    unawaited(_queueRepo.persistPlaybackModes(repeatMode: repeatMode));
  }

  // ── Queue getters (delegated to QueueController) ──────────────────────────

  /// Public read-only view of the current playlist, exposed for
  /// integrations (Android Auto, Cast) that need to inspect the queue
  /// without modifying it.
  List<MediaItem> get currentQueue => _queueController.currentQueue;

  /// User-queue portion of the current playlist (items not tagged as
  /// upnext). Single source of truth for the User/UpNext split used by
  /// the UI and Android Auto.
  List<MediaItem> get userQueue => _queueController.userQueue;

  /// Autoplay "Up Next" portion of the current playlist.
  List<MediaItem> get upNextQueue => _queueController.upNextQueue;

  // ── Queue section helpers (delegated to QueueController) ──────────────────

  static QueueSection sectionOf(MediaItem item) =>
      QueueController.sectionOf(item);

  static bool isUpNext(MediaItem item) => QueueController.isUpNext(item);

  void invalidateBrowserCache() => _browserController.invalidateCache();

  void onYtmSessionChanged() {
    _browserController.invalidateCache();
    unawaited(_ytmLikeController.refreshSessionState(mediaItem.valueOrNull));
    _notifyAndroidAutoParents(const [
      AaMediaId.library,
      AaMediaId.ytmLibrary,
      AaMediaId.ytmLikedSongs,
      AaMediaId.ytmPlaylists,
      AaMediaId.ytmAlbums,
      AaMediaId.ytmArtists,
      AaMediaId.ytmPodcasts,
      AaMediaId.suggested,
    ]);
  }

  void onOfflineModeSettingChanged() {
    _transitions.rebuildControls();
    if (!_isOfflineEffective()) {
      unawaited(
        _ytmLikeController.checkCurrentSongLiked(mediaItem.valueOrNull),
      );
    }
    _notifyAndroidAutoParents(const [
      AaMediaId.library,
      AaMediaId.ytmLibrary,
      AaMediaId.suggested,
    ]);
  }

  void notifyYtmSongLikeChanged(String videoId, bool isLiked) {
    _ytmLikeController.applyExternalLike(videoId, isLiked);
    _browserController.invalidateYtmLibrary(likedSongs: true);
    _notifyAndroidAutoParents(const [AaMediaId.ytmLikedSongs]);
  }

  void notifyYtmCollectionChanged({
    Iterable<String>? browseIds,
    String? playlistId,
    String? collectionId,
    bool? isSaved,
    String? artistId,
    Iterable<String>? artistIds,
    bool? isSubscribed,
  }) {
    if (collectionId != null && isSaved != null) {
      _browserController.setYtmCollectionSavedOverride(collectionId, isSaved);
    }
    final allArtistIds = <String>{
      if (artistId != null && artistId.isNotEmpty) artistId,
      if (artistIds != null)
        for (final id in artistIds)
          if (id.isNotEmpty) id,
    };
    if (isSubscribed != null) {
      for (final id in allArtistIds) {
        _browserController.setYtmArtistSubscribedOverride(id, isSubscribed);
      }
    }
    _browserController.invalidateYtmLibrary(browseIds: browseIds);
    final parents = <String>[
      if (playlistId != null && playlistId.isNotEmpty)
        AaMediaId.remotePlaylist(playlistId),
      for (final id in allArtistIds) AaMediaId.artist(id),
      if (browseIds == null || browseIds.contains(feMusicLikedPlaylists))
        AaMediaId.ytmPlaylists,
      if (browseIds == null || browseIds.contains(feMusicLikedAlbums))
        AaMediaId.ytmAlbums,
      if (browseIds == null || browseIds.contains(feMusicLibrarySubscriptions))
        AaMediaId.ytmArtists,
      if (browseIds == null || browseIds.contains(feMusicLibraryPodcasts))
        AaMediaId.ytmPodcasts,
    ];
    _notifyAndroidAutoParents(parents);
  }

  Future<void> ensureUpNextPrefetch() =>
      _headlessCoordinator.maybePrefetchUpNext(mediaItem.valueOrNull);

  Future<void> fetchUpNextAndAdvance() =>
      _headlessCoordinator.fetchUpNextAndAdvance(mediaItem.valueOrNull);

  @override
  Future<void> setSpeed(double speed) async {
    await _engine.setSpeed(speed);
    _statePublisher.updateState((s) => s.copyWith(speed: speed));
    _transitions.rebuildControls();
  }

  Future<void> setQueue(
    List<MediaItem> items, {
    int initialIndex = 0,
    bool Function()? shouldAbort,
  }) {
    _urlResolver.resetSession();
    _headlessCoordinator.resetSession();
    return _playlistOpener.setQueue(
      items,
      initialIndex: initialIndex,
      shouldAbort: shouldAbort,
    );
  }

  Future<void> playNow(
    List<MediaItem> items, {
    int initialIndex = 0,
    bool Function()? shouldAbort,
  }) {
    _urlResolver.resetSession();
    _headlessCoordinator.resetSession();
    // A new play session is an explicit play request — do not inherit a
    // prior "skip while paused" latch from offline enforce.
    _offlineSkipStayPaused = false;
    return _playlistOpener.playNow(
      items,
      initialIndex: initialIndex,
      shouldAbort: shouldAbort,
    );
  }

  Future<void> playNext(MediaItem item) async {
    await _queueController.runBatch(
      () => _queueController.playNext(item),
      isStopping: _isStopping,
      onSettled: () => _statePublisher.updatePlaybackState(),
    );
  }

  @override
  Future<void> addQueueItem(MediaItem mediaItem) async {
    await _queueController.addToQueue(mediaItem);
  }

  Future<void> addToQueue(MediaItem item) async {
    await addQueueItem(item);
  }

  Future<void> addAllToQueue(List<MediaItem> items) async {
    if (items.isEmpty) return;
    await _queueController.runBatch(
      () => _queueController.addAllToQueue(items),
      isStopping: _isStopping,
      onSettled: () => _statePublisher.updatePlaybackState(),
    );
  }

  Future<void> appendUpNext(List<MediaItem> items) async {
    if (items.isEmpty) return;
    await _queueController.runBatch(
      () => _queueController.appendUpNext(items),
      isStopping: _isStopping,
      onSettled: () => _statePublisher.updatePlaybackState(),
    );
  }

  Future<void> replaceUpNext(List<MediaItem> items) async {
    await _queueController.runBatch(
      () => _queueController.replaceUpNext(items),
      isStopping: _isStopping,
      onSettled: () => _statePublisher.updatePlaybackState(),
    );
  }

  /// Removes every item currently tagged as [QueueSection.upnext] from the
  /// underlying engine playlist, leaving the user queue untouched.
  ///
  /// The current playback is preserved (if the current item itself is
  /// upnext, it is left in place to avoid a jarring skip).
  Future<void> _purgeUpNext() async {
    await _queueController.purgeUpNext();
  }

  /// Enables or disables autoplay. When [enabled] is `false`, the current
  /// "Up Next" section is purged from the playlist and the internal
  /// autoplay flag is flipped so subsequent refill attempts are skipped
  /// until the flag is turned back on.
  ///
  /// The flag is held in memory only (PlayerNotifier reads it through
  /// [Settings.autoPlayUpNext] on every refill trigger).
  Future<void> setAutoplayEnabled(bool enabled) async {
    if (!enabled) {
      await _purgeUpNext();
    }
  }

  @override
  Future<void> removeQueueItemAt(int index) async {
    await _queueController.removeAt(index);
  }

  Future<void> clearQueue() async {
    _intent.onQueueCleared();
    _urlResolver.cancelLookahead();
    await _queueController.clear();
    queue.add([]);
  }

  /// Removes every user-queue track (everything not tagged as
  /// [QueueSection.upnext]) from the underlying playlist, preserving the
  /// autoplay "Up Next" section.
  ///
  /// The currently playing track is always kept in place (mirroring
  /// [_purgeUpNext]) so a queue-clear action never interrupts playback.
  Future<void> purgeUserQueue() async {
    await _queueController.purgeUserQueue();
  }

  Future<void> moveQueueItem(int oldIndex, int newIndex) async {
    final len = _engine.state.playlist.medias.length;

    if (oldIndex < 0 || oldIndex >= len) return;
    if (newIndex < 0 || newIndex >= len) return;
    if (oldIndex == newIndex) return;

    // A queue reorder shifts indices; invalidate the pending skip target so
    // the next skipToNext/Prev computes the correct index from scratch.
    _skipNavigator.clearTarget();

    // Guard with resolving state so _onPlaylistChanged suppresses
    // intermediate queue syncs during the move + possible retag.
    await _queueController.runBatch(
      () => _queueController.move(oldIndex, newIndex),
      isStopping: _isStopping,
      onSettled: () => _statePublisher.updatePlaybackState(),
    );
  }

  @override
  Future<void> onTaskRemoved() async {
    _restoreController.markPaused();
    await _prefs.setInt(
      'last_pause_timestamp',
      DateTime.now().millisecondsSinceEpoch,
    );
    await _persistPlaybackPointer();
    _isStopping = true;
    await _engine.stop();
    await super.onTaskRemoved();
  }

  Future<void> persistQueue(List<MediaItem> items) async {
    await _queueRepo.persistQueue(
      items,
      currentIndex: _engine.state.playlist.index,
      shuffleMode: playbackState.value.shuffleMode,
      repeatMode: playbackState.value.repeatMode,
    );
  }

  Future<void> restoreIfNeeded() => _restoreController.ensureReady();

  void dispose() {
    _isStopping = true;
    _urlResolver.cancelLookahead();
    _urlResolver.dispose();
    _recoveryController.dispose();
    _castController.dispose();
    _restoreController.dispose();
    unawaited(_engineUiPosSub?.cancel());
    unawaited(_engineUiDurSub?.cancel());
    unawaited(_headlessPlayErrorSub?.cancel());
    unawaited(_headlessCompletedSub?.cancel());
    unawaited(_headlessPlayingSub?.cancel());
    unawaited(_connectivitySub?.cancel());
    unawaited(_uiPosition.close());
    unawaited(_uiDuration.close());
    unawaited(_volumeStream.close());
    unawaited(_ytmMutationsController.close());
    _engine.dispose();
  }

  // ═══════════════════════════════════════════════════════════════
  //  Android Auto — getChildren (AA browse tree)
  // ═══════════════════════════════════════════════════════════════

  @override
  Future<List<MediaItem>> getChildren(
    String parentMediaId, [
    Map<String, dynamic>? options,
  ]) {
    return _browserController.getChildren(parentMediaId, options);
  }

  // ═══════════════════════════════════════════════════════════════
  //  Android Auto — playFromMediaId
  // ═══════════════════════════════════════════════════════════════

  @override
  Future<void> playFromMediaId(String mediaId, [Map<String, dynamic>? extras]) {
    return _browserController.playFromMediaId(mediaId, extras);
  }

  // ═══════════════════════════════════════════════════════════════
  //  Android Auto — search
  // ═══════════════════════════════════════════════════════════════

  @override
  Future<List<MediaItem>> search(String query, [Map<String, dynamic>? extras]) {
    return _browserController.search(query, extras);
  }

  // ═══════════════════════════════════════════════════════════════
  //  Android Auto — playFromSearch
  // ═══════════════════════════════════════════════════════════════

  @override
  Future<void> playFromSearch(String query, [Map<String, dynamic>? extras]) {
    return _browserController.playFromSearch(query, extras);
  }

  // ═══════════════════════════════════════════════════════════════
  //  Android Auto — setRating
  // ═══════════════════════════════════════════════════════════════

  @override
  Future<void> setRating(Rating rating, [Map<String, dynamic>? extras]) async {
    if (!rating.hasHeart()) return;
    await _toggleCurrentLike();
  }

  Future<void> _toggleCurrentLike() async {
    final item = mediaItem.valueOrNull;
    if (item == null) return;
    final current = _queueController.currentQueue
        .where((it) => it.id == item.id)
        .firstOrNull;
    final resolved = current ?? item;
    final track = QueueTrack.fromMediaItem(resolved);
    final previousLiked = _likeController.isCurrentSongLiked;
    _likeController.toggleOptimistic();
    try {
      if (track.isEpisode) {
        await _likeController.toggleLikedEpisode(
          LikedEpisodeModel(
            videoId: track.videoId,
            name: resolved.title,
            podcastName: resolved.artist ?? resolved.album,
            podcastBrowseId: track.podcastBrowseId,
            thumbnailUrl: resolved.artUri?.toString(),
            durationSec: resolved.duration?.inSeconds,
            date: track.publishDate,
            addedAt: DateTime.now(),
          ),
        );
      } else {
        await _likeController.toggleLikedSong(
          LikedSongModel(
            videoId: track.videoId,
            title: resolved.title,
            artist: resolved.artist ?? 'Unknown Artist',
            artistId: track.artistId,
            albumId: track.albumId,
            artistsJson: track.artistsJson,
            thumbnailUrl: resolved.artUri?.toString(),
            addedAt: DateTime.now(),
            duration: resolved.duration?.inSeconds,
            isVideo: track.isVideo,
            isExplicit: track.isExplicit,
          ),
        );
      }
    } catch (e, st) {
      dev.log(
        '[AudioHandler] Failed to persist local like for ${track.videoId}: $e\n$st',
      );
      _likeController.rollbackOptimistic(
        videoId: track.videoId,
        isEpisode: track.isEpisode,
        previousValue: previousLiked,
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════
  //  Android Auto — customAction
  // ═══════════════════════════════════════════════════════════════

  @override
  Future<dynamic> customAction(
    String name, [
    Map<String, dynamic>? extras,
  ]) async {
    switch (name) {
      case PlayerMediaControls.actionShuffle:
        final current = playbackState.value.shuffleMode;
        final next = current == AudioServiceShuffleMode.none
            ? AudioServiceShuffleMode.all
            : AudioServiceShuffleMode.none;
        await setShuffleMode(next);
        break;

      case PlayerMediaControls.actionRepeat:
        const modes = [
          AudioServiceRepeatMode.none,
          AudioServiceRepeatMode.all,
          AudioServiceRepeatMode.one,
        ];
        final current = playbackState.value.repeatMode;
        final idx = modes.indexOf(current);
        final next = modes[(idx + 1) % modes.length];
        await setRepeatMode(next);
        break;

      case PlayerMediaControls.actionLike:
        await _toggleCurrentLike();
        break;

      case PlayerMediaControls.actionYtmLike:
        await _ytmLikeController.toggleCurrentSongLike(mediaItem.valueOrNull);
        break;

      case PlayerMediaControls.actionStartRadio:
        final item = mediaItem.value;
        if (item != null) {
          await startRadio(item.id);
        }
        break;

      case PlayerMediaControls.actionRewind10:
        final rawBack = _engine.state.position - const Duration(seconds: 10);
        await seek(rawBack.isNegative ? Duration.zero : rawBack);
        break;

      case PlayerMediaControls.actionForward30:
        final dur = _engine.state.duration;
        final rawFwd = _engine.state.position + const Duration(seconds: 30);
        final clamped = dur > Duration.zero && rawFwd > dur ? dur : rawFwd;
        await seek(clamped);
        break;

      case PlayerMediaControls.actionCycleSpeed:
        final nextSpeed = PlayerMediaControls.nextPodcastSpeed(
          _engine.state.rate,
        );
        await setSpeed(nextSpeed);
        break;
    }
    return null;
  }

  Future<void> startRadio(String videoId) async {
    if (_isOfflineEffective()) {
      dev.log('[AudioHandler] startRadio blocked: offline mode');
      return;
    }
    try {
      final result = await _startRadioUseCase.execute(videoId);
      final firstItem = result.firstItem;
      final remaining = _startRadioUseCase.toPendingItems(result.remaining);
      await playNow([firstItem, ...remaining]);
    } catch (e, st) {
      dev.log('[AA] Failed to start radio for videoId $videoId: $e\n$st');
    }
  }
}

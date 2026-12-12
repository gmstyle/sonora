import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter/foundation.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import '../../core/errors/youtube_rate_limited_exception.dart';
import '../../domain/models/media_quality.dart';
import '../datasources/remote/stream_datasource.dart';
import '../datasources/remote/youtube_client_policy.dart';
import 'media_cache_service.dart';
import 'sabr_proxy_session.dart';

/// Local HTTP Proxy Server running on 127.0.0.1.
///
/// Acts as a resilient buffer between just_audio and YouTube Music
/// remote streams. Responsibilities:
/// - Serves locally cached media files directly from disk if available
/// - Supports HTTP Range requests for instant seek/scrubbing
/// - Transparently fetches remote stream URLs via [StreamDatasource]
/// - Retries and auto-refreshes expired YouTube URLs (HTTP 403 / 5xx); on CDN
///   HTTP 429 opens the shared cool-down instead of refreshing the manifest
/// - Caps manifest resolve time so media_kit/mpv does not hang on an open
///   `/stream` request while YouTube is slow or rate-limiting
class LocalAudioProxyServer {
  /// Upper bound for Innertube URL resolve inside `/stream` (same budget as
  /// [PlayVideoIdUseCase.streamUrlTimeout]) so media_kit does not hang.
  static const Duration streamResolveTimeout = Duration(seconds: 40);

  static const int _maxSabrSessions = 2;
  static const int _webRemixClientId = 67;
  static const Set<int> _poTokenClientIds = {1, 2, 67, 75};

  final StreamDatasource _streamDatasource;
  final MediaCacheService _mediaCacheService;
  final bool Function() _isForcedOffline;
  @visibleForTesting
  final Directory? sabrTempDir;
  final Map<String, SabrProxySession> _sabrSessions = {};
  final Map<String, Future<SabrProxySession?>> _primingSabrSessions = {};

  HttpServer? _server;
  HttpServer? _castServer;
  Handler? _handler;
  Uint8List _signingKey = _generateSigningKey();

  static Uint8List _generateSigningKey() {
    final random = Random.secure();
    final key = Uint8List(32);
    for (var i = 0; i < key.length; i++) {
      key[i] = random.nextInt(256);
    }
    return key;
  }

  static bool _constantTimeEquals(String a, String b) {
    final aBytes = utf8.encode(a);
    final bBytes = utf8.encode(b);
    if (aBytes.length != bBytes.length) return false;
    var diff = 0;
    for (var i = 0; i < aBytes.length; i++) {
      diff |= aBytes[i] ^ bBytes[i];
    }
    return diff == 0;
  }

  LocalAudioProxyServer({
    required this._streamDatasource,
    MediaCacheService? mediaCacheService,
    bool Function()? isForcedOffline,
    @visibleForTesting this.sabrTempDir,
  }) : _mediaCacheService = mediaCacheService ?? MediaCacheService.instance,
       _isForcedOffline = isForcedOffline ?? (() => false) {
    _streamDatasource.addSessionInvalidationListener(_onSessionInvalidated);
  }

  void _onSessionInvalidated() {
    unawaited(clearSabrSessions());
  }

  /// Active loopback port allocated by the OS, or 0 if not running.
  int get port => _server?.port ?? 0;

  /// Active LAN port used while casting, or 0 when LAN cast is disabled.
  int get castPort => _castServer?.port ?? 0;

  /// Whether the LAN cast listener is currently active.
  bool get isLanCastEnabled => _castServer != null;

  /// Base URL of the local proxy server (e.g. `http://127.0.0.1:45123`).
  String get streamBaseUrl => 'http://127.0.0.1:$port';

  /// Whether the local server is currently active.
  bool get isRunning => _server != null;

  StreamDatasource get streamDatasource => _streamDatasource;

  /// Computes the per-session HMAC-SHA256 signature for `(videoId, audioQuality)`.
  @visibleForTesting
  String signStreamParams(
    String videoId, {
    MediaQuality audioQuality = MediaQuality.high,
  }) {
    final payload = '$videoId|${audioQuality.storageValue}';
    final digest = Hmac(sha256, _signingKey).convert(utf8.encode(payload));
    return base64Url.encode(digest.bytes).replaceAll('=', '');
  }

  bool _verifySignature(
    String videoId,
    MediaQuality audioQuality,
    String? provided,
  ) {
    if (provided == null || provided.isEmpty) return false;
    final expected = signStreamParams(videoId, audioQuality: audioQuality);
    return _constantTimeEquals(expected, provided);
  }

  /// Starts the HTTP server on loopback IPv4 (127.0.0.1) on an available port.
  Future<void> start() async {
    if (_server != null) return;

    _signingKey = _generateSigningKey();
    final app = Router();
    app.get('/stream', _handleStream);
    _handler = app.call;

    try {
      // Bind loopback by default so the proxy is not exposed on the LAN.
      // Cast sessions explicitly open a temporary LAN listener via [enableLanCast].
      _server = await shelf_io.serve(
        _handler!,
        InternetAddress.loopbackIPv4,
        0, // Port 0 lets the OS assign an available ephemeral port
      );
      dev.log('[LocalAudioProxyServer] Server started at $streamBaseUrl');
    } catch (e) {
      _handler = null;
      dev.log('[LocalAudioProxyServer] Failed to start server: $e');
      rethrow;
    }
  }

  /// Opens a LAN-reachable listener sharing the same signed `/stream` handler
  /// so a Chromecast / DLNA device on the LAN can pull audio while casting.
  Future<void> enableLanCast() async {
    if (_server == null || _handler == null || _castServer != null) return;
    try {
      _castServer = await shelf_io.serve(_handler!, InternetAddress.anyIPv4, 0);
      dev.log(
        '[LocalAudioProxyServer] LAN cast listener started on port $castPort',
      );
    } catch (e) {
      dev.log('[LocalAudioProxyServer] Failed to start LAN cast listener: $e');
    }
  }

  /// Closes the LAN-reachable cast listener while keeping loopback active.
  Future<void> disableLanCast() async {
    final castServer = _castServer;
    _castServer = null;
    if (castServer == null) return;
    await castServer.close(force: true);
    dev.log('[LocalAudioProxyServer] LAN cast listener stopped');
  }

  /// Disposes and clears all active SABR proxy sessions.
  Future<void> clearSabrSessions() async {
    _primingSabrSessions.clear();
    final sessions = _sabrSessions.values.toList();
    _sabrSessions.clear();
    for (final session in sessions) {
      await session.dispose();
    }
  }

  /// Stops the local HTTP server and disposes any active SABR sessions.
  Future<void> stop() async {
    _streamDatasource.removeSessionInvalidationListener(_onSessionInvalidated);
    await clearSabrSessions();
    await disableLanCast();
    if (_server == null) return;
    await _server?.close(force: true);
    _server = null;
    _handler = null;
    dev.log('[LocalAudioProxyServer] Server stopped');
  }

  /// Constructs a signed local proxy stream URL for a given [videoId].
  ///
  /// [audioQuality] is forwarded as `qa` so the handler can resolve the
  /// correct YouTube audio stream when the engine requests it.
  String getStreamUrlForVideo(
    String videoId, {
    MediaQuality audioQuality = MediaQuality.high,
  }) {
    if (!isRunning) {
      dev.log(
        '[LocalAudioProxyServer] WARNING: Server requested before start() was called!',
      );
    }
    return Uri.parse('$streamBaseUrl/stream')
        .replace(
          queryParameters: {
            'videoId': videoId,
            'qa': audioQuality.storageValue,
            'sig': signStreamParams(videoId, audioQuality: audioQuality),
          },
        )
        .toString();
  }

  /// First non-loopback IPv4, preferring Wi-Fi-style interface names.
  static Future<String?> lookupLanIPv4() async {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLinkLocal: false,
    );
    String? fallback;
    for (final iface in interfaces) {
      final name = iface.name.toLowerCase();
      final isWifi =
          name.contains('wlan') ||
          name.contains('wifi') ||
          name.contains('wl') ||
          name == 'en0' ||
          name.startsWith('wlp') ||
          name.startsWith('enp');
      for (final addr in iface.addresses) {
        if (addr.isLoopback) continue;
        if (isWifi) return addr.address;
        fallback ??= addr.address;
      }
    }
    return fallback;
  }

  /// Same path as [getStreamUrlForVideo] but advertised with the phone's LAN
  /// IP and cast listener port so a cast device can fetch it. Null if the
  /// server is down or no LAN IP is available.
  Future<String?> getCastStreamUrlForVideo(
    String videoId, {
    MediaQuality audioQuality = MediaQuality.high,
  }) async {
    if (!isRunning || videoId.isEmpty) return null;
    if (_castServer == null) {
      await enableLanCast();
    }
    final activeCastServer = _castServer;
    if (activeCastServer == null) return null;
    final ip = await lookupLanIPv4();
    if (ip == null) return null;
    return Uri.parse(getStreamUrlForVideo(videoId, audioQuality: audioQuality))
        .replace(host: ip, port: activeCastServer.port)
        .toString();
  }

  /// Resolves audio quality from `qa`, falling back to legacy `q`.
  static MediaQuality _audioQualityFromQuery(Map<String, String> params) {
    return MediaQuality.fromStorage(params['qa'] ?? params['q']);
  }

  /// Route handler for `/stream?videoId=...&qa=...&sig=...`
  Future<Response> _handleStream(Request request) async {
    final videoId = request.url.queryParameters['videoId'];
    if (videoId == null || videoId.isEmpty) {
      return Response.badRequest(body: 'Missing videoId parameter');
    }

    final audioQuality = _audioQualityFromQuery(request.url.queryParameters);
    final sig = request.url.queryParameters['sig'];
    if (!_verifySignature(videoId, audioQuality, sig)) {
      return Response.forbidden('Invalid or missing stream signature');
    }
    final rangeHeaderStr = request.headers['range'];

    if (_isForcedOffline()) {
      return Response(
        HttpStatus.serviceUnavailable,
        body: 'Offline: remote stream proxy disabled',
      );
    }

    try {
      final cachedUri = await _mediaCacheService.getCachedFileUri(videoId);
      if (cachedUri != null) {
        final filePath = Uri.parse(cachedUri).toFilePath();
        final file = File(filePath);
        if (await file.exists()) {
          dev.log('[LocalAudioProxyServer] Serving $videoId from disk cache');
          return await _serveLocalFile(file, rangeHeaderStr);
        }
      }
    } catch (e) {
      dev.log(
        '[LocalAudioProxyServer] Error checking local cache for $videoId: $e',
      );
    }

    if (_streamDatasource.isRateLimited) {
      dev.log(
        '[LocalAudioProxyServer] Rate-limit cool-down active — refusing $videoId',
      );
      return Response(
        HttpStatus.serviceUnavailable,
        body: 'YouTube rate-limit cool-down active for $videoId',
      );
    }

    String? streamUrl;
    try {
      // Bound resolve so ffmpeg/mpv does not wait forever for response headers
      // while Innertube is slow (previously surfaced only as "Connessione scaduta").
      streamUrl = await _streamDatasource
          .getStreamUrl(videoId, audioQuality: audioQuality)
          .timeout(streamResolveTimeout);
    } on YoutubeRateLimitedException catch (e) {
      dev.log('[LocalAudioProxyServer] Rate-limited resolving $videoId: $e');
      return Response(
        HttpStatus.serviceUnavailable,
        body: 'YouTube rate-limited stream resolve for $videoId',
      );
    } on TimeoutException catch (e) {
      dev.log(
        '[LocalAudioProxyServer] Timed out resolving stream URL for $videoId '
        '(qa=${audioQuality.storageValue}): $e',
      );
      return Response(
        HttpStatus.gatewayTimeout,
        body: 'Timed out resolving stream URL for $videoId',
      );
    } catch (e) {
      dev.log(
        '[LocalAudioProxyServer] Failed to resolve stream URL for $videoId '
        '(qa=${audioQuality.storageValue}): $e',
      );
      return Response.internalServerError(
        body: 'Failed to resolve stream URL: $e',
      );
    }

    final sabrStream = _streamDatasource.cachedSabrStream(
      videoId,
      audioQuality: audioQuality,
    );
    if (sabrStream != null) {
      return _serveSabrStream(
        videoId,
        sabrStream,
        rangeHeaderStr,
        audioQuality: audioQuality,
      );
    }

    return await _proxyRemoteStream(
      videoId,
      streamUrl,
      rangeHeaderStr,
      audioQuality: audioQuality,
    );
  }

  Future<Response> _serveSabrStream(
    String videoId,
    SabrAudioStreamInfo sabrStream,
    String? rangeHeaderStr, {
    required MediaQuality audioQuality,
  }) async {
    final key = '$videoId|${audioQuality.storageValue}';
    final existing = _sabrSessions[key];
    if (existing != null) {
      if (!existing.isDisposed &&
          existing.hasReceivedData &&
          existing.sabrStream.tag == sabrStream.tag &&
          existing.sabrStream.url == sabrStream.url) {
        // Refresh LRU order.
        _sabrSessions.remove(key);
        _sabrSessions[key] = existing;
        return existing.serveRange(rangeHeaderStr);
      }
      _sabrSessions.remove(key);
      unawaited(existing.dispose());
    }

    final inFlight = _primingSabrSessions[key];
    if (inFlight != null) {
      SabrProxySession? coalesced;
      try {
        coalesced = await inFlight;
      } catch (_) {}
      if (coalesced != null &&
          !coalesced.isDisposed &&
          coalesced.hasReceivedData) {
        _sabrSessions.remove(key);
        _sabrSessions[key] = coalesced;
        return coalesced.serveRange(rangeHeaderStr);
      }
    }

    final primeCompleter = Completer<SabrProxySession?>();
    _primingSabrSessions[key] = primeCompleter.future;

    final deadline = DateTime.now().add(streamResolveTimeout);
    Duration remainingBudget() {
      final remaining = deadline.difference(DateTime.now());
      if (remaining <= Duration.zero) {
        throw TimeoutException('Timed out opening SABR stream for $videoId');
      }
      return remaining;
    }

    Future<
      ({SabrProxySession? session, Object? error, bool attestationNotified})
    >
    tryPrime(SabrAudioStreamInfo candidateStream) async {
      var attestationNotified = false;
      final candidate = SabrProxySession(
        videoId: videoId,
        sabrStream: candidateStream,
        mediaCacheService: _mediaCacheService,
        tempDir: sabrTempDir,
        openChunks: ({int initialPlayerTimeMs = 0}) => _streamDatasource
            .openSabrStream(
              candidateStream,
              initialPlayerTimeMs: initialPlayerTimeMs,
            )
            .chunks(),
        onAttestationFailure: () {
          attestationNotified = true;
          _streamDatasource.invalidatePoTokenSession();
          final stale = _sabrSessions.remove(key);
          if (stale != null) {
            unawaited(stale.dispose());
          }
        },
        onRateLimited: _streamDatasource.reportRateLimit,
      );
      try {
        await candidate.prime(
          rangeHeader: rangeHeaderStr,
          timeout: remainingBudget(),
        );
        if (_isForcedOffline() || !isRunning) {
          await candidate.dispose();
          return (
            session: null,
            error: const SocketException('Proxy stopped or offline'),
            attestationNotified: attestationNotified,
          );
        }
        return (
          session: candidate,
          error: null,
          attestationNotified: attestationNotified,
        );
      } catch (e) {
        await candidate.dispose();
        return (
          session: null,
          error: e,
          attestationNotified: attestationNotified,
        );
      }
    }

    Future<Response> registerAndServe(SabrProxySession session) {
      _sabrSessions[key] = session;
      while (_sabrSessions.length > _maxSabrSessions) {
        final oldestKey = _sabrSessions.keys.first;
        final evicted = _sabrSessions.remove(oldestKey);
        if (evicted != null) {
          unawaited(evicted.dispose());
        }
      }
      if (!primeCompleter.isCompleted) {
        primeCompleter.complete(session);
      }
      return session.serveRange(rangeHeaderStr);
    }

    bool isRateLimitFailure(Object? error) =>
        error is YoutubeRateLimitedException ||
        error is RequestLimitExceededException ||
        (error is SabrProtocolException && error.httpStatusCode == 429) ||
        _streamDatasource.isRateLimited;

    bool isAttestationFailure(Object? error) =>
        error is SabrProtocolException &&
        error.kind == SabrFailureKind.attestationRequired;

    try {
      // Stage 1: prime the initial SABR stream before sending HTTP headers.
      var activeStream = sabrStream;
      var attempt = await tryPrime(activeStream);
      if (attempt.session != null) {
        return await registerAndServe(attempt.session!);
      }

      var lastError = attempt.error;
      if (isRateLimitFailure(lastError)) {
        _streamDatasource.reportRateLimit();
        return Response(
          HttpStatus.tooManyRequests,
          body: 'YouTube rate-limited SABR stream for $videoId',
        );
      }

      // Stage 2: PO-token refresh retry on PO-token clients (e.g. WEB_REMIX).
      if (lastError is! TimeoutException &&
          isAttestationFailure(lastError) &&
          _poTokenClientIds.contains(activeStream.sabrBootstrap.clientNameId)) {
        if (!attempt.attestationNotified) {
          _streamDatasource.invalidatePoTokenSession();
        }
        try {
          final refreshed = await _streamDatasource
              .ensurePlaybackSelection(
                videoId,
                audioQuality: audioQuality,
                bypassCache: true,
                refreshPoToken: true,
              )
              .timeout(remainingBudget());
          if (!refreshed.isSabr) {
            return await _proxyRemoteStream(
              videoId,
              refreshed.primaryUrl,
              rangeHeaderStr,
              audioQuality: audioQuality,
            );
          }
          activeStream = refreshed.sabrStream!;
          attempt = await tryPrime(activeStream);
          if (attempt.session != null) {
            return await registerAndServe(attempt.session!);
          }
          lastError = attempt.error;
          if (isRateLimitFailure(lastError)) {
            _streamDatasource.reportRateLimit();
            return Response(
              HttpStatus.tooManyRequests,
              body: 'YouTube rate-limited SABR stream for $videoId',
            );
          }
        } catch (e) {
          lastError = e;
        }
      }

      // Stage 3: skip WEB_REMIX and try cookieless / alternate clients.
      if (lastError is! TimeoutException &&
          !isRateLimitFailure(lastError) &&
          !_isForcedOffline() &&
          activeStream.sabrBootstrap.clientNameId == _webRemixClientId) {
        try {
          final fallbackPlan = await _streamDatasource
              .ensurePlaybackSelection(
                videoId,
                audioQuality: audioQuality,
                bypassCache: true,
                skipWebRemix: true,
              )
              .timeout(remainingBudget());
          if (!fallbackPlan.isSabr) {
            return await _proxyRemoteStream(
              videoId,
              fallbackPlan.primaryUrl,
              rangeHeaderStr,
              audioQuality: audioQuality,
            );
          }
          activeStream = fallbackPlan.sabrStream!;
          attempt = await tryPrime(activeStream);
          if (attempt.session != null) {
            return await registerAndServe(attempt.session!);
          }
          lastError = attempt.error;
          if (isRateLimitFailure(lastError)) {
            _streamDatasource.reportRateLimit();
            return Response(
              HttpStatus.tooManyRequests,
              body: 'YouTube rate-limited SABR stream for $videoId',
            );
          }
        } catch (e) {
          lastError = e;
        }
      }

      // Stage 4: direct non-SABR stream fallback (skipping WEB_REMIX and SABR).
      if (lastError is! TimeoutException &&
          !isRateLimitFailure(lastError) &&
          !_isForcedOffline()) {
        try {
          final directPlan = await _streamDatasource
              .ensurePlaybackSelection(
                videoId,
                audioQuality: audioQuality,
                bypassCache: true,
                skipWebRemix: true,
                skipSabr: true,
              )
              .timeout(remainingBudget());
          if (!directPlan.isSabr) {
            return await _proxyRemoteStream(
              videoId,
              directPlan.primaryUrl,
              rangeHeaderStr,
              audioQuality: audioQuality,
            );
          }
        } catch (e) {
          lastError = e;
        }
      }

      if (isRateLimitFailure(lastError)) {
        _streamDatasource.reportRateLimit();
        return Response(
          HttpStatus.serviceUnavailable,
          body: 'YouTube rate-limit cool-down active for $videoId',
        );
      }
      if (lastError is TimeoutException) {
        return Response(
          HttpStatus.gatewayTimeout,
          body: 'Timed out opening SABR stream for $videoId',
        );
      }
      return Response(
        HttpStatus.badGateway,
        body: 'SABR stream failed for $videoId: $lastError',
      );
    } finally {
      if (identical(_primingSabrSessions[key], primeCompleter.future)) {
        _primingSabrSessions.remove(key);
      }
      if (!primeCompleter.isCompleted) {
        primeCompleter.complete(null);
      }
    }
  }

  /// Serves a local disk file with full HTTP Range request support.
  Future<Response> _serveLocalFile(File file, String? rangeHeaderStr) async {
    final fileLength = await file.length();
    final ext = file.path.split('.').last.toLowerCase();
    final contentType = switch (ext) {
      'mp4' => 'video/mp4',
      'webm' => 'audio/webm',
      _ => 'audio/mpeg',
    };

    if (rangeHeaderStr != null && rangeHeaderStr.startsWith('bytes=')) {
      final rangeValue = rangeHeaderStr.substring(6).trim();
      final parts = rangeValue.split('-');
      final start = int.tryParse(parts[0]) ?? 0;
      final end = (parts.length > 1 && parts[1].isNotEmpty)
          ? int.tryParse(parts[1]) ?? (fileLength - 1)
          : (fileLength - 1);

      final safeEnd = end >= fileLength ? fileLength - 1 : end;
      final safeStart = start > safeEnd ? 0 : start;
      final contentLength = safeEnd - safeStart + 1;

      final stream = file.openRead(safeStart, safeEnd + 1);

      return Response(
        206, // Partial Content
        body: stream,
        headers: {
          'Content-Type': contentType,
          'Content-Length': contentLength.toString(),
          'Content-Range': 'bytes $safeStart-$safeEnd/$fileLength',
          'Accept-Ranges': 'bytes',
        },
      );
    }

    return Response.ok(
      file.openRead(),
      headers: {
        'Content-Type': contentType,
        'Content-Length': fileLength.toString(),
        'Accept-Ranges': 'bytes',
      },
    );
  }

  /// Proxies a remote YouTube stream to the local client (just_audio).
  ///
  /// Retries up to 3 times with fresh URL resolution if YouTube responds with
  /// HTTP 403 (expired token), HTTP 429 (rate limited), or a socket error.
  Future<Response> _proxyRemoteStream(
    String videoId,
    String initialUrl,
    String? rangeHeaderStr, {
    required MediaQuality audioQuality,
  }) async {
    int attempts = 0;
    String currentUrl = initialUrl;

    while (attempts < 3) {
      attempts++;
      HttpClient? client;
      try {
        final uri = Uri.parse(currentUrl);
        client = HttpClient();
        client.connectionTimeout = const Duration(seconds: 10);
        client.userAgent = YoutubeClientPolicy.userAgentForStreamUrl(uri);
        final request = await client.getUrl(uri);
        if (YoutubeClientPolicy.shouldAttachCookiesForStreamUrl(uri)) {
          await _attachYoutubeCookies(request);
        }

        if (rangeHeaderStr != null) {
          request.headers.set(HttpHeaders.rangeHeader, rangeHeaderStr);
        }

        final response = await request.close();

        if (response.statusCode == 429) {
          // CDN rate-limit: do not cascade into more Innertube manifest calls.
          dev.log(
            '[LocalAudioProxyServer] Remote stream HTTP 429 for $videoId — entering cool-down.',
          );
          client.close();
          _streamDatasource.reportRateLimit();
          return Response(
            429,
            body: 'YouTube rate-limited the stream for $videoId',
          );
        }

        if (response.statusCode == 403 || response.statusCode >= 500) {
          dev.log(
            '[LocalAudioProxyServer] Remote stream returned HTTP ${response.statusCode} for $videoId (attempt $attempts). Refreshing URL...',
          );
          client.close();
          if (_streamDatasource.isRateLimited) {
            return Response(
              503,
              body: 'YouTube rate-limit cool-down active for $videoId',
            );
          }
          _streamDatasource.invalidateCache(videoId);
          currentUrl = await _streamDatasource.getStreamUrl(
            videoId,
            audioQuality: audioQuality,
          );
          final sabrFallback = _streamDatasource.cachedSabrStream(
            videoId,
            audioQuality: audioQuality,
          );
          if (sabrFallback != null) {
            return await _serveSabrStream(
              videoId,
              sabrFallback,
              rangeHeaderStr,
              audioQuality: audioQuality,
            );
          }
          continue;
        }

        final headers = <String, String>{'Accept-Ranges': 'bytes'};

        final cType = response.headers.value(HttpHeaders.contentTypeHeader);
        if (cType != null) headers['Content-Type'] = cType;

        final cLen = response.headers.value(HttpHeaders.contentLengthHeader);
        if (cLen != null) headers['Content-Length'] = cLen;

        final cRange = response.headers.value(HttpHeaders.contentRangeHeader);
        if (cRange != null) headers['Content-Range'] = cRange;

        // Never disk-cache HLS playlists: they are tiny text manifests whose
        // segment URLs expire. Audio cache uses the authenticated StreamClient
        // rather than a raw GET of [currentUrl] (often 403 after playback).
        final isHlsPlaylist =
            (cType?.contains('mpegurl') ?? false) ||
            currentUrl.contains('/api/manifest/');
        if (!isHlsPlaylist &&
            (rangeHeaderStr == null || rangeHeaderStr.startsWith('bytes=0-'))) {
          unawaited(
            _streamDatasource.cacheAudio(videoId, audioQuality: audioQuality),
          );
        }

        return Response(response.statusCode, body: response, headers: headers);
      } catch (e) {
        client?.close();
        dev.log(
          '[LocalAudioProxyServer] Exception proxying stream for $videoId (attempt $attempts): $e',
        );
        if (attempts >= 3) {
          return Response.internalServerError(
            body: 'Stream proxy error after 3 attempts: $e',
          );
        }
        await Future.delayed(const Duration(milliseconds: 500));
        try {
          _streamDatasource.invalidateCache(videoId);
          currentUrl = await _streamDatasource.getStreamUrl(
            videoId,
            audioQuality: audioQuality,
          );
          final sabrFallback = _streamDatasource.cachedSabrStream(
            videoId,
            audioQuality: audioQuality,
          );
          if (sabrFallback != null) {
            return await _serveSabrStream(
              videoId,
              sabrFallback,
              rangeHeaderStr,
              audioQuality: audioQuality,
            );
          }
        } catch (_) {}
      }
    }

    return Response.internalServerError(
      body: 'Failed to proxy remote stream for $videoId',
    );
  }

  /// Same jar the catalog and stream clients use — CDN GETs need it too.
  Future<void> _attachYoutubeCookies(HttpClientRequest request) async {
    try {
      final jar = YTMusic().cookieJar;
      final byName = <String, String>{};
      for (final uri in [
        request.uri,
        Uri.parse('https://www.youtube.com/'),
        Uri.parse('https://music.youtube.com/'),
      ]) {
        for (final c in await jar.loadForRequest(uri)) {
          if (c.value.isEmpty) continue;
          byName.putIfAbsent(c.name, () => c.value);
        }
      }
      if (byName.isEmpty) return;
      byName['SOCS'] = kYtSocsConsentValue;
      request.headers.set(HttpHeaders.cookieHeader, formatCookieHeader(byName));
    } catch (_) {}
  }
}

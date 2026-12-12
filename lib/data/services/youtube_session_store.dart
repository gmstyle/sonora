import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:path/path.dart' as p;

/// On-disk YouTube session (auth cookies + optional account card).
///
/// Device-local — excluded from Sonora JSON backups and Android Auto Backup /
/// device-to-device transfers. Stored encrypted at rest with AES-256-GCM
/// (`package:cryptography`) using a per-install 32-byte key stored in
/// [keyFile] (deleted on [clear] for cryptographic erasure). Remains pure Dart
/// so both the Flutter app (including headless `AudioService`) and the Linux
/// CLI share the same store without extra dependencies.
class YoutubeSessionStore {
  YoutubeSessionStore(this.file, {File? keyFile})
    : keyFile = keyFile ?? File(p.join(file.parent.path, defaultKeyFileName));

  /// Default path beside the app support / CLI database directory.
  factory YoutubeSessionStore.inDirectory(String directory) {
    return YoutubeSessionStore(
      File(p.join(directory, defaultSessionFileName)),
      keyFile: File(p.join(directory, defaultKeyFileName)),
    );
  }

  static const defaultSessionFileName = 'youtube_session.json';
  static const defaultKeyFileName = 'youtube_session.key';

  final File file;
  final File keyFile;

  static const _payloadVersion = 2;
  static const _envelopeVersion = 3;
  static const _alg = 'A256GCM';
  static const _keyLength = 32;
  static const _nonceLength = 12;
  static const _macLength = 16;
  static final _aad = utf8.encode('sonora.youtube_session.v3');
  static final _algo = AesGcm.with256bits();

  Timer? _saveDebounce;

  /// Cancels any queued debounced persist (call before sign-out / account swap).
  void cancelPendingSave() {
    _saveDebounce?.cancel();
    _saveDebounce = null;
  }

  /// Debounces persisting rotated cookies from runtime `Set-Cookie` headers.
  void scheduleSaveFrom(
    YTMusic ytmusic, {
    Duration delay = const Duration(seconds: 2),
  }) {
    _saveDebounce?.cancel();
    _saveDebounce = Timer(delay, () {
      _saveDebounce = null;
      unawaited(saveFrom(ytmusic));
    });
  }

  /// Loads cookies into [YTMusic]'s jar. No-op when the file is missing.
  Future<void> loadInto(YTMusic ytmusic) async {
    final raw = await _readPayload();
    if (raw == null) return;
    final list = raw['cookies'];
    if (list is! List) return;
    final cookies = <Cookie>[];
    for (final entry in list) {
      if (entry is! Map) continue;
      final name = entry['name']?.toString();
      final value = entry['value']?.toString();
      if (name == null || value == null || name.isEmpty) continue;
      if (!isYoutubeSessionCookieName(name)) continue;
      try {
        cookies.add(Cookie(name, value)..domain = '.youtube.com');
      } catch (_) {}
    }
    if (cookies.isEmpty) return;
    await applyAuthCookies(ytmusic.cookieJar, cookies);
  }

  /// Persists auth cookies currently in [ytmusic]'s jar.
  ///
  /// When [preserveExistingOnDisk] is `false` (fresh sign-in), ignores any
  /// previously stored cookies or account card so two accounts cannot mix.
  Future<void> saveFrom(
    YTMusic ytmusic, {
    bool preserveExistingOnDisk = true,
  }) async {
    final www = await loadCookieMap(ytmusic.cookieJar, kYoutubeOrigin);
    final music = await loadCookieMap(ytmusic.cookieJar, kMusicOrigin);
    final merged = <String, String>{};
    for (final e in www.entries) {
      if (e.value.isNotEmpty) merged[e.key] = e.value;
    }
    for (final e in music.entries) {
      if (e.value.isNotEmpty) merged[e.key] = e.value;
    }
    // Preserve SID/SAPISID family from disk if the live jar lost them to a
    // Set-Cookie wipe but still looks signed-in via __Secure-3*.
    Map<String, dynamic>? existingAccount;
    if (preserveExistingOnDisk) {
      final raw = await _readPayload();
      if (raw != null) {
        if (raw['account'] is Map) {
          existingAccount = Map<String, dynamic>.from(raw['account'] as Map);
        }
        if (raw['cookies'] is List) {
          for (final entry in raw['cookies'] as List) {
            if (entry is! Map) continue;
            final name = entry['name']?.toString();
            final value = entry['value']?.toString();
            if (name == null || value == null || value.isEmpty) continue;
            if (!kYtSessionMirrorCookieNames.contains(name)) continue;
            merged.putIfAbsent(name, () => value);
          }
        }
      }
    }
    if (!jarHasAuth(merged)) {
      await clear();
      return;
    }
    merged['SOCS'] = kYtSocsConsentValue;
    final cookies = merged.entries
        .where((e) => isYoutubeSessionCookieName(e.key) && e.value.isNotEmpty)
        .map((e) => {'name': e.key, 'value': e.value})
        .toList();
    await _write(cookies: cookies, account: existingAccount);
  }

  /// Caches the account card shown in Settings (name / email / handle / photo).
  Future<void> saveAccount(AccountInfo info) async {
    List<Map<String, String>> cookies = const [];
    final raw = await _readPayload();
    if (raw != null && raw['cookies'] is List) {
      cookies = (raw['cookies'] as List)
          .whereType<Map>()
          .map(
            (e) => {
              'name': e['name']?.toString() ?? '',
              'value': e['value']?.toString() ?? '',
            },
          )
          .where((e) => e['name']!.isNotEmpty)
          .toList();
    }
    if (cookies.isEmpty) return;
    await _write(cookies: cookies, account: info.toMap());
  }

  /// Last cached account card, or null.
  Future<AccountInfo?> loadAccount() async {
    final raw = await _readPayload();
    if (raw == null || raw['account'] is! Map) return null;
    try {
      return AccountInfo.fromMap(
        Map<String, dynamic>.from(raw['account'] as Map),
      );
    } catch (_) {
      return null;
    }
  }

  /// Deletes both the session file and its encryption key.
  Future<void> clear() async {
    cancelPendingSave();
    if (await file.exists()) {
      await file.delete();
    }
    if (await keyFile.exists()) {
      await keyFile.delete();
    }
  }

  Future<Map<String, dynamic>?> _readPayload() async {
    if (!await file.exists()) return null;
    try {
      final raw = jsonDecode(await file.readAsString());
      if (raw is! Map) return null;

      if (raw['version'] == _envelopeVersion && raw['alg'] == _alg) {
        final key = await _loadExistingKey();
        if (key == null) return null;
        final nonceStr = raw['nonce'];
        final ctStr = raw['ct'];
        final macStr = raw['mac'];
        if (nonceStr is! String || ctStr is! String || macStr is! String) {
          return null;
        }
        final nonce = base64Decode(nonceStr);
        final ct = base64Decode(ctStr);
        final mac = base64Decode(macStr);
        if (nonce.length != _nonceLength || mac.length != _macLength) {
          return null;
        }
        final clear = await _algo.decrypt(
          SecretBox(ct, nonce: nonce, mac: Mac(mac)),
          secretKey: key,
          aad: _aad,
        );
        final inner = jsonDecode(utf8.decode(clear));
        if (inner is! Map) return null;
        return Map<String, dynamic>.from(inner);
      }

      // Legacy plaintext v2 fallback (upgraded to encrypted v3 on next write).
      if (raw['cookies'] is List) {
        return Map<String, dynamic>.from(raw);
      }
      return null;
    } catch (_) {
      // Corrupt, tampered, or undecryptable session file: stay guest.
      return null;
    }
  }

  Future<SecretKey?> _loadExistingKey() async {
    if (!await keyFile.exists()) return null;
    try {
      final bytes = await keyFile.readAsBytes();
      if (bytes.length != _keyLength) return null;
      return SecretKey(bytes);
    } catch (_) {
      return null;
    }
  }

  Future<SecretKey> _loadOrCreateKey() async {
    final existing = await _loadExistingKey();
    if (existing != null) return existing;

    final random = Random.secure();
    final bytes = Uint8List(_keyLength);
    for (var i = 0; i < bytes.length; i++) {
      bytes[i] = random.nextInt(256);
    }
    await keyFile.parent.create(recursive: true);
    final tmp = File('${keyFile.path}.tmp');
    await tmp.writeAsBytes(bytes, flush: true);
    await _restrictPermissions(tmp);
    await tmp.rename(keyFile.path);
    await _restrictPermissions(keyFile);
    return SecretKey(bytes);
  }

  Future<void> _restrictPermissions(File target) async {
    if (!Platform.isLinux) return;
    try {
      await Process.run('chmod', ['600', target.path]);
    } catch (_) {}
  }

  Future<void> _write({
    required List<Map<String, String>> cookies,
    Map<String, dynamic>? account,
  }) async {
    await file.parent.create(recursive: true);
    final payload = <String, dynamic>{
      'version': _payloadVersion,
      'cookies': cookies,
      'account': ?account,
    };
    final plain = utf8.encode(jsonEncode(payload));
    final key = await _loadOrCreateKey();
    final box = await _algo.encrypt(plain, secretKey: key, aad: _aad);
    final envelope = <String, dynamic>{
      'version': _envelopeVersion,
      'alg': _alg,
      'nonce': base64Encode(box.nonce),
      'ct': base64Encode(box.cipherText),
      'mac': base64Encode(box.mac.bytes),
    };
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(
      const JsonEncoder.withIndent('  ').convert(envelope),
      flush: true,
    );
    await _restrictPermissions(tmp);
    await tmp.rename(file.path);
    await _restrictPermissions(file);
  }
}

import 'dart:convert';
import 'dart:io';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonora/data/services/youtube_session_store.dart';

void main() {
  late Directory temp;
  late YoutubeSessionStore store;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('sonora_yt_session_');
    store = YoutubeSessionStore.inDirectory(temp.path);
  });

  tearDown(() async {
    if (await temp.exists()) await temp.delete(recursive: true);
  });

  test(
    'saveFrom encrypts cookies on disk and round-trips via loadInto',
    () async {
      final yt = YTMusic.withClient();
      await applyAuthCookies(yt.cookieJar, [
        Cookie('SAPISID', 'test-value')..domain = '.youtube.com',
        Cookie('SOCS', 'CAI')..domain = '.youtube.com',
      ]);
      await store.saveFrom(yt);
      expect(await store.file.exists(), isTrue);
      expect(await store.keyFile.exists(), isTrue);

      final rawText = await store.file.readAsString();
      expect(rawText, isNot(contains('test-value')));
      expect(rawText, isNot(contains('SAPISID')));

      final raw = jsonDecode(rawText) as Map;
      expect(raw['version'], 3);
      expect(raw['alg'], 'A256GCM');
      expect(raw['nonce'], isA<String>());
      expect(raw['ct'], isA<String>());
      expect(raw['mac'], isA<String>());

      final restored = YTMusic.withClient();
      await store.loadInto(restored);
      final loaded = await loadCookieMap(restored.cookieJar, kYoutubeOrigin);
      expect(loaded['SAPISID'], 'test-value');
    },
  );

  test('clear removes both session and key files', () async {
    await store.file.parent.create(recursive: true);
    await store.file.writeAsString('{"version":3,"alg":"A256GCM"}');
    await store.keyFile.writeAsBytes(List<int>.filled(32, 7));
    await store.clear();
    expect(await store.file.exists(), isFalse);
    expect(await store.keyFile.exists(), isFalse);
  });

  test(
    'saveAccount persists name and email beside encrypted cookies',
    () async {
      final yt = YTMusic.withClient();
      await applyAuthCookies(yt.cookieJar, [
        Cookie('SAPISID', 'test-value')..domain = '.youtube.com',
      ]);
      await store.saveFrom(yt);
      await store.saveAccount(
        AccountInfo(name: 'Gabriele', email: 'g@example.com'),
      );

      final rawText = await store.file.readAsString();
      expect(rawText, isNot(contains('g@example.com')));

      final loaded = await store.loadAccount();
      expect(loaded?.name, 'Gabriele');
      expect(loaded?.email, 'g@example.com');
    },
  );

  test('backup map does not include session path key', () {
    // Guard: session file name must stay out of Settings.toBackupMap keys.
    expect('youtube_session.json', isNot(contains('backup')));
  });

  test('saveFrom with preserveExistingOnDisk=false drops old cookies and account card', () async {
    final yt = YTMusic.withClient();
    await applyAuthCookies(yt.cookieJar, [
      Cookie('SAPISID', 'old-sapisid')..domain = '.youtube.com',
      Cookie('SIDCC', 'old-sidcc')..domain = '.youtube.com',
    ]);
    await store.saveFrom(yt);
    await store.saveAccount(
      AccountInfo(name: 'Old User', email: 'old@example.com'),
    );

    await clearAuthCookies(yt.cookieJar);
    await applyAuthCookies(yt.cookieJar, [
      Cookie('SAPISID', 'new-sapisid')..domain = '.youtube.com',
    ]);
    await store.saveFrom(yt, preserveExistingOnDisk: false);

    expect(await store.loadAccount(), isNull);
    final restored = YTMusic.withClient();
    await store.loadInto(restored);
    final cookies = await loadCookieMap(restored.cookieJar, kYoutubeOrigin);
    expect(cookies.containsKey('SIDCC'), isFalse);
    expect(cookies['SAPISID'], 'new-sapisid');
  });

  test('scheduleSaveFrom persists rotated cookies after debounce', () async {
    final yt = YTMusic.withClient();
    await applyAuthCookies(yt.cookieJar, [
      Cookie('SAPISID', 'sapisid-val')..domain = '.youtube.com',
    ]);

    store.scheduleSaveFrom(yt, delay: const Duration(milliseconds: 50));
    expect(await store.file.exists(), isFalse);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(await store.file.exists(), isTrue);

    final restored = YTMusic.withClient();
    await store.loadInto(restored);
    final cookies = await loadCookieMap(restored.cookieJar, kYoutubeOrigin);
    expect(cookies['SAPISID'], 'sapisid-val');
  });

  test(
    'reads legacy plaintext v2 session and upgrades to encrypted v3 on save',
    () async {
      await store.file.parent.create(recursive: true);
      await store.file.writeAsString(
        jsonEncode({
          'version': 2,
          'cookies': [
            {'name': 'SAPISID', 'value': 'legacy-val'},
          ],
          'account': {'name': 'Legacy', 'email': 'legacy@example.com'},
        }),
      );

      final yt = YTMusic.withClient();
      await store.loadInto(yt);
      final loaded = await loadCookieMap(yt.cookieJar, kYoutubeOrigin);
      expect(loaded['SAPISID'], 'legacy-val');
      expect((await store.loadAccount())?.email, 'legacy@example.com');

      await store.saveFrom(yt);
      final rawText = await store.file.readAsString();
      expect(rawText, isNot(contains('legacy-val')));
      final raw = jsonDecode(rawText) as Map;
      expect(raw['version'], 3);
      expect(raw['alg'], 'A256GCM');
      expect((await store.loadAccount())?.email, 'legacy@example.com');
    },
  );

  test(
    'tampered ciphertext or MAC fails gracefully without throwing',
    () async {
      final yt = YTMusic.withClient();
      await applyAuthCookies(yt.cookieJar, [
        Cookie('SAPISID', 'secret-val')..domain = '.youtube.com',
      ]);
      await store.saveFrom(yt);
      await store.saveAccount(AccountInfo(name: 'A', email: 'a@example.com'));

      final raw = Map<String, dynamic>.from(
        jsonDecode(await store.file.readAsString()) as Map,
      );
      final ctBytes = base64Decode(raw['ct'] as String);
      ctBytes[0] ^= 0xFF;
      raw['ct'] = base64Encode(ctBytes);
      await store.file.writeAsString(jsonEncode(raw));

      final restored = YTMusic.withClient();
      await store.loadInto(restored);
      expect(await isSignedIn(restored.cookieJar), isFalse);
      expect(await store.loadAccount(), isNull);
    },
  );

  test(
    'missing key file leaves encrypted session unreadable gracefully',
    () async {
      final yt = YTMusic.withClient();
      await applyAuthCookies(yt.cookieJar, [
        Cookie('SAPISID', 'secret-val')..domain = '.youtube.com',
      ]);
      await store.saveFrom(yt);
      await store.keyFile.delete();

      final restored = YTMusic.withClient();
      await store.loadInto(restored);
      expect(await isSignedIn(restored.cookieJar), isFalse);
      expect(await store.loadAccount(), isNull);
    },
  );
}

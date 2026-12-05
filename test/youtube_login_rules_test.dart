import 'package:flutter_test/flutter_test.dart';
import 'package:sonora/data/services/youtube_login_rules.dart';

void main() {
  group('isYoutubeAuthFlowHost', () {
    test('treats empty and Google hosts as auth flow', () {
      expect(isYoutubeAuthFlowHost(''), isTrue);
      expect(isYoutubeAuthFlowHost('accounts.google.com'), isTrue);
      expect(isYoutubeAuthFlowHost('accounts.google.it'), isTrue);
      expect(isYoutubeAuthFlowHost('consent.youtube.com'), isTrue);
      expect(isYoutubeAuthFlowHost('consent.google.com'), isTrue);
      expect(isYoutubeAuthFlowHost('myaccount.google.com'), isTrue);
      expect(isYoutubeAuthFlowHost('accounts.youtube.com'), isTrue);
    });

    test('treats catalog hosts as outside the flow', () {
      expect(isYoutubeAuthFlowHost('music.youtube.com'), isFalse);
      expect(isYoutubeAuthFlowHost('www.youtube.com'), isFalse);
      expect(isYoutubeAuthFlowHost('gds.google.com'), isTrue);
    });
  });

  group('isMusicUrl', () {
    test('matches Music pages only', () {
      expect(isMusicUrl('https://music.youtube.com/'), isTrue);
      expect(isMusicUrl('https://www.youtube.com/'), isFalse);
      expect(isMusicUrl('https://accounts.google.com/'), isFalse);
      expect(isMusicUrl(''), isFalse);
    });
  });

  group('isYoutubeHost', () {
    test('accepts YouTube and its subdomains', () {
      expect(isYoutubeHost('youtube.com'), isTrue);
      expect(isYoutubeHost('www.youtube.com'), isTrue);
      expect(isYoutubeHost('MUSIC.YOUTUBE.COM'), isTrue);
      expect(isYoutubeHost('accounts.youtube.com'), isTrue);
    });

    test('rejects lookalikes and Google hosts', () {
      expect(isYoutubeHost('google.com'), isFalse);
      expect(isYoutubeHost('evilyoutube.com'), isFalse);
      expect(isYoutubeHost('notyoutube.com'), isFalse);
      expect(isYoutubeHost(''), isFalse);
    });
  });

  group('YoutubeLoginCookieCollector', () {
    test('ignores pages that are not YouTube', () {
      final collector = YoutubeLoginCookieCollector()
        ..addPage('accounts.google.com', [
          (name: 'SAPISID', value: 'google', domain: '.google.com'),
          (name: 'LOGIN_INFO', value: 'leak', domain: '.google.com'),
        ]);
      expect(collector.values, isEmpty);
      expect(collector.hasSapisid, isFalse);
      expect(collector.hasLoginInfo, isFalse);
    });

    test('keeps YouTube cookies and the newest value', () {
      final collector = YoutubeLoginCookieCollector()
        ..addPage('accounts.youtube.com', [
          (name: 'SAPISID', value: 'first', domain: '.youtube.com'),
        ])
        ..addPage('music.youtube.com', [
          (name: 'SAPISID', value: 'second', domain: '.youtube.com'),
          (name: 'LOGIN_INFO', value: 'info', domain: '.youtube.com'),
          (name: 'SID', value: '', domain: '.youtube.com'),
          (name: 'YT_HOME', value: 'x', domain: 'music.youtube.com'),
        ]);
      expect(collector.values['SAPISID'], 'second');
      expect(collector.values['LOGIN_INFO'], 'info');
      expect(collector.values.containsKey('SID'), isFalse);
      expect(collector.values['YT_HOME'], 'x');
      expect(collector.hasSapisid, isTrue);
      expect(collector.hasLoginInfo, isTrue);
    });

    test('drops cookies scoped to another domain', () {
      final collector = YoutubeLoginCookieCollector()
        ..addPage('music.youtube.com', [
          (name: 'LSID', value: 'google-account', domain: '.google.com'),
          (name: '__Secure-3PAPISID', value: 'secure', domain: '.youtube.com'),
        ]);
      expect(collector.values.containsKey('LSID'), isFalse);
      expect(collector.hasSapisid, isTrue);
    });

    test('clear empties the collection', () {
      final collector = YoutubeLoginCookieCollector()
        ..addPage('music.youtube.com', [
          (name: 'LOGIN_INFO', value: 'info', domain: '.youtube.com'),
        ]);
      collector.clear();
      expect(collector.values, isEmpty);
      expect(collector.hasLoginInfo, isFalse);
    });
  });

  group('buildYoutubeSessionCookies', () {
    test('normalizes YouTube cookies onto .youtube.com', () {
      final cookies = buildYoutubeSessionCookies({
        'SAPISID': 'sapisid',
        'LOGIN_INFO': 'info',
      });
      expect(cookies, hasLength(2));
      expect(cookies.every((c) => c.domain == '.youtube.com'), isTrue);
      expect(
        cookies.map((c) => c.name),
        containsAll(['SAPISID', 'LOGIN_INFO']),
      );
    });

    test('skips cookies dart:io cannot represent', () {
      final cookies = buildYoutubeSessionCookies({
        'bad name': 'value',
        'SAPISID': 'a b',
        'LOGIN_INFO': 'info',
      });
      expect(cookies, hasLength(1));
      expect(cookies.single.name, 'LOGIN_INFO');
    });
  });
}

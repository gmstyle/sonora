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
      expect(isYoutubeAuthFlowHost('gds.google.com'), isTrue);
    });

    test('treats catalog hosts as outside the flow', () {
      expect(isYoutubeAuthFlowHost('music.youtube.com'), isFalse);
      expect(isYoutubeAuthFlowHost('www.youtube.com'), isFalse);
    });
  });

  group('isMusicHost and isMusicUrl', () {
    test('matches only music.youtube.com host', () {
      expect(isMusicHost('music.youtube.com'), isTrue);
      expect(isMusicHost('MUSIC.YOUTUBE.COM'), isTrue);
      expect(isMusicHost('www.youtube.com'), isFalse);
      expect(isMusicHost('accounts.youtube.com'), isFalse);
      expect(isMusicHost(''), isFalse);
    });

    test('matches Music URLs and ignores continue query params', () {
      expect(isMusicUrl('https://music.youtube.com/'), isTrue);
      expect(isMusicUrl('https://music.youtube.com/library'), isTrue);
      expect(isMusicUrl(kYoutubeLoginUrl), isFalse);
      expect(
        isMusicUrl(
          'https://consent.youtube.com/?continue=https://music.youtube.com/',
        ),
        isFalse,
      );
      expect(
        isMusicUrl(
          'https://accounts.youtube.com/SetSID?continue=https%3A%2F%2Fmusic.youtube.com%2F',
        ),
        isFalse,
      );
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

  group('hasSapisidCookie', () {
    test('accepts SAPISID, __Secure-3PAPISID, and __Secure-1PAPISID', () {
      expect(hasSapisidCookie({'SAPISID': 'v'}), isTrue);
      expect(hasSapisidCookie({'__Secure-3PAPISID': 'v'}), isTrue);
      expect(hasSapisidCookie({'__Secure-1PAPISID': 'v'}), isTrue);
      expect(hasSapisidCookie({'SAPISID': ''}), isFalse);
      expect(hasSapisidCookie({'SID': 'v'}), isFalse);
    });
  });

  group('evaluateYoutubeLoginStep', () {
    test('waits when auth or SAPISID is missing', () {
      expect(
        evaluateYoutubeLoginStep(
          host: 'music.youtube.com',
          hasAuth: false,
          hasSapisid: true,
          hasLoginInfo: true,
          musicElapsed: const Duration(seconds: 10),
        ),
        YoutubeLoginStep.waiting,
      );
      expect(
        evaluateYoutubeLoginStep(
          host: 'music.youtube.com',
          hasAuth: true,
          hasSapisid: false,
          hasLoginInfo: true,
          musicElapsed: const Duration(seconds: 10),
        ),
        YoutubeLoginStep.waiting,
      );
    });

    test('waits on auth and consent hosts even with cookies present', () {
      for (final host in const [
        '',
        'accounts.google.com',
        'accounts.youtube.com',
        'consent.youtube.com',
      ]) {
        expect(
          evaluateYoutubeLoginStep(
            host: host,
            hasAuth: true,
            hasSapisid: true,
            hasLoginInfo: true,
            musicElapsed: const Duration(seconds: 10),
          ),
          YoutubeLoginStep.waiting,
        );
      }
    });

    test('redirects to Music from non-Music YouTube hosts after auth', () {
      expect(
        evaluateYoutubeLoginStep(
          host: 'www.youtube.com',
          hasAuth: true,
          hasSapisid: true,
          hasLoginInfo: true,
          musicElapsed: null,
        ),
        YoutubeLoginStep.openMusic,
      );
    });

    test('waits for 2s settle on Music when LOGIN_INFO is present', () {
      expect(
        evaluateYoutubeLoginStep(
          host: 'music.youtube.com',
          hasAuth: true,
          hasSapisid: true,
          hasLoginInfo: true,
          musicElapsed: const Duration(seconds: 1),
        ),
        YoutubeLoginStep.waiting,
      );
      expect(
        evaluateYoutubeLoginStep(
          host: 'music.youtube.com',
          hasAuth: true,
          hasSapisid: true,
          hasLoginInfo: true,
          musicElapsed: kYoutubeMusicSettle,
        ),
        YoutubeLoginStep.finish,
      );
    });

    test('waits up to 15s on Music when LOGIN_INFO is absent', () {
      expect(
        evaluateYoutubeLoginStep(
          host: 'music.youtube.com',
          hasAuth: true,
          hasSapisid: true,
          hasLoginInfo: false,
          musicElapsed: const Duration(seconds: 14),
        ),
        YoutubeLoginStep.waiting,
      );
      expect(
        evaluateYoutubeLoginStep(
          host: 'music.youtube.com',
          hasAuth: true,
          hasSapisid: true,
          hasLoginInfo: false,
          musicElapsed: kYoutubeMusicWait,
        ),
        YoutubeLoginStep.finish,
      );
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
      expect(collector.hasAuth, isFalse);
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
      expect(collector.hasAuth, isTrue);
      expect(collector.hasSapisid, isTrue);
      expect(collector.hasLoginInfo, isTrue);
    });

    test('recognizes __Secure-1PAPISID and drops non-YouTube domains', () {
      final collector = YoutubeLoginCookieCollector()
        ..addPage('music.youtube.com', [
          (name: 'LSID', value: 'google-account', domain: '.google.com'),
          (name: '__Secure-1PAPISID', value: 'secure', domain: '.youtube.com'),
        ]);
      expect(collector.values.containsKey('LSID'), isFalse);
      expect(collector.hasAuth, isTrue);
      expect(collector.hasSapisid, isTrue);
    });

    test('clear empties the collection', () {
      final collector = YoutubeLoginCookieCollector()
        ..addPage('music.youtube.com', [
          (name: 'LOGIN_INFO', value: 'info', domain: '.youtube.com'),
        ]);
      collector.clear();
      expect(collector.values, isEmpty);
      expect(collector.hasAuth, isFalse);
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

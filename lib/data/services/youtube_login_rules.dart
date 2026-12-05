import 'dart:io';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';

/// Google ServiceLogin continuing directly into Music where `account_menu`
/// and `LOGIN_INFO` settle.
const kYoutubeLoginUrl =
    'https://accounts.google.com/ServiceLogin?service=youtube&passive=false&continue=https%3A%2F%2Fmusic.youtube.com%2F';

/// YouTube Music home URL used when a post-login redirect lands elsewhere.
const kYoutubeMusicHomeUrl = 'https://music.youtube.com/';

/// Brief settle window on Music after auth cookies arrive so `ytcfg` populates.
const kYoutubeMusicSettle = Duration(seconds: 2);

/// Maximum time to wait on Music for `LOGIN_INFO` before finishing anyway.
const kYoutubeMusicWait = Duration(seconds: 15);

/// Cookie names that can produce a YouTube `SAPISIDHASH` authorization header.
const kSapisidCookieNames = <String>[
  'SAPISID',
  '__Secure-3PAPISID',
  '__Secure-1PAPISID',
];

/// A cookie read from a login web page, independent of the browser engine.
typedef LoginPageCookie = ({String name, String value, String domain});

/// Next action for a login browser polling cookies and the current host.
enum YoutubeLoginStep { waiting, openMusic, finish }

/// True while the browser is still inside Google's sign-in or consent flow.
///
/// YouTube writes `LOGIN_INFO` only after the redirect back to
/// `music.youtube.com`, so the login must not finish on these hosts.
bool isYoutubeAuthFlowHost(String host) {
  final lower = host.toLowerCase();
  if (lower.isEmpty) return true;
  return lower == 'accounts.youtube.com' ||
      lower == 'consent.youtube.com' ||
      lower == 'consent.google.com' ||
      lower.startsWith('accounts.google.') ||
      lower == 'myaccount.google.com' ||
      lower == 'gds.google.com' ||
      lower == 'myactivity.google.com' ||
      (lower.endsWith('.google.com') &&
          (lower.contains('accounts') || lower.contains('consent')));
}

/// True when [host] is YouTube Music itself.
bool isMusicHost(String host) => host.toLowerCase() == 'music.youtube.com';

/// True when [url] has YouTube Music as its host (never matches query params).
bool isMusicUrl(String url) => isMusicHost(Uri.tryParse(url)?.host ?? '');

/// True when [host] is YouTube itself or one of its subdomains.
///
/// Google account hosts are deliberately excluded: their `SAPISID`/`SID` values
/// differ from the YouTube ones and would overwrite the Music session.
bool isYoutubeHost(String host) {
  final lower = host.toLowerCase();
  return lower == 'youtube.com' || lower.endsWith('.youtube.com');
}

/// True when [values] contains a non-empty SAPISID variant.
bool hasSapisidCookie(Map<String, String> values) {
  for (final name in kSapisidCookieNames) {
    final value = values[name];
    if (value != null && value.isNotEmpty) return true;
  }
  return false;
}

/// Decides whether the login browser should keep waiting, navigate to
/// YouTube Music, or finish and apply cookies.
YoutubeLoginStep evaluateYoutubeLoginStep({
  required String host,
  required bool hasAuth,
  required bool hasSapisid,
  required bool hasLoginInfo,
  required Duration? musicElapsed,
}) {
  if (!hasAuth || !hasSapisid) return YoutubeLoginStep.waiting;
  if (isYoutubeAuthFlowHost(host)) return YoutubeLoginStep.waiting;
  if (!isMusicHost(host)) return YoutubeLoginStep.openMusic;
  final waited = musicElapsed ?? Duration.zero;
  if (!hasLoginInfo && waited < kYoutubeMusicWait) {
    return YoutubeLoginStep.waiting;
  }
  if (waited < kYoutubeMusicSettle) return YoutubeLoginStep.waiting;
  return YoutubeLoginStep.finish;
}

/// Collects the newest value of each cookie seen on YouTube pages.
///
/// A login browser reads cookies per page origin, so the same cookie can come
/// back more than once; the last non-empty value wins.
class YoutubeLoginCookieCollector {
  final Map<String, String> _values = {};

  /// Collected cookies in read order, `name` → `value`.
  Map<String, String> get values => Map.unmodifiable(_values);

  /// At least one non-empty YouTube auth cookie.
  bool get hasAuth => jarHasAuth(_values);

  /// Non-empty `SAPISID`, `__Secure-3PAPISID`, or `__Secure-1PAPISID`.
  bool get hasSapisid => hasSapisidCookie(_values);

  /// Non-empty `LOGIN_INFO`, which YouTube only writes once the session is real.
  bool get hasLoginInfo => jarHasLoginInfo(_values);

  /// Records the cookies read from a page on [host].
  ///
  /// Pages outside YouTube are ignored, and so are cookies scoped to another
  /// domain, so Google account cookies never reach the Dart session.
  void addPage(String host, Iterable<LoginPageCookie> cookies) {
    if (!isYoutubeHost(host)) return;
    for (final cookie in cookies) {
      if (cookie.value.isEmpty) continue;
      final domain = cookie.domain.startsWith('.')
          ? cookie.domain.substring(1)
          : cookie.domain;
      if (domain.isNotEmpty && !isYoutubeHost(domain)) continue;
      _values[cookie.name] = cookie.value;
    }
  }

  void clear() => _values.clear();
}

/// Builds the `.youtube.com` cookies applied to the Dart session.
///
/// [Cookie] rejects names or values it considers malformed; those are skipped
/// instead of failing the whole login.
List<Cookie> buildYoutubeSessionCookies(Map<String, String> values) {
  final cookies = <Cookie>[];
  for (final entry in values.entries) {
    try {
      cookies.add(Cookie(entry.key, entry.value)..domain = '.youtube.com');
    } catch (_) {
      // Skip a cookie dart:io cannot represent.
    }
  }
  return cookies;
}

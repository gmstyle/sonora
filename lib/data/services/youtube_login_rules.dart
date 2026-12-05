import 'dart:io';

/// A cookie read from a login web page, independent of the browser engine.
typedef LoginPageCookie = ({String name, String value, String domain});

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

/// True when [url] points at YouTube Music.
bool isMusicUrl(String url) => url.contains('music.youtube.com');

/// True when [host] is YouTube itself or one of its subdomains.
///
/// Google account hosts are deliberately excluded: their `SAPISID`/`SID` values
/// differ from the YouTube ones and would overwrite the Music session.
bool isYoutubeHost(String host) {
  final lower = host.toLowerCase();
  return lower == 'youtube.com' || lower.endsWith('.youtube.com');
}

/// Collects the newest value of each cookie seen on YouTube pages.
///
/// A login browser reads cookies per page origin, so the same cookie can come
/// back more than once; the last non-empty value wins.
class YoutubeLoginCookieCollector {
  final Map<String, String> _values = {};

  /// Collected cookies in read order, `name` → `value`.
  Map<String, String> get values => Map.unmodifiable(_values);

  /// Non-empty `SAPISID` or `__Secure-3PAPISID`.
  bool get hasSapisid {
    for (final name in const ['SAPISID', '__Secure-3PAPISID']) {
      final value = _values[name];
      if (value != null && value.isNotEmpty) return true;
    }
    return false;
  }

  /// Non-empty `LOGIN_INFO`, which YouTube only writes once the session is real.
  bool get hasLoginInfo => (_values['LOGIN_INFO'] ?? '').isNotEmpty;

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

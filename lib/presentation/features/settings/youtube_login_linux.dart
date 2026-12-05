import 'dart:async';
import 'dart:io';

import 'package:desktop_webview_window/desktop_webview_window.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/services/youtube_login_rules.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/youtube_account_provider.dart';
import 'device_link_qr_panel.dart';

/// What the Linux login panel resolved to.
enum _LinuxLoginOutcome { signedIn, cancelled, useDeviceLink }

/// Google sign-in on Linux through a native WebKitGTK window.
///
/// The page runs in its own window because `webview_flutter` has no Linux
/// implementation; this dialog only reports progress and offers Cancel. The
/// flow mirrors the Android WebView: wait for `SAPISID` + `LOGIN_INFO` on
/// `music.youtube.com`, then hand the cookies to [YoutubeAccountNotifier].
class YoutubeLoginLinuxDialog extends ConsumerStatefulWidget {
  const YoutubeLoginLinuxDialog({super.key});

  /// Google ServiceLogin continuing directly into Music, where `LOGIN_INFO`
  /// settles.
  static const loginUrl =
      'https://accounts.google.com/ServiceLogin?service=youtube&passive=false&continue=https%3A%2F%2Fmusic.youtube.com%2F';

  /// Keeps Google popups and `target=_blank` links in the same window.
  static const keepInViewScript = r'''
(() => {
  const go = (url) => { if (url) window.location.href = url; };
  window.open = function (url) { go(url); return window; };
  document.addEventListener('click', (event) => {
    const anchor = event.target && event.target.closest
        ? event.target.closest('a[target="_blank"]')
        : null;
    if (anchor && anchor.href) {
      event.preventDefault();
      go(anchor.href);
    }
  }, true);
})();
''';

  /// Opens the flow; returns true once the cookies have been applied.
  ///
  /// The QR device link stays available as the fallback when WebKitGTK is
  /// missing or Google refuses the embedded sign-in.
  static Future<bool?> open(BuildContext context) async {
    final outcome = await showDialog<_LinuxLoginOutcome>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: false,
      builder: (_) => const YoutubeLoginLinuxDialog(),
    );
    if (outcome == _LinuxLoginOutcome.useDeviceLink && context.mounted) {
      await DeviceLinkQrPanel.showAsDialog(context);
    }
    return outcome == _LinuxLoginOutcome.signedIn ? true : null;
  }

  @override
  ConsumerState<YoutubeLoginLinuxDialog> createState() =>
      _YoutubeLoginLinuxDialogState();
}

enum _Phase { starting, waiting, finishing, failed }

class _YoutubeLoginLinuxDialogState
    extends ConsumerState<YoutubeLoginLinuxDialog> {
  /// Give Music a moment after `LOGIN_INFO` so `ytcfg` is populated.
  static const _musicSettle = Duration(seconds: 2);

  final _collector = YoutubeLoginCookieCollector();
  Webview? _webview;
  Timer? _poll;
  _Phase _phase = _Phase.starting;
  DateTime? _musicSince;
  bool _polling = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_start());
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    unawaited(_cleanup());
    super.dispose();
  }

  Future<void> _start() async {
    _poll?.cancel();
    _collector.clear();
    _musicSince = null;
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() => _phase = _Phase.starting);
    if (!Platform.isLinux) {
      setState(() => _phase = _Phase.failed);
      return;
    }
    try {
      // Never carry a previous session into the login window.
      await WebviewWindow.clearAll();
      final webview = await WebviewWindow.create(
        configuration: CreateConfiguration(
          windowWidth: 520,
          windowHeight: 780,
          title: l10n.accountSignIn,
        ),
      );
      if (!mounted) {
        unawaited(webview.close());
        return;
      }
      _webview = webview;
      await webview.addScriptToExecuteOnDocumentCreated(
        YoutubeLoginLinuxDialog.keepInViewScript,
      );
      unawaited(
        webview.onClose.then((_) {
          if (_done || _phase == _Phase.finishing) return;
          _poll?.cancel();
          _pop(_LinuxLoginOutcome.cancelled);
        }),
      );
      await webview.launch(YoutubeLoginLinuxDialog.loginUrl);
      if (!mounted) return;
      setState(() => _phase = _Phase.waiting);
      _poll = Timer.periodic(
        const Duration(seconds: 1),
        (_) => unawaited(_check()),
      );
    } catch (e) {
      debugPrint('YT login (linux): start failed: $e');
      await _cleanup();
      if (mounted) setState(() => _phase = _Phase.failed);
    }
  }

  Future<void> _check() async {
    final webview = _webview;
    if (webview == null || _polling || _done) return;
    if (_phase == _Phase.finishing || _phase == _Phase.failed) return;
    _polling = true;
    try {
      String? href;
      try {
        final raw = await webview.evaluateJavaScript('String(location.href)');
        href = raw is String ? raw.trim() : null;
      } catch (_) {
        // The page may still be loading; the navigation state is enough.
      }
      href ??= webview.navigationState.value.url;

      final cookies = await webview.getAllCookies();
      final host = Uri.tryParse(href ?? '')?.host ?? '';
      _collector.addPage(host, [
        for (final cookie in cookies)
          (name: cookie.name, value: cookie.value, domain: cookie.domain),
      ]);

      if (isMusicUrl(href ?? '') && _collector.hasSapisid) {
        _musicSince ??= DateTime.now();
        final settled = DateTime.now().difference(_musicSince!) >= _musicSettle;
        if (_collector.hasLoginInfo && settled) {
          await _finish();
        }
      } else {
        _musicSince = null;
      }
    } catch (e) {
      debugPrint('YT login (linux): check failed: $e');
    } finally {
      _polling = false;
    }
  }

  Future<void> _finish() async {
    if (_phase == _Phase.finishing || _done) return;
    _poll?.cancel();
    _poll = null;
    setState(() => _phase = _Phase.finishing);

    final cookies = buildYoutubeSessionCookies(_collector.values);
    debugPrint(
      'YT login (linux): finishing cookies=${cookies.length} '
      'LOGIN_INFO=${_collector.hasLoginInfo}',
    );
    try {
      await ref.read(youtubeAccountProvider.notifier).applyCookies(cookies);
      await _cleanup();
      _pop(_LinuxLoginOutcome.signedIn);
    } catch (e) {
      debugPrint('YT login (linux): apply failed: $e');
      await _cleanup();
      if (mounted) setState(() => _phase = _Phase.failed);
    }
  }

  Future<void> _cleanup() async {
    _poll?.cancel();
    _poll = null;
    final webview = _webview;
    _webview = null;
    if (webview != null) {
      try {
        await webview.close();
      } catch (_) {
        // Already closed by the user.
      }
    }
    if (!Platform.isLinux) return;
    try {
      await WebviewWindow.clearAll();
    } catch (_) {
      // WebKitGTK unavailable; nothing was stored.
    }
  }

  void _cancel() {
    unawaited(_cleanup());
    _pop(_LinuxLoginOutcome.cancelled);
  }

  void _useDeviceLink() {
    unawaited(_cleanup());
    _pop(_LinuxLoginOutcome.useDeviceLink);
  }

  void _retry() => unawaited(_start());

  void _pop(_LinuxLoginOutcome outcome) {
    if (_done || !mounted) return;
    _done = true;
    Navigator.of(context).pop(outcome);
  }

  String _hintText(AppLocalizations l10n) {
    return switch (_phase) {
      _Phase.starting => l10n.accountLoginDesktopStarting,
      _Phase.waiting => l10n.accountLoginDesktopHint,
      _Phase.finishing => l10n.accountLoginDesktopFinishing,
      _Phase.failed => l10n.accountLoginDesktopFailed,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final failed = _phase == _Phase.failed;
    final busy = !failed;

    return PopScope(
      canPop: false,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      failed ? LucideIcons.circleAlert : LucideIcons.logIn,
                      color: failed
                          ? theme.colorScheme.error
                          : theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.accountSignIn,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(_hintText(l10n), style: theme.textTheme.bodyMedium),
                const SizedBox(height: 20),
                if (busy) const LinearProgressIndicator(),
                if (busy) const SizedBox(height: 20),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: failed
                      ? [
                          TextButton(
                            onPressed: _useDeviceLink,
                            child: Text(l10n.accountLoginUseQr),
                          ),
                          FilledButton(
                            onPressed: _retry,
                            child: Text(l10n.retry),
                          ),
                        ]
                      : [
                          TextButton(
                            onPressed: _phase == _Phase.finishing
                                ? null
                                : _cancel,
                            child: Text(l10n.cancel),
                          ),
                        ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

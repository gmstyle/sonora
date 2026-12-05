import 'dart:async';

import 'package:desktop_webview_window/desktop_webview_window.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/platform_utils.dart';
import '../../../data/services/desktop_web_session.dart';
import '../../../data/services/youtube_login_rules.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/youtube_account_provider.dart';
import 'device_link_qr_panel.dart';

/// What the Linux login panel resolved to.
enum _LinuxLoginOutcome { signedIn, cancelled, useDeviceLink }

/// Google sign-in on Linux through a native WebKitGTK window.
///
/// The page runs in its own window because `webview_flutter` has no Linux
/// implementation; this dialog only reports progress and offers Cancel / QR
/// fallback. The flow mirrors the Android WebView: wait for `SAPISID` +
/// `LOGIN_INFO` on `music.youtube.com` (redirecting to Music if auth lands on
/// another YouTube page), then hand the cookies to [YoutubeAccountNotifier].
class YoutubeLoginLinuxDialog extends ConsumerStatefulWidget {
  const YoutubeLoginLinuxDialog({
    super.key,
    @visibleForTesting this.createWebview,
    @visibleForTesting this.clearWebSession,
    @visibleForTesting this.pollInterval = const Duration(seconds: 1),
    @visibleForTesting this.now,
  });

  final Future<Webview> Function(CreateConfiguration configuration)?
  createWebview;
  final Future<void> Function()? clearWebSession;
  final Duration pollInterval;
  final DateTime Function()? now;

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
  final _collector = YoutubeLoginCookieCollector();
  Webview? _webview;
  Timer? _poll;
  _Phase _phase = _Phase.starting;
  DateTime? _musicSince;
  bool _openedMusic = false;
  bool _polling = false;
  bool _done = false;
  Future<void>? _cleanupFuture;

  Future<Webview> _createWebview(CreateConfiguration configuration) {
    final factory = widget.createWebview;
    if (factory != null) return factory(configuration);
    return WebviewWindow.create(configuration: configuration);
  }

  Future<void> _clearSession() {
    final clear = widget.clearWebSession;
    if (clear != null) return clear();
    return clearDesktopWebSession();
  }

  DateTime _now() => (widget.now ?? DateTime.now)();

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
    _poll = null;
    _collector.clear();
    _musicSince = null;
    _openedMusic = false;
    _cleanupFuture = null;
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() => _phase = _Phase.starting);
    if (widget.createWebview == null && !isLinux) {
      setState(() => _phase = _Phase.failed);
      return;
    }
    try {
      // Never carry a previous session into the login window.
      await _clearSession();
      final webview = await _createWebview(
        CreateConfiguration(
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
          if (!identical(_webview, webview)) return;
          if (_done || _phase == _Phase.finishing || _phase == _Phase.failed) {
            return;
          }
          _poll?.cancel();
          _poll = null;
          _webview = null;
          unawaited(_cleanup());
          _pop(_LinuxLoginOutcome.cancelled);
        }),
      );
      await webview.launch(kYoutubeLoginUrl);
      if (!mounted) {
        await _cleanup();
        return;
      }
      setState(() => _phase = _Phase.waiting);
      _poll = Timer.periodic(widget.pollInterval, (_) => unawaited(_check()));
    } catch (e) {
      debugPrint('YT login (linux): start failed: $e');
      await _cleanup();
      if (mounted) setState(() => _phase = _Phase.failed);
    }
  }

  Future<void> _ensureMusic(Webview webview) async {
    if (_openedMusic) return;
    _openedMusic = true;
    debugPrint('YT login (linux): opening music.youtube.com');
    await webview.launch(kYoutubeMusicHomeUrl);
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

      final now = _now();
      if (isMusicHost(host) && _collector.hasAuth && _collector.hasSapisid) {
        _musicSince ??= now;
      } else {
        _musicSince = null;
      }

      final step = evaluateYoutubeLoginStep(
        host: host,
        hasAuth: _collector.hasAuth,
        hasSapisid: _collector.hasSapisid,
        hasLoginInfo: _collector.hasLoginInfo,
        musicElapsed: _musicSince == null ? null : now.difference(_musicSince!),
      );
      switch (step) {
        case YoutubeLoginStep.waiting:
          break;
        case YoutubeLoginStep.openMusic:
          await _ensureMusic(webview);
        case YoutubeLoginStep.finish:
          await _finish();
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

    debugPrint(
      'YT login (linux): finishing cookies=${_collector.values.length} '
      'LOGIN_INFO=${_collector.hasLoginInfo}',
    );
    try {
      await ref
          .read(youtubeAccountProvider.notifier)
          .applyCookieMap(_collector.values);
      await _cleanup();
      _pop(_LinuxLoginOutcome.signedIn);
    } catch (e) {
      debugPrint('YT login (linux): apply failed: $e');
      await _cleanup();
      if (mounted) setState(() => _phase = _Phase.failed);
    }
  }

  Future<void> _cleanup() => _cleanupFuture ??= _performCleanup();

  Future<void> _performCleanup() async {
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
    await _clearSession();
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
    final finishing = _phase == _Phase.finishing;
    final busy = !failed;

    final actions = switch (_phase) {
      _Phase.failed => <Widget>[
        TextButton(
          onPressed: _useDeviceLink,
          child: Text(l10n.accountLoginUseQr),
        ),
        FilledButton(onPressed: _retry, child: Text(l10n.retry)),
      ],
      _Phase.waiting => <Widget>[
        TextButton(
          onPressed: _useDeviceLink,
          child: Text(l10n.accountLoginUseQr),
        ),
        TextButton(onPressed: _cancel, child: Text(l10n.cancel)),
      ],
      _Phase.starting || _Phase.finishing => <Widget>[
        TextButton(
          onPressed: finishing ? null : _cancel,
          child: Text(l10n.cancel),
        ),
      ],
    };

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !finishing) _cancel();
      },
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
                    IconButton(
                      icon: const Icon(LucideIcons.x),
                      tooltip: l10n.close,
                      onPressed: finishing ? null : _cancel,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(_hintText(l10n), style: theme.textTheme.bodyMedium),
                const SizedBox(height: 20),
                if (busy) const LinearProgressIndicator(),
                if (busy) const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 8,
                    children: actions,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

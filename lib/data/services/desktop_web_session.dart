import 'dart:io';

import 'package:desktop_webview_window/desktop_webview_window.dart';

/// Clears the native WebKitGTK profile used by the Linux Google sign-in.
///
/// Cookies live in memory and die with the process, but `localstorage`,
/// `indexeddb` and service workers persist on disk, so sign-out and a revoked
/// session must wipe the whole profile. No-op on Android.
Future<void> clearDesktopWebSession() async {
  if (!Platform.isLinux) return;
  try {
    await WebviewWindow.clearAll();
  } catch (_) {
    // WebKitGTK unavailable: no profile was created.
  }
}

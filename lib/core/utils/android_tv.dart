import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Detects Android TV / Leanback / remote-only boxes via MainActivity, with a
/// fallback to the value cached by `SonoraApplication` in SharedPreferences so
/// headless `AudioService` startups and cold-boot channel races still detect TV.
///
/// Combines uiMode, leanback features, `ro.build.characteristics=tv`, and
/// missing touchscreen — hybrid STBs often omit FEATURE_LEANBACK alone.
class AndroidTv {
  static const _channel = MethodChannel('com.gmstyle.sonora/android_tv');

  /// Key written natively by `AndroidTvDetector.cacheInPreferences` into
  /// `FlutterSharedPreferences` (without the `flutter.` prefix).
  static const String nativeCachePrefKey = 'sonora_native_is_android_tv';

  /// Compile-time override (`--dart-define=FORCE_TV=true`) for previewing the
  /// Android TV shell on desktop or non-TV devices in non-release builds.
  static const bool _forceTvDefine = bool.fromEnvironment('FORCE_TV');

  /// Whether the current device should use the TV shell.
  ///
  /// Non-release builds can force TV mode via `--dart-define=FORCE_TV=true`.
  /// Otherwise returns `false` off Android. When the `MainActivity` method
  /// channel is not yet registered (e.g. headless `AudioService` warmup at boot
  /// or an early cold-start race), falls back to [prefs]'s [nativeCachePrefKey]
  /// or retries the channel briefly.
  static Future<bool> isAndroidTv({
    SharedPreferences? prefs,
    @visibleForTesting bool? isAndroidOverride,
    @visibleForTesting bool? forceTvOverride,
    @visibleForTesting Duration retryDelay = const Duration(milliseconds: 100),
  }) async {
    if (!kReleaseMode && (forceTvOverride ?? _forceTvDefine)) return true;
    if (!(isAndroidOverride ?? Platform.isAndroid)) return false;
    final direct = await _invokeIsAndroidTv();
    if (direct != null) return direct;

    final cached = prefs?.getBool(nativeCachePrefKey);
    if (cached != null) return cached;

    for (var attempt = 0; attempt < 2; attempt++) {
      await Future<void>.delayed(retryDelay);
      final retried = await _invokeIsAndroidTv();
      if (retried != null) return retried;
    }
    return false;
  }

  static Future<bool?> _invokeIsAndroidTv() async {
    try {
      return await _channel.invokeMethod<bool>('isAndroidTv');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Native detection signals for debug logs.
  static Future<Map<String, Object?>> diagnostics() async {
    if (!Platform.isAndroid) return const {};
    try {
      final raw = await _channel.invokeMethod<Map<Object?, Object?>>(
        'tvDiagnostics',
      );
      if (raw == null) return const {};
      return raw.map((key, value) => MapEntry(key.toString(), value));
    } on PlatformException {
      return const {};
    } on MissingPluginException {
      return const {};
    }
  }

  /// Logs [diagnostics] once at startup (debug builds only).
  static Future<void> debugLogDetection() async {
    if (!kDebugMode || !Platform.isAndroid) return;
    final info = await diagnostics();
    debugPrint('[AndroidTv] detection=$info');
  }
}

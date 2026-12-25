import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sonora/core/utils/android_tv.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.gmstyle.sonora/android_tv');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test(
    'returns channel value when available and overrides cached pref',
    () async {
      SharedPreferences.setMockInitialValues({
        AndroidTv.nativeCachePrefKey: false,
      });
      final prefs = await SharedPreferences.getInstance();

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'isAndroidTv') return true;
            return null;
          });

      expect(
        await AndroidTv.isAndroidTv(
          prefs: prefs,
          isAndroidOverride: true,
          retryDelay: Duration.zero,
        ),
        isTrue,
      );
    },
  );

  test(
    'falls back to cached true when channel throws MissingPluginException',
    () async {
      SharedPreferences.setMockInitialValues({
        AndroidTv.nativeCachePrefKey: true,
      });
      final prefs = await SharedPreferences.getInstance();

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);

      expect(
        await AndroidTv.isAndroidTv(
          prefs: prefs,
          isAndroidOverride: true,
          retryDelay: Duration.zero,
        ),
        isTrue,
      );
    },
  );

  test(
    'falls back to cached false when channel throws MissingPluginException',
    () async {
      SharedPreferences.setMockInitialValues({
        AndroidTv.nativeCachePrefKey: false,
      });
      final prefs = await SharedPreferences.getInstance();

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);

      expect(
        await AndroidTv.isAndroidTv(
          prefs: prefs,
          isAndroidOverride: true,
          retryDelay: Duration.zero,
        ),
        isFalse,
      );
    },
  );

  test(
    'retries channel when uncached and channel registers shortly after startup',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      var attempts = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'isAndroidTv') {
              attempts++;
              if (attempts == 1) {
                throw MissingPluginException('not registered yet');
              }
              return true;
            }
            return null;
          });

      expect(
        await AndroidTv.isAndroidTv(
          prefs: prefs,
          isAndroidOverride: true,
          retryDelay: Duration.zero,
        ),
        isTrue,
      );
      expect(attempts, 2);
    },
  );

  test(
    'returns false immediately off Android without touching channel',
    () async {
      var called = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            called = true;
            return true;
          });

      expect(
        await AndroidTv.isAndroidTv(
          isAndroidOverride: false,
          retryDelay: Duration.zero,
        ),
        isFalse,
      );
      expect(called, isFalse);
    },
  );

  test(
    'returns true immediately off Android when forceTvOverride is true',
    () async {
      var called = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            called = true;
            return false;
          });

      expect(
        await AndroidTv.isAndroidTv(
          isAndroidOverride: false,
          forceTvOverride: true,
          retryDelay: Duration.zero,
        ),
        isTrue,
      );
      expect(called, isFalse);
    },
  );
}

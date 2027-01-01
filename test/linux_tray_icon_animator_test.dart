import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sonora/core/utils/linux_tray_icon_animator.dart';

void main() {
  group('tray bar frame generation', () {
    test('matches six-bar wave rhythm and bounds', () {
      expect(kTrayBarCount, 6);
      for (var i = 0; i < kTrayBarCount; i++) {
        final h = trayBarHeightFraction(i, 0.25);
        expect(h, greaterThanOrEqualTo(0.24));
        expect(h, lessThanOrEqualTo(0.80));
      }
      // Different bars must have different heights at the same phase.
      final heights = List.generate(
        kTrayBarCount,
        (i) => trayBarHeightFraction(i, 0.0),
      );
      expect(heights.toSet().length, greaterThan(1));
    });

    test('renders valid 64x64 RGBA PNG frames that animate across a cycle', () {
      final frames = generateTrayBarFramesPng(
        size: 64,
        barCount: 6,
        frameCount: 4,
      );
      expect(frames, hasLength(4));

      for (final png in frames) {
        // Standard PNG signature.
        expect(png.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
        final ihdr = ByteData.sublistView(png, 16, 29);
        expect(ihdr.getUint32(0), 64); // width
        expect(ihdr.getUint32(4), 64); // height
        expect(ihdr.getUint8(8), 8); // bit depth
        expect(ihdr.getUint8(9), 6); // RGBA color type
      }

      expect(frames[0], isNot(equals(frames[1])));
      expect(frames[1], isNot(equals(frames[2])));
    });

    test('base64 helper emits one encoded frame per animation step', () {
      final frames = generateTrayBarFramesBase64(frameCount: 3);
      expect(frames, hasLength(3));
      for (final f in frames) {
        expect(f, isNotEmpty);
      }
    });
  });

  group('TrayIconAnimator', () {
    test('cycles frames while animating and restores static on stop', () async {
      final events = <String>[];
      final animator = TrayIconAnimator(
        frameCount: 3,
        frameInterval: const Duration(milliseconds: 15),
        onShowFrame: (index) => events.add('f$index'),
        onShowStatic: () => events.add('static'),
      );
      addTearDown(animator.dispose);

      // No-op when already idle.
      animator.update(shouldAnimate: false);
      expect(events, isEmpty);

      // Starts immediately on frame 0 and advances.
      animator.update(shouldAnimate: true);
      expect(animator.isAnimating, isTrue);
      expect(events, ['f0']);

      await Future<void>.delayed(const Duration(milliseconds: 55));
      expect(events.length, greaterThanOrEqualTo(3));
      expect(events.take(3), ['f0', 'f1', 'f2']);

      // Stopping restores static immediately and halts further ticks.
      animator.update(shouldAnimate: false);
      expect(animator.isAnimating, isFalse);
      expect(events.last, 'static');
      final countAtStop = events.length;

      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(events.length, countAtStop);
    });

    test('dispose stops timer and suppresses further updates', () async {
      final events = <String>[];
      final animator = TrayIconAnimator(
        frameCount: 2,
        frameInterval: const Duration(milliseconds: 15),
        onShowFrame: (index) => events.add('f$index'),
        onShowStatic: () => events.add('static'),
      );

      animator.update(shouldAnimate: true);
      final countBeforeDispose = events.length;
      animator.dispose();
      animator.update(shouldAnimate: false);

      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(animator.isDisposed, isTrue);
      expect(events.length, countBeforeDispose);
    });
  });
}

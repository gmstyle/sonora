import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonora/presentation/providers/settings_provider.dart';
import 'package:sonora/presentation/shared/widgets/thumbnail_widget.dart';
import 'package:sonora/presentation/shared/widgets/vinyl_artwork.dart';

class _StillSettings extends SettingsNotifier {
  @override
  Settings build() => const Settings(reduceEffects: true);
}

class _AnimatedSettings extends SettingsNotifier {
  @override
  Settings build() => const Settings(reduceEffects: false);
}

void main() {
  test('label shrinks toward a 12-inch record as the disc grows', () {
    expect(vinylLabelFraction(44), closeTo(0.64, 0.001));
    expect(vinylLabelFraction(320), closeTo(0.38, 0.001));
    expect(vinylLabelFraction(600), closeTo(0.38, 0.001));
    expect(vinylLabelFraction(180), lessThan(vinylLabelFraction(80)));
  });

  test('tonearm pivot sits off the platter and the needle on the grooves', () {
    const size = 320.0;
    final fraction = vinylLabelFraction(size);
    final anchors = vinylTonearmAnchors(size, fraction);
    final center = const Offset(size / 2, size / 2);
    final radius = size / 2;
    final labelRadius = radius * fraction;

    expect((anchors.pivot - center).distance, greaterThan(radius));
    expect(anchors.pivot.dx, inInclusiveRange(0, size));
    expect(anchors.pivot.dy, inInclusiveRange(0, size));

    final stylusDist = (anchors.stylus - center).distance;
    expect(stylusDist, greaterThan(labelRadius));
    expect(stylusDist, lessThan(radius * 0.98));
  });

  test('engaged tonearm reaches lower-right grooves with realistic length', () {
    for (final size in [320.0, 44.0]) {
      final fraction = vinylLabelFraction(size);
      final anchors = vinylTonearmAnchors(size, fraction, engagement: 1.0);
      final center = Offset(size / 2, size / 2);
      final radius = size / 2;
      final labelRadius = radius * fraction;

      expect(anchors.stylus.dx, greaterThan(center.dx));
      expect(anchors.stylus.dy, greaterThan(center.dy));
      expect(
        (anchors.stylus - anchors.pivot).distance,
        greaterThan(size * 0.55),
      );

      final stylusDist = (anchors.stylus - center).distance;
      expect(stylusDist, greaterThan(labelRadius));
      expect(stylusDist, lessThan(radius * 0.98));
    }
  });

  test('parked tonearm pivots off the platter keeping rigid arm length', () {
    const size = 320.0;
    final fraction = vinylLabelFraction(size);
    final engaged = vinylTonearmAnchors(size, fraction, engagement: 1.0);
    final parked = vinylTonearmAnchors(size, fraction, engagement: 0.0);
    final center = const Offset(size / 2, size / 2);
    final radius = size / 2;

    expect(parked.pivot, engaged.pivot);
    expect(
      (parked.stylus - parked.pivot).distance,
      closeTo((engaged.stylus - engaged.pivot).distance, 0.01),
    );
    expect((parked.stylus - center).distance, greaterThan(radius));
    expect(parked.stylus.dx, inInclusiveRange(0, size));
    expect(parked.stylus.dy, inInclusiveRange(0, size));
  });

  test('spindle stays a pinhole, not a CD hub', () {
    expect(vinylSpindleDiameter(320), closeTo(320 * 0.026, 0.01));
    expect(vinylSpindleDiameter(320), lessThan(320 * (11 / 48)));
    expect(vinylSpindleDiameter(44), 3);
  });

  testWidgets('album art is the center label', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [settingsProvider.overrideWith(_StillSettings.new)],
        child: const MaterialApp(
          home: Scaffold(
            body: VinylArtwork(imageUrl: null, size: 320, isPlaying: false),
          ),
        ),
      ),
    );

    final thumb = tester.widget<ThumbnailWidget>(find.byType(ThumbnailWidget));
    expect(thumb.size, closeTo(320 * vinylLabelFraction(320), 0.5));
    expect(thumb.size, lessThan(320 * 0.5));
    expect(find.byType(CustomPaint), findsWidgets);
  });

  testWidgets('tonearm animates cleanly when isPlaying toggles', (
    tester,
  ) async {
    Future<void> pumpPlaying(bool isPlaying, {required bool reduceEffects}) {
      return tester.pumpWidget(
        ProviderScope(
          overrides: [
            settingsProvider.overrideWith(
              reduceEffects ? _StillSettings.new : _AnimatedSettings.new,
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: VinylArtwork(
                imageUrl: null,
                size: 320,
                isPlaying: isPlaying,
              ),
            ),
          ),
        ),
      );
    }

    await pumpPlaying(false, reduceEffects: false);
    await tester.pump(const Duration(milliseconds: 100));

    await pumpPlaying(true, reduceEffects: false);
    await tester.pump(const Duration(milliseconds: 260));
    await tester.pump(const Duration(milliseconds: 300));

    await pumpPlaying(false, reduceEffects: false);
    await tester.pump(const Duration(milliseconds: 600));

    await pumpPlaying(true, reduceEffects: true);
    await tester.pump();
    expect(find.byType(VinylArtwork), findsOneWidget);
  });
}

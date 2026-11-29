import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonora/presentation/shared/widgets/ask_icon.dart';

void main() {
  testWidgets('AskIcon paints the bundled Ask mark at the requested size', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: AskIcon(size: 32))),
      ),
    );

    final svg = tester.widget<SvgPicture>(find.byType(SvgPicture));
    expect(svg.width, 32);
    expect(svg.height, 32);
    expect(svg.bytesLoader, isA<SvgAssetLoader>());
  });

  testWidgets('AskIcon tints the mark with the surrounding IconTheme', (
    tester,
  ) async {
    const tint = Color(0xFF00FFCC);
    await tester.pumpWidget(
      const MaterialApp(
        home: IconTheme(
          data: IconThemeData(color: tint),
          child: AskIcon(),
        ),
      ),
    );

    final svg = tester.widget<SvgPicture>(find.byType(SvgPicture));
    expect(svg.colorFilter, const ColorFilter.mode(tint, BlendMode.srcIn));
  });

  test('the Ask mark asset is bundled', () async {
    final data = await rootBundle.load('assets/icons/ask_icon.svg');
    expect(data.lengthInBytes, greaterThan(0));
  });
}

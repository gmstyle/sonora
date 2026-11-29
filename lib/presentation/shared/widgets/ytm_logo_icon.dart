import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Monochrome adaptive YouTube Music logo icon that inherits [IconTheme] color.
class YtmLogoIcon extends StatelessWidget {
  final double size;
  final Color? color;
  final bool filled;

  const YtmLogoIcon({
    super.key,
    this.size = 24,
    this.color,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedColor =
        color ??
        IconTheme.of(context).color ??
        Theme.of(context).colorScheme.onSurface;

    return Semantics(
      excludeSemantics: true,
      child: CustomPaint(
        size: Size.square(size),
        painter: _YtmLogoPainter(color: resolvedColor, filled: filled),
      ),
    );
  }
}

class _YtmLogoPainter extends CustomPainter {
  final Color color;
  final bool filled;

  const _YtmLogoPainter({required this.color, required this.filled});

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = side * 0.43;
    final innerRingRadius = side * 0.25;
    final playRadius = side * 0.135;

    final trianglePath = Path()
      ..moveTo(center.dx + playRadius, center.dy)
      ..lineTo(center.dx - playRadius * 0.58, center.dy - playRadius * 0.86)
      ..lineTo(center.dx - playRadius * 0.58, center.dy + playRadius * 0.86)
      ..close();

    if (filled) {
      canvas.saveLayer(Offset.zero & size, Paint());
      canvas.drawCircle(
        center,
        outerRadius,
        Paint()
          ..color = color
          ..style = PaintingStyle.fill
          ..isAntiAlias = true,
      );
      final cutoutPaint = Paint()
        ..blendMode = BlendMode.clear
        ..isAntiAlias = true;
      canvas.drawCircle(
        center,
        innerRingRadius,
        cutoutPaint
          ..style = PaintingStyle.stroke
          ..strokeWidth = side * 0.065,
      );
      canvas.drawPath(
        trianglePath,
        Paint()
          ..blendMode = BlendMode.clear
          ..style = PaintingStyle.fill
          ..isAntiAlias = true,
      );
      canvas.restore();
      return;
    }

    canvas.drawCircle(
      center,
      outerRadius,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = side * 0.075
        ..isAntiAlias = true,
    );
    canvas.drawCircle(
      center,
      innerRingRadius,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = side * 0.06
        ..isAntiAlias = true,
    );
    canvas.drawPath(
      trianglePath,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(_YtmLogoPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.filled != filled;
}

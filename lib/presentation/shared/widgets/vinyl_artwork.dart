import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/settings_provider.dart';
import 'thumbnail_widget.dart';
import 'scale_button.dart';

/// Diameter of the paper label as a fraction of the disc.
///
/// A 12" label is about a third of the record. Under the full player
/// that fraction would shrink the cover to a speck, so the label grows
/// as [size] shrinks, down to the 44px mini-player art.
@visibleForTesting
double vinylLabelFraction(double size) {
  final t = ((size - 44) / (320 - 44)).clamp(0.0, 1.0);
  return 0.64 + (0.38 - 0.64) * t;
}

/// Spindle hole. A real 12" hole is ~2.6% of the disc; the clamp keeps
/// it visible on the 44px mini player.
@visibleForTesting
double vinylSpindleDiameter(double discSize) {
  return (discSize * 0.026).clamp(3.0, 12.0);
}

/// Pivot and stylus of the tonearm, in the widget's square.
///
/// The pivot sits in the top-right corner, off the platter. When engaged
/// (`engagement == 1.0`), the stylus rests on the lower-right groove band,
/// outside the paper label. When parked (`engagement == 0.0`), the arm swings
/// outward off the platter rim as a single rigid body.
@visibleForTesting
class VinylTonearmAnchors {
  final Offset pivot;
  final Offset stylus;

  const VinylTonearmAnchors({required this.pivot, required this.stylus});
}

@visibleForTesting
VinylTonearmAnchors vinylTonearmAnchors(
  double size,
  double labelFraction, {
  double engagement = 1.0,
}) {
  final layout = _TonearmLayout.compute(size, labelFraction, engagement);
  return VinylTonearmAnchors(pivot: layout.pivot, stylus: layout.stylus);
}

class _TonearmLayout {
  const _TonearmLayout({
    required this.side,
    required this.pivot,
    required this.shaftAngle,
    required this.u,
    required this.v,
    required this.headDir,
    required this.headInward,
    required this.headOuter,
    required this.headBack,
    required this.headFront,
    required this.stylus,
  });

  static const double kPivotX = 0.915;
  static const double kPivotY = 0.150;
  static const double kBendStart = 0.43;
  static const double kBendControl = 0.515;
  static const double kBendEndA = 0.560;
  static const double kBendEndB = 0.025;
  static const double kHeadLength = 0.082;
  static const double kOverhang = 0.012;
  static const double kParkedShaftAngle = 83.5 * math.pi / 180;

  static final double _headOffsetAngle = math.atan2(
    kBendEndB,
    kBendEndA - kBendControl,
  );
  static final double _stylusLocalA =
      kBendEndA + (kHeadLength + kOverhang) * math.cos(_headOffsetAngle);
  static final double _stylusLocalB =
      kBendEndB + (kHeadLength + kOverhang) * math.sin(_headOffsetAngle);
  static final double _effectiveLengthFactor = math.sqrt(
    _stylusLocalA * _stylusLocalA + _stylusLocalB * _stylusLocalB,
  );
  static final double _chordAngle = math.atan2(_stylusLocalB, _stylusLocalA);

  final double side;
  final Offset pivot;
  final double shaftAngle;
  final Offset u;
  final Offset v;
  final Offset headDir;
  final Offset headInward;
  final Offset headOuter;
  final Offset headBack;
  final Offset headFront;
  final Offset stylus;

  Offset point(double a, double b) => pivot + u * (a * side) + v * (b * side);

  factory _TonearmLayout.compute(
    double side,
    double labelFraction,
    double engagement,
  ) {
    final center = Offset(side / 2, side / 2);
    final radius = side / 2;
    final labelRadius = radius * labelFraction;
    final grooveMid = (labelRadius + radius * 0.055 + radius * 0.955) / 2;
    final pivot = Offset(side * kPivotX, side * kPivotY);

    final toCenter = center - pivot;
    final d = toCenter.distance;
    final alphaPC = math.atan2(toCenter.dy, toCenter.dx);
    final effectiveLength = _effectiveLengthFactor * side;
    final cosGamma =
        ((d * d + effectiveLength * effectiveLength - grooveMid * grooveMid) /
                (2 * d * effectiveLength))
            .clamp(-1.0, 1.0);
    final engagedShaftAngle = alphaPC - math.acos(cosGamma) - _chordAngle;

    final t = engagement.clamp(0.0, 1.0);
    final shaftAngle =
        kParkedShaftAngle + (engagedShaftAngle - kParkedShaftAngle) * t;
    final u = Offset(math.cos(shaftAngle), math.sin(shaftAngle));
    final v = Offset(-math.sin(shaftAngle), math.cos(shaftAngle));

    final headAngle = shaftAngle + _headOffsetAngle;
    final headDir = Offset(math.cos(headAngle), math.sin(headAngle));
    final headInward = Offset(-headDir.dy, headDir.dx);
    final headOuter = Offset(headDir.dy, -headDir.dx);

    final headBack = pivot + u * (kBendEndA * side) + v * (kBendEndB * side);
    final headFront = headBack + headDir * (kHeadLength * side);
    final stylus = headFront + headDir * (kOverhang * side);

    return _TonearmLayout(
      side: side,
      pivot: pivot,
      shaftAngle: shaftAngle,
      u: u,
      v: v,
      headDir: headDir,
      headInward: headInward,
      headOuter: headOuter,
      headBack: headBack,
      headFront: headFront,
      stylus: stylus,
    );
  }
}

class VinylArtwork extends ConsumerStatefulWidget {
  final String? imageUrl;
  final double size;
  final bool isPlaying;
  final bool useShadow;
  final VoidCallback? onTap;
  final String? tooltipMessage;

  const VinylArtwork({
    super.key,
    required this.imageUrl,
    required this.size,
    required this.isPlaying,
    this.useShadow = true,
    this.onTap,
    this.tooltipMessage,
  });

  @override
  ConsumerState<VinylArtwork> createState() => _VinylArtworkState();
}

class _VinylArtworkState extends ConsumerState<VinylArtwork>
    with TickerProviderStateMixin {
  late final AnimationController _rotationController;
  late final AnimationController _armController;
  late final CurvedAnimation _armAnimation;

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 15),
    );
    _armController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
      value: widget.isPlaying ? 1.0 : 0.0,
    );
    _armAnimation = CurvedAnimation(
      parent: _armController,
      curve: Curves.easeInOutCubic,
    );
    _syncAnimations(
      reduceEffects: ref.read(settingsProvider).reduceEffects,
      isPlaying: widget.isPlaying,
    );
  }

  @override
  void didUpdateWidget(covariant VinylArtwork oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimations(
      reduceEffects: ref.read(settingsProvider).reduceEffects,
      isPlaying: widget.isPlaying,
    );
  }

  void _syncAnimations({required bool reduceEffects, required bool isPlaying}) {
    if (reduceEffects || !isPlaying) {
      if (_rotationController.isAnimating) {
        _rotationController.stop();
      }
    } else if (!_rotationController.isAnimating) {
      _rotationController.repeat();
    }

    if (reduceEffects) {
      _armController.stop();
      final target = isPlaying ? 1.0 : 0.0;
      if (_armController.value != target) {
        _armController.value = target;
      }
    } else if (isPlaying) {
      _armController.forward();
    } else {
      _armController.reverse();
    }
  }

  @override
  void dispose() {
    _armAnimation.dispose();
    _armController.dispose();
    _rotationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(settingsProvider.select((s) => s.reduceEffects), (
      _,
      reduceEffects,
    ) {
      _syncAnimations(
        reduceEffects: reduceEffects,
        isPlaying: widget.isPlaying,
      );
    });
    final reduceEffects = ref.watch(
      settingsProvider.select((s) => s.reduceEffects),
    );

    final fraction = vinylLabelFraction(widget.size);
    final labelSize = widget.size * fraction;
    final hole = vinylSpindleDiameter(widget.size);

    Widget disk = Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: widget.useShadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipOval(
            child: Stack(
              fit: StackFit.expand,
              children: [
                RotationTransition(
                  turns: _rotationController,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _VinylDiscPainter(labelFraction: fraction),
                      child: Center(
                        child: _VinylLabel(
                          imageUrl: widget.imageUrl,
                          labelSize: labelSize,
                          hole: hole,
                          reduceEffects: reduceEffects,
                        ),
                      ),
                    ),
                  ),
                ),
                // The lamp stays put. A highlight that spins reads as print on a CD.
                IgnorePointer(
                  child: CustomPaint(
                    painter: _VinylSheenPainter(labelFraction: fraction),
                    child: const SizedBox.expand(),
                  ),
                ),
              ],
            ),
          ),
          // Outside the disc clip: the pivot lives in the corner, off the platter.
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _armAnimation,
              builder: (context, _) {
                return CustomPaint(
                  painter: _TonearmPainter(
                    labelFraction: fraction,
                    engagement: _armAnimation.value,
                  ),
                  child: const SizedBox.expand(),
                );
              },
            ),
          ),
        ],
      ),
    );

    if (widget.tooltipMessage != null) {
      disk = Tooltip(message: widget.tooltipMessage!, child: disk);
    }

    if (widget.onTap != null) {
      disk = ScaleButton(onTap: widget.onTap, child: disk);
    }

    return disk;
  }
}

class _VinylLabel extends StatelessWidget {
  const _VinylLabel({
    required this.imageUrl,
    required this.labelSize,
    required this.hole,
    required this.reduceEffects,
  });

  final String? imageUrl;
  final double labelSize;
  final double hole;
  final bool reduceEffects;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: labelSize,
      height: labelSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: labelSize,
            height: labelSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: reduceEffects
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.45),
                        blurRadius: labelSize * 0.06,
                        spreadRadius: 0.5,
                      ),
                    ],
            ),
            foregroundDecoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFF101010),
                width: (labelSize * 0.015).clamp(1.0, 2.5),
              ),
            ),
            child: ThumbnailWidget(
              imageUrl: imageUrl,
              size: labelSize,
              shape: ThumbnailShape.circle,
            ),
          ),
          Container(
            width: hole,
            height: hole,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFF0A0A0A),
              border: Border.fromBorderSide(
                BorderSide(color: Color(0x66FFFFFF), width: 0.6),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Black PVC, dead wax, and the groove field. The label is painted on top.
class _VinylDiscPainter extends CustomPainter {
  const _VinylDiscPainter({required this.labelFraction});

  final double labelFraction;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    final center = Offset(size.width / 2, size.height / 2);
    final radius = side / 2;
    final labelRadius = radius * labelFraction;

    final disc = Paint()
      ..shader = RadialGradient(
        colors: const [
          Color(0xFF2A2A2A),
          Color(0xFF161616),
          Color(0xFF0E0E0E),
          Color(0xFF1A1A1A),
        ],
        stops: const [0.0, 0.46, 0.88, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, disc);

    final grooveInner = labelRadius + radius * 0.055;
    final grooveOuter = radius * 0.955;
    final ring = Path()
      ..fillType = PathFillType.evenOdd
      ..addOval(Rect.fromCircle(center: center, radius: grooveOuter))
      ..addOval(Rect.fromCircle(center: center, radius: grooveInner));

    canvas.save();
    canvas.clipPath(ring);
    final groove = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = side < 80 ? 0.45 : 0.65;
    final step = (side * 0.0075).clamp(1.35, 2.8);
    for (var r = grooveOuter - 0.5; r > grooveInner; r -= step) {
      final wave = math.sin(r / radius * math.pi * 14);
      final alpha = 0.03 + 0.06 * (wave * 0.5 + 0.5);
      groove.color = Color.fromRGBO(255, 255, 255, alpha);
      canvas.drawCircle(center, r, groove);
    }
    canvas.restore();

    final hairline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = side < 80 ? 0.6 : 0.9
      ..color = const Color(0x24FFFFFF);
    // Lead-in at the rim, run-out just outside the label.
    canvas.drawCircle(center, radius * 0.978, hairline);
    canvas.drawCircle(center, labelRadius + radius * 0.028, hairline);

    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFF000000);
    canvas.drawCircle(center, radius - 0.5, edge);
  }

  @override
  bool shouldRepaint(covariant _VinylDiscPainter oldDelegate) {
    return oldDelegate.labelFraction != labelFraction;
  }
}

/// Fixed lamp on the groove ring. Kept out of the rotating layer.
class _VinylSheenPainter extends CustomPainter {
  const _VinylSheenPainter({required this.labelFraction});

  final double labelFraction;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    final center = Offset(size.width / 2, size.height / 2);
    final radius = side / 2;
    final labelRadius = radius * labelFraction;

    final ring = Path()
      ..fillType = PathFillType.evenOdd
      ..addOval(Rect.fromCircle(center: center, radius: radius))
      ..addOval(Rect.fromCircle(center: center, radius: labelRadius));

    canvas.save();
    canvas.clipPath(ring);
    final sheenAlpha = side < 80 ? 0.10 : 0.16;
    final sheen = Paint()
      ..shader = SweepGradient(
        startAngle: -2.45,
        endAngle: -0.65,
        colors: [
          const Color(0x00FFFFFF),
          Color.fromRGBO(255, 255, 255, sheenAlpha),
          const Color(0x00FFFFFF),
        ],
        stops: const [0.0, 0.42, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, sheen);

    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = side < 80 ? 1.0 : 1.6
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x66FFFFFF), Color(0x18FFFFFF), Color(0x00000000)],
        stops: [0.0, 0.45, 0.85],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius - 0.8, rim);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _VinylSheenPainter oldDelegate) {
    return oldDelegate.labelFraction != labelFraction;
  }
}

const _kArmShadow = Color(0x59000000);
const _kArmTubeEdge = Color(0xFF2C2C30);
const _kArmTubeFill = Color(0xFFD5D5DA);
const _kArmTubeHighlight = Color(0x80FFFFFF);
const _kArmDarkMetal = Color(0xFF242428);
const _kArmCounterweight = Color(0xFF3A3A3E);
const _kArmMidMetal = Color(0xFF4C4C52);
const _kArmCounterweightDial = Color(0xFF6E6E74);
const _kArmCollar = Color(0xFF8A8A92);
const _kArmGimbalRing = Color(0xFFB0B0B6);
const _kArmCap = Color(0xFFD0D0D6);
const _kArmHeadshellFill = Color(0xFF161618);
const _kArmHeadshellRim = Color(0xFF3E3E44);
const _kArmHeadshellAccent = Color(0xFFC6C6CB);
const _kArmCantilever = Color(0xFFE8E8EC);
const _kArmStylusDot = Color(0xFF0E0E10);

/// J-shaped turntable tonearm pivoting between the outer rest and the grooves.
class _TonearmPainter extends CustomPainter {
  const _TonearmPainter({
    required this.labelFraction,
    required this.engagement,
  });

  final double labelFraction;
  final double engagement;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    if (side < 1) return;

    final layout = _TonearmLayout.compute(side, labelFraction, engagement);
    final pivot = layout.pivot;
    final pivotRadius = (side * 0.046).clamp(2.2, 18.0);
    final tube = (side * 0.017).clamp(1.15, 7.5);

    final tubeStartA = (pivotRadius / side) * 0.55;
    final tubeStart = layout.point(tubeStartA, 0);
    final bendStart = layout.point(_TonearmLayout.kBendStart, 0);
    final bendControl = layout.point(_TonearmLayout.kBendControl, 0);
    final headBack = layout.headBack;
    final headFront = layout.headFront;
    final stylus = layout.stylus;

    final tubePath = Path()
      ..moveTo(tubeStart.dx, tubeStart.dy)
      ..lineTo(bendStart.dx, bendStart.dy)
      ..quadraticBezierTo(
        bendControl.dx,
        bendControl.dy,
        headBack.dx,
        headBack.dy,
      );

    final highlightShift = Offset(-layout.u.dy, layout.u.dx) * (tube * 0.22);
    final highlightPath = tubePath.shift(highlightShift);

    final drop = Offset(side * 0.007, side * 0.013);

    canvas.save();
    canvas.clipRect(Offset.zero & size);

    // 1. Soft drop shadows beneath the floating arm, headshell, and pivot base.
    canvas.drawPath(
      tubePath.shift(drop),
      Paint()
        ..style = PaintingStyle.stroke
        ..color = _kArmShadow
        ..strokeWidth = tube * 1.45
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    _drawRod(
      canvas,
      headBack + drop,
      headFront + drop,
      tube * 2.4,
      Paint()..color = _kArmShadow,
      radiusFactor: 0.28,
    );
    canvas.drawCircle(
      pivot + drop * 0.65,
      pivotRadius * 1.04,
      Paint()..color = _kArmShadow,
    );

    // 2. Rear stub and two-tone counterweight behind the pivot.
    final stubStart = layout.point(-(pivotRadius / side) * 0.75, 0);
    final stubEnd = layout.point(-0.106, 0);
    canvas.drawLine(
      stubStart,
      stubEnd,
      Paint()
        ..color = _kArmTubeEdge
        ..strokeWidth = tube * 1.25
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      stubStart,
      stubEnd,
      Paint()
        ..color = _kArmMidMetal
        ..strokeWidth = tube * 0.85
        ..strokeCap = StrokeCap.round,
    );
    _drawRod(
      canvas,
      layout.point(-0.106, 0),
      layout.point(-0.056, 0),
      tube * 2.45,
      Paint()..color = _kArmCounterweight,
      radiusFactor: 0.35,
    );
    _drawRod(
      canvas,
      layout.point(-0.080, 0),
      layout.point(-0.066, 0),
      tube * 2.45,
      Paint()..color = _kArmCounterweightDial,
      radiusFactor: 0.15,
    );

    // 3. J-tube: dark edge for legibility, brushed silver body, specular highlight.
    canvas.drawPath(
      tubePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = _kArmTubeEdge
        ..strokeWidth = tube + math.max(0.8, tube * 0.35)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      tubePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = _kArmTubeFill
        ..strokeWidth = tube
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      highlightPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = _kArmTubeHighlight
        ..strokeWidth = math.max(0.4, tube * 0.28)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // 4. Bayonet collar connecting tube to headshell.
    final collarLength = math.max(1.2, tube * 1.05);
    _drawRod(
      canvas,
      headBack - layout.headDir * (collarLength * 0.5),
      headBack + layout.headDir * (collarLength * 0.5),
      tube * 1.55,
      Paint()..color = _kArmTubeEdge,
      radiusFactor: 0.25,
    );
    _drawRod(
      canvas,
      headBack - layout.headDir * (collarLength * 0.35),
      headBack + layout.headDir * (collarLength * 0.35),
      tube * 1.3,
      Paint()..color = _kArmCollar,
      radiusFactor: 0.25,
    );

    // 5. Finger-lift lever on the outer-right side of the headshell.
    final headLength = (headFront - headBack).distance;
    if (side >= 80) {
      final liftAnchor =
          headBack +
          layout.headDir * (headLength * 0.34) +
          layout.headOuter * (tube * 0.85);
      final liftBend =
          liftAnchor +
          layout.headOuter * (side * 0.022) +
          layout.headDir * (side * 0.006);
      final liftTip =
          liftBend +
          layout.headDir * (side * 0.020) +
          layout.headOuter * (side * 0.005);
      final liftPath = Path()
        ..moveTo(liftAnchor.dx, liftAnchor.dy)
        ..quadraticBezierTo(liftBend.dx, liftBend.dy, liftTip.dx, liftTip.dy);
      final liftWidth = math.max(0.8, tube * 0.42);
      canvas.drawPath(
        liftPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = _kArmTubeEdge
          ..strokeWidth = liftWidth + 0.8
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawPath(
        liftPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = _kArmHeadshellAccent
          ..strokeWidth = liftWidth
          ..strokeCap = StrokeCap.round,
      );
    }

    // 6. Angled headshell body with subtle metallic rim and slot highlights.
    final headThickness = tube * 2.25;
    _drawRod(
      canvas,
      headBack,
      headFront,
      headThickness,
      Paint()..color = _kArmHeadshellFill,
      radiusFactor: 0.26,
    );
    _drawRod(
      canvas,
      headBack,
      headFront,
      headThickness,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.55, tube * 0.18)
        ..color = _kArmHeadshellRim,
      radiusFactor: 0.26,
    );
    if (side >= 100) {
      final slotOffset = layout.headInward * (headThickness * 0.19);
      final slotFrom = headBack + layout.headDir * (headLength * 0.22);
      final slotTo = headFront - layout.headDir * (headLength * 0.22);
      final slotPaint = Paint()..color = _kArmHeadshellAccent;
      _drawRod(
        canvas,
        slotFrom + slotOffset,
        slotTo + slotOffset,
        math.max(0.7, tube * 0.28),
        slotPaint,
        radiusFactor: 0.4,
      );
      _drawRod(
        canvas,
        slotFrom - slotOffset,
        slotTo - slotOffset,
        math.max(0.7, tube * 0.28),
        slotPaint,
        radiusFactor: 0.4,
      );
    } else {
      _drawRod(
        canvas,
        headBack + layout.headDir * (headLength * 0.18),
        headFront - layout.headDir * (headLength * 0.2),
        tube * 0.95,
        Paint()..color = _kArmHeadshellAccent,
        radiusFactor: 0.35,
      );
    }

    // 7. Silver cantilever triangle and stylus contact point.
    final needleWidth = math.max(0.7, tube * 0.4);
    final needle = Path()
      ..moveTo(stylus.dx, stylus.dy)
      ..lineTo(
        (headFront + layout.headInward * needleWidth).dx,
        (headFront + layout.headInward * needleWidth).dy,
      )
      ..lineTo(
        (headFront - layout.headInward * needleWidth).dx,
        (headFront - layout.headInward * needleWidth).dy,
      )
      ..close();
    canvas.drawPath(needle, Paint()..color = _kArmCantilever);
    canvas.drawCircle(
      stylus,
      math.max(0.7, side * 0.0055),
      Paint()..color = _kArmStylusDot,
    );

    // 8. Circular gimbal / pivot assembly on top.
    canvas.drawCircle(pivot, pivotRadius, Paint()..color = _kArmDarkMetal);
    canvas.drawCircle(
      pivot,
      pivotRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.65, pivotRadius * 0.14)
        ..color = _kArmGimbalRing,
    );
    canvas.drawCircle(
      pivot,
      pivotRadius * 0.62,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.5, pivotRadius * 0.09)
        ..color = _kArmMidMetal,
    );
    if (side >= 80) {
      final yokeHalf = pivotRadius * 0.56;
      canvas.drawLine(
        pivot - layout.u * yokeHalf,
        pivot + layout.u * yokeHalf,
        Paint()
          ..color = _kArmGimbalRing
          ..strokeWidth = math.max(0.8, pivotRadius * 0.12)
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawCircle(
      pivot,
      pivotRadius * 0.34,
      Paint()..color = _kArmMidMetal,
    );
    canvas.drawCircle(pivot, pivotRadius * 0.14, Paint()..color = _kArmCap);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TonearmPainter oldDelegate) {
    return oldDelegate.labelFraction != labelFraction ||
        oldDelegate.engagement != engagement;
  }
}

void _drawRod(
  Canvas canvas,
  Offset from,
  Offset to,
  double thickness,
  Paint paint, {
  double radiusFactor = 0.5,
}) {
  final delta = to - from;
  final length = delta.distance;
  if (length < 0.1 || thickness < 0.1) return;
  canvas.save();
  canvas.translate(from.dx, from.dy);
  canvas.rotate(math.atan2(delta.dy, delta.dx));
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(0, -thickness / 2, length, thickness),
      Radius.circular(thickness * radiusFactor),
    ),
    paint,
  );
  canvas.restore();
}

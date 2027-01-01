import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Number of equalizer bars in Sonora's logo mark, `BarsArtwork`, and tray icon.
const int kTrayBarCount = 6;

/// Full cycle duration matching `BarsArtwork`.
const Duration kTrayAnimationCycle = Duration(milliseconds: 1200);

/// Number of pre-rendered PNG frames per animation cycle (~8.3 fps).
const int kTrayAnimationFrameCount = 10;

/// Interval between consecutive tray icon frames.
const Duration kTrayAnimationFrameInterval = Duration(milliseconds: 120);

/// Canvas size matching `assets/icons/tray/tray_symbolic.png`.
const int kTrayIconSize = 64;

/// Computes the normalized bar height in `[minFraction, maxFraction]` using
/// the same sinusoidal wave rhythm as `BarsArtwork`.
double trayBarHeightFraction(
  int index,
  double phase, {
  double minFraction = 0.24,
  double maxFraction = 0.80,
}) {
  final wave = 0.5 + 0.5 * math.sin(phase * math.pi * 2 + index * 0.9);
  return minFraction + (maxFraction - minFraction) * wave;
}

/// Renders one RGBA frame of vertical white capsule bars on a transparent
/// background so Linux panels can tint it when `isIconTemplate = true`.
Uint8List renderTrayBarFrameRgba({
  int size = kTrayIconSize,
  int barCount = kTrayBarCount,
  required double phase,
}) {
  final pixels = Uint8List(size * size * 4);

  // Horizontal layout sized to fill the square nicely with clean padding.
  final sidePadding = size * 0.08;
  final usableWidth = size - sidePadding * 2;
  final slotWidth = usableWidth / barCount;
  final barWidth = slotWidth * 0.58;
  final radius = barWidth * 0.5;
  final bottomY = size * 0.90;

  for (var i = 0; i < barCount; i++) {
    final centerX = sidePadding + slotWidth * (i + 0.5);
    final barHeight = math.max(
      barWidth,
      size * trayBarHeightFraction(i, phase),
    );
    final topY = bottomY - barHeight;
    final capTopY = topY + radius;
    final capBottomY = bottomY - radius;

    final minX = math.max(0, (centerX - radius - 1.0).floor());
    final maxX = math.min(size - 1, (centerX + radius + 1.0).ceil());
    final minY = math.max(0, (topY - 1.0).floor());
    final maxY = math.min(size - 1, (bottomY + 1.0).ceil());

    for (var y = minY; y <= maxY; y++) {
      final py = y + 0.5;
      final clampedY = py < capTopY
          ? capTopY
          : (py > capBottomY ? capBottomY : py);
      final dy = py - clampedY;

      for (var x = minX; x <= maxX; x++) {
        final px = x + 0.5;
        final dx = px - centerX;
        final dist = math.sqrt(dx * dx + dy * dy);
        final coverage = (radius + 0.5 - dist).clamp(0.0, 1.0);
        if (coverage <= 0.0) continue;

        final alpha = (coverage * 255.0).round().clamp(0, 255);
        final offset = (y * size + x) * 4;
        if (alpha > pixels[offset + 3]) {
          pixels[offset] = 255;
          pixels[offset + 1] = 255;
          pixels[offset + 2] = 255;
          pixels[offset + 3] = alpha;
        }
      }
    }
  }

  return pixels;
}

/// Generates all PNG-encoded frames for one full cycle of the tray animation.
List<Uint8List> generateTrayBarFramesPng({
  int size = kTrayIconSize,
  int barCount = kTrayBarCount,
  int frameCount = kTrayAnimationFrameCount,
}) {
  return List<Uint8List>.generate(frameCount, (index) {
    final phase = index / frameCount;
    final rgba = renderTrayBarFrameRgba(
      size: size,
      barCount: barCount,
      phase: phase,
    );
    return encodeRgbaPng(rgba, size, size);
  }, growable: false);
}

/// Generates all base64-encoded PNG frames ready for `Image.fromBase64`.
List<String> generateTrayBarFramesBase64({
  int size = kTrayIconSize,
  int barCount = kTrayBarCount,
  int frameCount = kTrayAnimationFrameCount,
}) {
  return generateTrayBarFramesPng(
    size: size,
    barCount: barCount,
    frameCount: frameCount,
  ).map(base64Encode).toList(growable: false);
}

/// Drives periodic frame updates for the Linux tray icon independently of
/// Flutter's frame ticker (which pauses when the window is hidden on Wayland).
class TrayIconAnimator {
  final int frameCount;
  final Duration frameInterval;
  final void Function(int frameIndex) onShowFrame;
  final void Function() onShowStatic;

  Timer? _timer;
  int _frameIndex = 0;
  bool _animating = false;
  bool _disposed = false;

  TrayIconAnimator({
    required this.frameCount,
    required this.onShowFrame,
    required this.onShowStatic,
    this.frameInterval = kTrayAnimationFrameInterval,
  });

  bool get isAnimating => _animating;
  int get currentFrameIndex => _frameIndex;
  bool get isDisposed => _disposed;

  /// Starts or stops the animation timer depending on [shouldAnimate].
  void update({required bool shouldAnimate}) {
    if (_disposed || frameCount <= 0) return;
    if (shouldAnimate == _animating) return;

    _animating = shouldAnimate;
    _timer?.cancel();
    _timer = null;

    if (!shouldAnimate) {
      _frameIndex = 0;
      onShowStatic();
      return;
    }

    _frameIndex = 0;
    onShowFrame(_frameIndex);
    _timer = Timer.periodic(frameInterval, (_) {
      if (_disposed || !_animating) return;
      _frameIndex = (_frameIndex + 1) % frameCount;
      onShowFrame(_frameIndex);
    });
  }

  /// Stops the timer and prevents any future callbacks.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _animating = false;
    _timer?.cancel();
    _timer = null;
  }
}

/// Encodes raw straight-alpha RGBA bytes into a standard 8-bit PNG image.
Uint8List encodeRgbaPng(Uint8List rgba, int width, int height) {
  final rowBytes = width * 4;
  final scanlines = Uint8List((rowBytes + 1) * height);
  for (var y = 0; y < height; y++) {
    final dst = y * (rowBytes + 1);
    scanlines[dst] = 0; // Filter type 0 (None)
    scanlines.setRange(dst + 1, dst + 1 + rowBytes, rgba, y * rowBytes);
  }

  final compressed = zlib.encode(scanlines);
  final out = BytesBuilder(copy: false);
  // PNG signature
  out.add(const [137, 80, 78, 71, 13, 10, 26, 10]);

  final ihdr = ByteData(13)
    ..setUint32(0, width)
    ..setUint32(4, height)
    ..setUint8(8, 8) // bit depth
    ..setUint8(9, 6) // color type: RGBA
    ..setUint8(10, 0) // compression
    ..setUint8(11, 0) // filter
    ..setUint8(12, 0); // interlace
  _writePngChunk(out, 'IHDR', ihdr.buffer.asUint8List());
  _writePngChunk(out, 'IDAT', Uint8List.fromList(compressed));
  _writePngChunk(out, 'IEND', Uint8List(0));
  return out.toBytes();
}

void _writePngChunk(BytesBuilder out, String type, Uint8List data) {
  final lenBytes = ByteData(4)..setUint32(0, data.length);
  final typeBytes = ascii.encode(type);

  final crcInput = Uint8List(typeBytes.length + data.length)
    ..setRange(0, typeBytes.length, typeBytes)
    ..setRange(typeBytes.length, typeBytes.length + data.length, data);
  final crcBytes = ByteData(4)..setUint32(0, _crc32(crcInput));

  out.add(lenBytes.buffer.asUint8List());
  out.add(typeBytes);
  out.add(data);
  out.add(crcBytes.buffer.asUint8List());
}

final List<int> _crcTable = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = (c & 1) != 0 ? (0xedb88320 ^ (c >> 1)) : (c >> 1);
  }
  return c;
}, growable: false);

int _crc32(Uint8List bytes) {
  var c = 0xffffffff;
  for (final byte in bytes) {
    c = _crcTable[(c ^ byte) & 0xff] ^ (c >> 8);
  }
  return (c ^ 0xffffffff) & 0xffffffff;
}

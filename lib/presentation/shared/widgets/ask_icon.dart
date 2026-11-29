import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Monochrome Sonora Ask mark that inherits the surrounding [IconTheme] color.
class AskIcon extends StatelessWidget {
  final double size;
  final Color? color;

  const AskIcon({super.key, this.size = 24, this.color});

  @override
  Widget build(BuildContext context) {
    final resolvedColor =
        color ??
        IconTheme.of(context).color ??
        Theme.of(context).colorScheme.onSurface;

    return SvgPicture.asset(
      'assets/icons/ask_icon.svg',
      width: size,
      height: size,
      excludeFromSemantics: true,
      colorFilter: ColorFilter.mode(resolvedColor, BlendMode.srcIn),
    );
  }
}

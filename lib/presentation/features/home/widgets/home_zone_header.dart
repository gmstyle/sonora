import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/player_colors.dart';
import '../layouts/home_layout_metrics.dart';

class HomeZoneHeader extends StatelessWidget {
  final String title;
  final HomeLayoutMetrics metrics;
  final bool showDivider;

  const HomeZoneHeader({
    super.key,
    required this.title,
    required this.metrics,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final pillHeight = metrics.isWide ? 24.0 : 22.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            metrics.horizontalPadding,
            metrics.zoneHeaderTop + 8,
            metrics.horizontalPadding,
            metrics.zoneHeaderBottom,
          ),
          child: Row(
            children: [
              Container(
                width: 4,
                height: pillHeight,
                decoration: BoxDecoration(
                  gradient: brandSpectrumOf(context),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: (textTheme.headlineSmall ?? textTheme.titleLarge)
                      ?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        fontSize: metrics.isWide ? 26 : null,
                      ),
                ),
              ),
            ],
          ),
        ),
        if (showDivider)
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: metrics.horizontalPadding,
            ),
            child: Container(
              height: 1.5,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    colorScheme.primary.withValues(alpha: 0.35),
                    colorScheme.outlineVariant.withValues(alpha: 0.35),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/sonora_pulse_tokens.dart';
import '../../../../l10n/app_localizations.dart';

/// Promo shared by Home and the statistics tab.
///
/// Copy and action stay stacked. A wide row leaves the button floating in
/// empty space, so callers that have a broad pane place this card in a column
/// instead of stretching it.
class SonoraWrappedBanner extends StatelessWidget {
  final VoidCallback onOpen;
  final int? year;

  const SonoraWrappedBanner({super.key, required this.onOpen, this.year});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;

    final isDark = scheme.brightness == Brightness.dark;
    final title = year != null
        ? l10n.wrappedTitleForYear(year!)
        : l10n.wrappedTitle;
    final subtitle = year != null
        ? l10n.wrappedIntroForYear(year!)
        : l10n.wrappedIntro;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(SonoraPulseTokens.radiusMedia),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primaryContainer.withValues(alpha: isDark ? 0.28 : 0.55),
            scheme.surfaceContainerHigh,
          ],
        ),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(LucideIcons.partyPopper, color: scheme.primary, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onOpen,
              icon: const Icon(LucideIcons.play, size: 16),
              label: Text(
                l10n.startWrapped,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

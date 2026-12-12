import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/sonora_pulse_tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../shared/widgets/mobile_shared_top_bar.dart';
import '../../../shared/widgets/ytm_logo_icon.dart';
import '../providers/library_provider.dart';

/// Sonora Pulse segmented source switcher for the unified Library hub
/// (`Local` | `YT Music` | `Downloads`).
class LibrarySourceBar extends ConsumerWidget {
  const LibrarySourceBar({super.key, this.expandFullWidth = false});

  final bool expandFullWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final selected = ref.watch(librarySourceProvider);

    Widget buildSegment({
      required Key key,
      required LibrarySource source,
      required String label,
      required Widget Function(Color fg, bool isSelected) iconBuilder,
    }) {
      final isSelected = selected == source;
      final fg = isSelected ? cs.onPrimaryContainer : cs.onSurfaceVariant;

      final pill = InkWell(
        key: key,
        borderRadius: BorderRadius.circular(SonoraPulseTokens.radiusPill),
        onTap: () {
          MobileTopBarScope.expand(context);
          ref.read(librarySourceProvider.notifier).update(source);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? cs.primaryContainer : Colors.transparent,
            borderRadius: BorderRadius.circular(SonoraPulseTokens.radiusPill),
          ),
          child: Row(
            mainAxisSize: expandFullWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              iconBuilder(fg, isSelected),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: fg,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );

      return expandFullWidth ? Expanded(child: pill) : pill;
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: cs.surfaceContainer,
        borderRadius: BorderRadius.circular(SonoraPulseTokens.radiusPill),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: expandFullWidth ? MainAxisSize.max : MainAxisSize.min,
        children: [
          buildSegment(
            key: const Key('library-source-local'),
            source: LibrarySource.local,
            label: l10n.librarySourceLocal,
            iconBuilder: (fg, _) =>
                Icon(LucideIcons.library, size: 16, color: fg),
          ),
          buildSegment(
            key: const Key('library-source-ytmusic'),
            source: LibrarySource.ytMusic,
            label: l10n.navYtMusic,
            iconBuilder: (fg, isSelected) =>
                YtmLogoIcon(size: 16, color: fg, filled: isSelected),
          ),
          buildSegment(
            key: const Key('library-source-downloads'),
            source: LibrarySource.downloads,
            label: l10n.downloads,
            iconBuilder: (fg, _) =>
                Icon(LucideIcons.download, size: 16, color: fg),
          ),
        ],
      ),
    );
  }
}

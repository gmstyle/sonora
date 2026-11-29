import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';

/// Compact translucent `⋮` overlay button for grid cards when menu discovery
/// is surfaced visually (e.g. inside the YT Music library tab).
class CardMenuButton extends StatelessWidget {
  final VoidCallback onPressed;

  const CardMenuButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Material(
      color: Colors.black.withValues(alpha: 0.56),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: Tooltip(
          message: l10n?.more ?? 'More',
          child: const SizedBox(
            width: 30,
            height: 30,
            child: Center(
              child: Icon(
                LucideIcons.ellipsisVertical,
                size: 16,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../l10n/app_localizations.dart';
import '../../../core/extensions/stat_format.dart';
import 'context_menu_sheet.dart';
import 'thumbnail_widget.dart';

class ArtistTile extends ConsumerWidget {
  final String artistId;
  final String name;
  final String? thumbnailUrl;
  final String? monthlyListeners;
  final VoidCallback? onTap;
  final bool showMenuButton;

  const ArtistTile({
    super.key,
    required this.artistId,
    required this.name,
    this.thumbnailUrl,
    this.monthlyListeners,
    this.onTap,
    this.showMenuButton = false,
  });

  void _showMenu(BuildContext context) {
    ContextMenuSheet.showForArtist(
      context,
      artistId: artistId,
      name: name,
      thumbnailUrl: thumbnailUrl,
      monthlyListeners: monthlyListeners,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subtitle = monthlyListeners != null && monthlyListeners!.isNotEmpty
        ? stripYtLabel(monthlyListeners) ??
              AppLocalizations.of(context)!.artists
        : AppLocalizations.of(context)!.artists;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onSecondaryTap: () => _showMenu(context),
      child: ListTile(
        leading: ThumbnailWidget(
          imageUrl: thumbnailUrl,
          size: 48,
          shape: ThumbnailShape.circle,
        ),
        title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: showMenuButton
            ? IconButton(
                icon: const Icon(LucideIcons.ellipsisVertical, size: 18),
                onPressed: () => _showMenu(context),
              )
            : const Icon(LucideIcons.chevronRight),
        onTap: onTap ?? () => context.push('/artist/$artistId'),
        onLongPress: () => _showMenu(context),
      ),
    );
  }
}

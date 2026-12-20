import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'context_menu_sheet.dart';
import 'explicit_badge.dart';
import 'thumbnail_widget.dart';

class PlaylistTile extends ConsumerWidget {
  final String playlistId;
  final String name;
  final String? artist;
  final String? subtitle;
  final String? thumbnailUrl;
  final VoidCallback? onTap;
  final bool showMenuButton;
  final bool isExplicit;

  const PlaylistTile({
    super.key,
    required this.playlistId,
    required this.name,
    this.artist,
    this.subtitle,
    this.thumbnailUrl,
    this.onTap,
    this.showMenuButton = false,
    this.isExplicit = false,
  });

  void _showMenu(BuildContext context) {
    ContextMenuSheet.showForPlaylist(
      context,
      playlistId: playlistId,
      name: name,
      artist: artist,
      thumbnailUrl: thumbnailUrl,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resolvedSubtitle =
        subtitle ??
        (artist != null && artist!.isNotEmpty ? '$artist · Playlist' : null);

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onSecondaryTap: () => _showMenu(context),
      child: ListTile(
        leading: ThumbnailWidget(
          imageUrl: thumbnailUrl,
          size: 48,
          shape: ThumbnailShape.rounded,
        ),
        title: Text.rich(
          TextSpan(
            children: [
              if (isExplicit)
                const WidgetSpan(
                  child: Padding(
                    padding: EdgeInsets.only(right: 6),
                    child: ExplicitBadge(),
                  ),
                  alignment: PlaceholderAlignment.middle,
                ),
              TextSpan(text: name),
            ],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: resolvedSubtitle != null && resolvedSubtitle.isNotEmpty
            ? Text(
                resolvedSubtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              )
            : null,
        trailing: showMenuButton
            ? IconButton(
                icon: const Icon(LucideIcons.ellipsisVertical, size: 18),
                onPressed: () => _showMenu(context),
              )
            : const Icon(LucideIcons.chevronRight),
        onTap: onTap ?? () => context.push('/playlist/$playlistId'),
        onLongPress: () => _showMenu(context),
      ),
    );
  }
}

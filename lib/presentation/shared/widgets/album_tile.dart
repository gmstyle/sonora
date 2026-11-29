import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'context_menu_sheet.dart';
import 'thumbnail_widget.dart';

class AlbumTile extends ConsumerWidget {
  final String albumId;
  final String name;
  final String artist;
  final String? thumbnailUrl;
  final int? year;
  final String? artistId;
  final VoidCallback? onTap;
  final bool showMenuButton;

  const AlbumTile({
    super.key,
    required this.albumId,
    required this.name,
    required this.artist,
    this.thumbnailUrl,
    this.year,
    this.artistId,
    this.onTap,
    this.showMenuButton = false,
  });

  void _showMenu(BuildContext context) {
    ContextMenuSheet.showForAlbum(
      context,
      albumId: albumId,
      name: name,
      artist: artist,
      artistId: artistId,
      thumbnailUrl: thumbnailUrl,
      year: year,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subtitleText = [
      if (artist.isNotEmpty) artist,
      if (year != null) '$year',
    ].join(' · ');

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onSecondaryTap: () => _showMenu(context),
      child: ListTile(
        leading: ThumbnailWidget(
          imageUrl: thumbnailUrl,
          size: 48,
          shape: ThumbnailShape.rounded,
        ),
        title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: subtitleText.isNotEmpty
            ? Text(subtitleText, maxLines: 1, overflow: TextOverflow.ellipsis)
            : null,
        trailing: showMenuButton
            ? IconButton(
                icon: const Icon(LucideIcons.ellipsisVertical, size: 18),
                onPressed: () => _showMenu(context),
              )
            : const Icon(LucideIcons.chevronRight),
        onTap: onTap ?? () => context.push('/album/$albumId'),
        onLongPress: () => _showMenu(context),
      ),
    );
  }
}

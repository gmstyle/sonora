import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'context_menu_sheet.dart';
import 'scale_button.dart';
import 'shelf_card_layout.dart';
import 'thumbnail_widget.dart';

/// Shared grid/shelf card for a podcast show.
class PodcastCard extends StatelessWidget {
  final String browseId;
  final String name;
  final String? author;
  final String? thumbnailUrl;
  final double cardWidth;
  final String? heroTag;
  final VoidCallback? onTap;

  const PodcastCard({
    super.key,
    required this.browseId,
    required this.name,
    this.author,
    this.thumbnailUrl,
    this.cardWidth = 150,
    this.heroTag,
    this.onTap,
  });

  void _showMenu(BuildContext context) {
    ContextMenuSheet.showForPodcast(
      context,
      browseId: browseId,
      name: name,
      author: author,
      thumbnailUrl: thumbnailUrl,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tag = heroTag ?? 'podcast_art_$browseId';

    return ScaleButton(
      onTap: onTap ?? () => context.push('/podcast/$browseId'),
      onLongPress: () => _showMenu(context),
      child: ShelfCardLayout(
        cardWidth: cardWidth,
        coverBuilder: (size) => Hero(
          tag: tag,
          child: ThumbnailWidget(
            imageUrl: thumbnailUrl,
            size: size,
            shape: ThumbnailShape.rounded,
            borderRadius: 24,
          ),
        ),
        textBlock: [
          const SizedBox(height: 8),
          Text(
            name,
            overflow: TextOverflow.ellipsis,
            maxLines: 2,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w500),
          ),
          if (author != null && author!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              author!,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

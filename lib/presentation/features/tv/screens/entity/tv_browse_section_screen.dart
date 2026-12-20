import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/utils/artists_utils.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../../providers/player_provider.dart';
import '../../../../shared/widgets/context_menu_sheet.dart';
import '../../../../shared/widgets/empty_state_widget.dart';
import '../../../../shared/widgets/error_retry_widget.dart';
import '../../../../shared/widgets/thumbnail_widget.dart';
import '../../../browse_section/providers/browse_section_provider.dart';
import '../../tv_metrics.dart';
import '../../widgets/tv_collection_scaffold.dart';
import '../../widgets/tv_poster_card.dart';
import '../../widgets/tv_poster_grid.dart';
import '../../widgets/tv_shimmer.dart';

/// Android TV grid screen for generic Innertube browse sections.
class TvBrowseSectionScreen extends ConsumerWidget {
  final String browseId;
  final String? params;
  final String title;

  const TvBrowseSectionScreen({
    super.key,
    required this.browseId,
    this.params,
    required this.title,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final key = (browseId: browseId, params: params);
    final resultAsync = ref.watch(browseSectionProvider(key));

    return resultAsync.when(
      loading: () => TvCollectionScaffold(
        title: title,
        body: const TvPosterGridShimmer(padding: EdgeInsets.zero),
      ),
      error: (_, _) => TvCollectionScaffold(
        title: title,
        body: ErrorRetryWidget(
          message: l10n.failedToLoadHomeFeed,
          onRetry: () => ref.invalidate(browseSectionProvider(key)),
        ),
      ),
      data: (result) {
        final nonEmptySections = result.sections
            .where((section) => section.contents.isNotEmpty)
            .toList();
        if (nonEmptySections.isEmpty) {
          return TvCollectionScaffold(
            title: title,
            body: EmptyStateWidget(
              icon: LucideIcons.compass,
              title: l10n.noContentAvailable,
            ),
          );
        }

        return TvCollectionScaffold(
          title: title,
          body: CustomScrollView(
            slivers: [
              for (final section in nonEmptySections) ...[
                if (section.title.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 12, bottom: 10),
                      child: Text(
                        section.title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: TvColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  ),
                TvPosterSliverGrid(
                  padding: const EdgeInsets.only(bottom: 16),
                  itemCount: section.contents.length,
                  itemBuilder: (context, index) =>
                      _buildCard(context, ref, section.contents[index]),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildCard(BuildContext context, WidgetRef ref, dynamic item) {
    if (item is SongDetailed) {
      return TvPosterCard(
        title: item.name,
        subtitle: displayArtists(item.artists),
        imageUrl: item.thumbnails.isNotEmpty ? item.thumbnails.last.url : null,
        onSelect: item.isPlayable
            ? () => ref
                  .read(playerStateProvider.notifier)
                  .playVideoId(
                    item.videoId,
                    isVideo: item.type == 'VIDEO',
                    isExplicit: item.isExplicit,
                  )
            : null,
        onLongSelect: () => ContextMenuSheet.showForSong(
          context,
          videoId: item.videoId,
          title: item.name,
          artist: displayArtists(item.artists),
          artists: item.artists,
          thumbnailUrl: item.thumbnails.isNotEmpty
              ? item.thumbnails.last.url
              : null,
          duration: item.duration,
          albumId: item.album?.albumId,
          artistId: primaryArtistId(item.artists),
          isVideo: item.type == 'VIDEO',
          isExplicit: item.isExplicit,
          isPlayable: item.isPlayable,
        ),
      );
    }
    if (item is VideoDetailed) {
      return TvPosterCard(
        title: item.name,
        subtitle: displayArtists(item.artists),
        imageUrl: item.thumbnails.isNotEmpty ? item.thumbnails.last.url : null,
        onSelect: item.isPlayable
            ? () => ref
                  .read(playerStateProvider.notifier)
                  .playVideoId(
                    item.videoId,
                    isVideo: true,
                    isExplicit: item.isExplicit,
                  )
            : null,
        onLongSelect: () => ContextMenuSheet.showForSong(
          context,
          videoId: item.videoId,
          title: item.name,
          artist: displayArtists(item.artists),
          artists: item.artists,
          thumbnailUrl: item.thumbnails.isNotEmpty
              ? item.thumbnails.last.url
              : null,
          duration: item.duration,
          artistId: primaryArtistId(item.artists),
          isVideo: true,
          isExplicit: item.isExplicit,
          isPlayable: item.isPlayable,
        ),
      );
    }
    if (item is AlbumDetailed) {
      return TvPosterCard(
        title: item.name,
        subtitle: [
          displayArtists(item.artists),
          if (item.year != null) '${item.year}',
        ].where((part) => part.isNotEmpty).join(' • '),
        imageUrl: item.thumbnails.isNotEmpty ? item.thumbnails.last.url : null,
        onSelect: () => context.push('/album/${item.albumId}'),
        onLongSelect: () => ContextMenuSheet.showForAlbum(
          context,
          albumId: item.albumId,
          name: item.name,
          artist: displayArtists(item.artists),
          artistId: primaryArtistId(item.artists),
          thumbnailUrl: item.thumbnails.isNotEmpty
              ? item.thumbnails.last.url
              : null,
          year: item.year,
        ),
      );
    }
    if (item is PlaylistDetailed) {
      return TvPosterCard(
        title: item.name,
        subtitle: displayArtists(item.artists),
        imageUrl: item.thumbnails.isNotEmpty ? item.thumbnails.last.url : null,
        onSelect: () => context.push('/playlist/${item.playlistId}'),
        onLongSelect: () => ContextMenuSheet.showForPlaylist(
          context,
          playlistId: item.playlistId,
          name: item.name,
          thumbnailUrl: item.thumbnails.isNotEmpty
              ? item.thumbnails.last.url
              : null,
        ),
      );
    }
    if (item is ArtistDetailed) {
      return TvPosterCard(
        title: item.name,
        subtitle: item.monthlyListeners,
        imageUrl: item.thumbnails.isNotEmpty ? item.thumbnails.last.url : null,
        shape: ThumbnailShape.circle,
        onSelect: () => context.push('/artist/${item.artistId}'),
        onLongSelect: () => ContextMenuSheet.showForArtist(
          context,
          artistId: item.artistId,
          name: item.name,
          thumbnailUrl: item.thumbnails.isNotEmpty
              ? item.thumbnails.last.url
              : null,
        ),
      );
    }
    if (item is PodcastDetailed) {
      return TvPosterCard(
        title: item.name,
        subtitle: item.author,
        imageUrl: item.thumbnails.isNotEmpty ? item.thumbnails.last.url : null,
        onSelect: () => context.push('/podcast/${item.browseId}'),
        onLongSelect: () => ContextMenuSheet.showForPodcast(
          context,
          browseId: item.browseId,
          name: item.name,
          author: item.author,
          thumbnailUrl: item.thumbnails.isNotEmpty
              ? item.thumbnails.last.url
              : null,
        ),
      );
    }
    if (item is EpisodeDetailed) {
      return TvPosterCard(
        title: item.name,
        subtitle: [
          if (item.podcastName != null) item.podcastName!,
          if (item.date != null) item.date!,
        ].join(' • '),
        imageUrl: item.thumbnails.isNotEmpty ? item.thumbnails.last.url : null,
        onSelect: () => context.push('/episode/${item.videoId}'),
      );
    }
    return const SizedBox.shrink();
  }
}

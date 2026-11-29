import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/layout_breakpoints.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../providers/connectivity_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../shared/widgets/album_card.dart';
import '../../../shared/widgets/artist_card.dart';
import '../../../shared/widgets/card_menu_button.dart';
import '../../../shared/widgets/context_menu_sheet.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/error_retry_widget.dart';
import '../../../shared/widgets/playlist_card.dart';
import '../../../shared/widgets/scale_button.dart';
import '../../../shared/widgets/shelf_card_layout.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import '../../../shared/widgets/song_tile.dart';
import '../../../shared/widgets/thumbnail_widget.dart';
import '../providers/ytm_library_provider.dart';

/// Shared responsive list/grid body for YouTube Music personal library items.
class YtmLibraryBody extends ConsumerWidget {
  final EdgeInsetsGeometry padding;

  const YtmLibraryBody({
    super.key,
    this.padding = const EdgeInsets.symmetric(
      horizontal: kCompactContentPadding,
      vertical: 8,
    ),
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final feed = ref.watch(ytmLibraryFeedProvider);
    final isGridView = ref.watch(
      settingsProvider.select((s) => s.isLibraryGridView),
    );
    final isOffline = ref.watch(isOfflineProvider);

    if (feed.isLoading && feed.items.isEmpty) {
      return ShimmerLoading(
        variant: isGridView ? ShimmerVariant.mediaGrid : ShimmerVariant.tile,
      );
    }

    if (feed.error != null && feed.items.isEmpty) {
      return ErrorRetryWidget(
        message: l10n.ytmActionFailed,
        onRetry: () => ref.read(ytmLibraryFeedProvider.notifier).refresh(),
      );
    }

    final items = feed.filteredItems;
    if (items.isEmpty) {
      return EmptyStateWidget(
        icon: LucideIcons.music,
        title: l10n.ytmEmptyTitle,
        body: l10n.ytmEmptySubtitle,
      );
    }

    final isCompact = isCompactShell(MediaQuery.sizeOf(context));

    return LayoutBuilder(
      builder: (context, constraints) {
        final contentWidth = constraints.maxWidth;
        final gridColumns = isCompact
            ? 2
            : contentWidth < kFeedFourColumnContentWidth
            ? 3
            : contentWidth < kExpandedBreakpoint
            ? 4
            : 5;

        final runs = _groupItems(items, isGridView: isGridView);

        return RefreshIndicator(
          onRefresh: () => ref.read(ytmLibraryFeedProvider.notifier).refresh(),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: padding,
                sliver: SliverMainAxisGroup(
                  slivers: [
                    for (final run in runs)
                      if (run.isCardGroup && isGridView)
                        SliverPadding(
                          padding: const EdgeInsets.only(bottom: 16),
                          sliver: SliverGrid(
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: gridColumns,
                                  mainAxisSpacing: 16,
                                  crossAxisSpacing: 16,
                                  childAspectRatio: 0.78,
                                ),
                            delegate: SliverChildBuilderDelegate(
                              (context, index) => _buildGridCard(
                                context,
                                run.items[index],
                                cardWidth: _cardWidth(
                                  contentWidth,
                                  gridColumns,
                                ),
                              ),
                              childCount: run.items.length,
                            ),
                          ),
                        )
                      else
                        SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) =>
                                _buildRowTile(context, ref, run.items[index]),
                            childCount: run.items.length,
                          ),
                        ),
                    if (feed.continuation != null)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: feed.isLoadingMore
                                ? const CircularProgressIndicator()
                                : OutlinedButton(
                                    onPressed: isOffline
                                        ? null
                                        : () => ref
                                              .read(
                                                ytmLibraryFeedProvider.notifier,
                                              )
                                              .loadMore(),
                                    child: Text(l10n.ytmLoadMore),
                                  ),
                          ),
                        ),
                      ),
                    const SliverToBoxAdapter(child: SizedBox(height: 24)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  double _cardWidth(double contentWidth, int columns) {
    final available = contentWidth - 32 - (columns - 1) * 16;
    return (available / columns).clamp(110.0, 220.0);
  }

  Widget _buildGridCard(
    BuildContext context,
    Object item, {
    required double cardWidth,
  }) {
    return switch (item) {
      PlaylistDetailed p => LayoutBuilder(
        builder: (_, constraints) => PlaylistCard(
          playlistId: p.playlistId,
          name: p.name,
          artist: ArtistBasic.formatNames(p.artists),
          thumbnailUrl: p.thumbnails.lastOrNull?.url,
          cardWidth: constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : cardWidth,
          showMenuButton: true,
          onTap: () => context.push('/playlist/${p.playlistId}'),
        ),
      ),
      AlbumDetailed a => LayoutBuilder(
        builder: (_, constraints) => AlbumCard(
          albumId: a.albumId,
          name: a.name,
          artist: ArtistBasic.formatNames(a.artists),
          thumbnailUrl: a.thumbnails.lastOrNull?.url,
          year: a.year,
          cardWidth: constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : cardWidth,
          showMenuButton: true,
          onTap: () => context.push('/album/${a.albumId}'),
        ),
      ),
      ArtistDetailed ar => LayoutBuilder(
        builder: (_, constraints) => ArtistCard(
          artistId: ar.artistId,
          name: ar.name,
          thumbnailUrl: ar.thumbnails.lastOrNull?.url,
          monthlyListeners: ar.monthlyListeners,
          cardWidth: constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : cardWidth,
          showMenuButton: true,
          onTap: () => context.push('/artist/${ar.artistId}'),
        ),
      ),
      PodcastDetailed pod => _YtmPodcastGridCard(
        podcast: pod,
        cardWidth: cardWidth,
      ),
      _ => const SizedBox.shrink(),
    };
  }

  Widget _buildRowTile(BuildContext context, WidgetRef ref, Object item) {
    return switch (item) {
      SongDetailed s => SongTile(
        videoId: s.videoId,
        title: s.name,
        artist: ArtistBasic.formatNames(s.artists),
        thumbnailUrl: s.thumbnails.lastOrNull?.url,
        duration: s.duration,
        albumName: s.album?.name,
        albumId: s.album?.albumId,
        artists: s.artists,
        isExplicit: s.isExplicit,
        showMenuButton: true,
      ),
      VideoDetailed v => SongTile(
        videoId: v.videoId,
        title: v.name,
        artist: ArtistBasic.formatNames(v.artists),
        thumbnailUrl: v.thumbnails.lastOrNull?.url,
        duration: v.duration,
        isVideo: true,
        artists: v.artists,
        showMenuButton: true,
      ),
      PlaylistDetailed p => _YtmEntityListTile(
        title: p.name,
        subtitle: ArtistBasic.formatNames(p.artists),
        thumbnailUrl: p.thumbnails.lastOrNull?.url,
        onTap: () => context.push('/playlist/${p.playlistId}'),
        onMenu: () => ContextMenuSheet.showForPlaylist(
          context,
          playlistId: p.playlistId,
          name: p.name,
          artist: ArtistBasic.formatNames(p.artists),
          thumbnailUrl: p.thumbnails.lastOrNull?.url,
        ),
      ),
      AlbumDetailed a => _YtmEntityListTile(
        title: a.name,
        subtitle: ArtistBasic.formatNames(a.artists),
        thumbnailUrl: a.thumbnails.lastOrNull?.url,
        onTap: () => context.push('/album/${a.albumId}'),
        onMenu: () => ContextMenuSheet.showForAlbum(
          context,
          albumId: a.albumId,
          name: a.name,
          artist: ArtistBasic.formatNames(a.artists),
          thumbnailUrl: a.thumbnails.lastOrNull?.url,
          year: a.year,
        ),
      ),
      ArtistDetailed ar => _YtmEntityListTile(
        title: ar.name,
        subtitle: ar.monthlyListeners,
        thumbnailUrl: ar.thumbnails.lastOrNull?.url,
        shape: ThumbnailShape.circle,
        onTap: () => context.push('/artist/${ar.artistId}'),
        onMenu: () => ContextMenuSheet.showForArtist(
          context,
          artistId: ar.artistId,
          name: ar.name,
          thumbnailUrl: ar.thumbnails.lastOrNull?.url,
        ),
      ),
      PodcastDetailed pod => _YtmEntityListTile(
        title: pod.name,
        subtitle: pod.author,
        thumbnailUrl: pod.thumbnails.lastOrNull?.url,
        onTap: () => context.push('/podcast/${pod.browseId}'),
        onMenu: () => ContextMenuSheet.showForPodcast(
          context,
          browseId: pod.browseId,
          name: pod.name,
          author: pod.author,
          thumbnailUrl: pod.thumbnails.lastOrNull?.url,
        ),
      ),
      EpisodeDetailed ep => _YtmEntityListTile(
        title: ep.name,
        subtitle: ep.podcastName,
        thumbnailUrl: ep.thumbnails.lastOrNull?.url,
        onTap: () => context.push('/episode/${ep.videoId}'),
        onMenu: () => ContextMenuSheet.showForEpisode(
          context,
          videoId: ep.videoId,
          name: ep.name,
          podcastName: ep.podcastName,
          podcastBrowseId: ep.podcastId,
          thumbnailUrl: ep.thumbnails.lastOrNull?.url,
          date: ep.date,
        ),
      ),
      _ => const SizedBox.shrink(),
    };
  }
}

class _YtmItemRun {
  final bool isCardGroup;
  final List<Object> items;

  const _YtmItemRun({required this.isCardGroup, required this.items});
}

List<_YtmItemRun> _groupItems(List<Object> items, {required bool isGridView}) {
  if (!isGridView) {
    return [_YtmItemRun(isCardGroup: false, items: items)];
  }
  final runs = <_YtmItemRun>[];
  var currentIsCard = _isCardItem(items.first);
  var bucket = <Object>[items.first];

  for (var i = 1; i < items.length; i++) {
    final item = items[i];
    final nextIsCard = _isCardItem(item);
    if (nextIsCard == currentIsCard) {
      bucket.add(item);
    } else {
      runs.add(_YtmItemRun(isCardGroup: currentIsCard, items: bucket));
      currentIsCard = nextIsCard;
      bucket = [item];
    }
  }
  runs.add(_YtmItemRun(isCardGroup: currentIsCard, items: bucket));
  return runs;
}

bool _isCardItem(Object item) =>
    item is PlaylistDetailed ||
    item is AlbumDetailed ||
    item is ArtistDetailed ||
    item is PodcastDetailed;

class _YtmPodcastGridCard extends StatelessWidget {
  final PodcastDetailed podcast;
  final double cardWidth;

  const _YtmPodcastGridCard({required this.podcast, required this.cardWidth});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: cardWidth,
      child: ScaleButton(
        onTap: () => context.push('/podcast/${podcast.browseId}'),
        onLongPress: () => ContextMenuSheet.showForPodcast(
          context,
          browseId: podcast.browseId,
          name: podcast.name,
          author: podcast.author,
          thumbnailUrl: podcast.thumbnails.lastOrNull?.url,
        ),
        child: ShelfCardLayout(
          cardWidth: cardWidth,
          coverBuilder: (coverSize) => Stack(
            children: [
              ThumbnailWidget(
                imageUrl: podcast.thumbnails.lastOrNull?.url,
                size: coverSize,
                shape: ThumbnailShape.rounded,
              ),
              Positioned(
                top: 8,
                right: 8,
                child: CardMenuButton(
                  onPressed: () => ContextMenuSheet.showForPodcast(
                    context,
                    browseId: podcast.browseId,
                    name: podcast.name,
                    author: podcast.author,
                    thumbnailUrl: podcast.thumbnails.lastOrNull?.url,
                  ),
                ),
              ),
            ],
          ),
          textBlock: [
            Text(
              podcast.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              podcast.author ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _YtmEntityListTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? thumbnailUrl;
  final ThumbnailShape shape;
  final VoidCallback onTap;
  final VoidCallback onMenu;

  const _YtmEntityListTile({
    required this.title,
    this.subtitle,
    this.thumbnailUrl,
    this.shape = ThumbnailShape.rounded,
    required this.onTap,
    required this.onMenu,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      leading: ThumbnailWidget(imageUrl: thumbnailUrl, size: 48, shape: shape),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: subtitle != null && subtitle!.isNotEmpty
          ? Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis)
          : null,
      trailing: IconButton(
        icon: const Icon(LucideIcons.ellipsisVertical, size: 18),
        onPressed: onMenu,
      ),
      onTap: onTap,
      onLongPress: onMenu,
    );
  }
}

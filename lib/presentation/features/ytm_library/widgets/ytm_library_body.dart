import 'dart:async';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/layout_breakpoints.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../providers/connectivity_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../shared/widgets/album_card.dart';
import '../../../shared/widgets/album_tile.dart';
import '../../../shared/widgets/artist_card.dart';
import '../../../shared/widgets/artist_tile.dart';
import '../../../shared/widgets/collection_shimmer.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/episode_tile.dart';
import '../../../shared/widgets/error_retry_widget.dart';
import '../../../shared/widgets/playlist_card.dart';
import '../../../shared/widgets/playlist_tile.dart';
import '../../../shared/widgets/podcast_card.dart';
import '../../../shared/widgets/podcast_tile.dart';
import '../../../shared/widgets/scale_button.dart';
import '../../../shared/widgets/shelf_card_layout.dart';
import '../../../shared/widgets/song_tile.dart';

import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../providers/ytm_library_provider.dart';
import 'create_ytm_playlist_dialog.dart';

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
    final style =
        feed.selectedBrowseId == feMusicLibraryArtists ||
            feed.selectedBrowseId == feMusicLibrarySubscriptions
        ? LibraryCollectionStyle.artist
        : LibraryCollectionStyle.media;

    if (feed.isLoading && feed.items.isEmpty) {
      return LibraryCollectionShimmer(grid: isGridView, style: style);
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
    final runs = _groupItems(items, isGridView: isGridView);
    final gridDelegate = libraryCollectionGridDelegate(
      compact: isCompact,
      style: style,
    );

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
                        gridDelegate: gridDelegate,
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => _buildGridCard(
                            context,
                            run.items[index],
                            l10n: l10n,
                            isOffline: isOffline,
                          ),
                          childCount: run.items.length,
                        ),
                      ),
                    )
                  else
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => _buildRowTile(
                          context,
                          run.items[index],
                          l10n: l10n,
                          isOffline: isOffline,
                        ),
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
                                          .read(ytmLibraryFeedProvider.notifier)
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
  }

  Widget _buildGridCard(
    BuildContext context,
    Object item, {
    required AppLocalizations l10n,
    required bool isOffline,
  }) {
    return switch (item) {
      YtmLibraryQuickActionItem action => _YtmQuickActionCard(
        label: _quickActionLabel(l10n, action),
        icon: _quickActionIcon(action),
        enabled: !isOffline,
        onTap: () => _runQuickAction(context, action),
      ),
      PlaylistDetailed p => PlaylistCard(
        playlistId: p.playlistId,
        name: p.name,
        artist: ArtistBasic.formatNames(p.artists),
        thumbnailUrl: p.thumbnails.lastOrNull?.url,
        heroTag: 'ytm_playlist_${p.playlistId}',
      ),
      AlbumDetailed a => AlbumCard(
        albumId: a.albumId,
        name: a.name,
        artist: ArtistBasic.formatNames(a.artists),
        thumbnailUrl: a.thumbnails.lastOrNull?.url,
        year: a.year,
        heroTag: 'ytm_album_${a.albumId}',
      ),
      ArtistDetailed ar => ArtistCard(
        artistId: ar.artistId,
        name: ar.name,
        thumbnailUrl: ar.thumbnails.lastOrNull?.url,
        monthlyListeners: ar.monthlyListeners,
        heroTag: 'ytm_artist_${ar.artistId}',
      ),
      PodcastDetailed pod => PodcastCard(
        browseId: pod.browseId,
        name: pod.name,
        author: pod.author,
        thumbnailUrl: pod.thumbnails.lastOrNull?.url,
        heroTag: 'ytm_podcast_${pod.browseId}',
      ),
      _ => const SizedBox.shrink(),
    };
  }

  Widget _buildRowTile(
    BuildContext context,
    Object item, {
    required AppLocalizations l10n,
    required bool isOffline,
  }) {
    return switch (item) {
      YtmLibraryQuickActionItem action => _YtmQuickActionTile(
        label: _quickActionLabel(l10n, action),
        icon: _quickActionIcon(action),
        enabled: !isOffline,
        onTap: () => _runQuickAction(context, action),
      ),
      SongDetailed s => SongTile(
        videoId: s.videoId,
        title: s.name,
        artist: ArtistBasic.formatNames(s.artists),
        thumbnailUrl: s.thumbnails.lastOrNull?.url,
        duration: s.duration,
        albumName: s.album?.name,
        albumId: s.album?.albumId,
        artists: s.artists,
        isVideo: s.type == 'VIDEO',
        isExplicit: s.isExplicit,
        ytmHistoryFeedbackToken: s.feedbackToken,
        showMenuButton: true,
      ),
      VideoDetailed v => SongTile(
        videoId: v.videoId,
        title: v.name,
        artist: ArtistBasic.formatNames(v.artists),
        thumbnailUrl: v.thumbnails.lastOrNull?.url,
        duration: v.duration,
        isVideo: v.type == 'VIDEO',
        artists: v.artists,
        showMenuButton: true,
      ),
      PlaylistDetailed p => PlaylistTile(
        playlistId: p.playlistId,
        name: p.name,
        artist: ArtistBasic.formatNames(p.artists),
        thumbnailUrl: p.thumbnails.lastOrNull?.url,
        showMenuButton: true,
      ),
      AlbumDetailed a => AlbumTile(
        albumId: a.albumId,
        name: a.name,
        artist: ArtistBasic.formatNames(a.artists),
        thumbnailUrl: a.thumbnails.lastOrNull?.url,
        year: a.year,
        showMenuButton: true,
      ),
      ArtistDetailed ar => ArtistTile(
        artistId: ar.artistId,
        name: ar.name,
        thumbnailUrl: ar.thumbnails.lastOrNull?.url,
        monthlyListeners: ar.monthlyListeners,
        showMenuButton: true,
      ),
      PodcastDetailed pod => PodcastTile(
        browseId: pod.browseId,
        name: pod.name,
        author: pod.author,
        thumbnailUrl: pod.thumbnails.lastOrNull?.url,
        showMenuButton: true,
      ),
      EpisodeDetailed ep => EpisodeTile(
        videoId: ep.videoId,
        name: ep.name,
        podcastName: ep.podcastName,
        podcastBrowseId: ep.podcastId,
        thumbnailUrl: ep.thumbnails.lastOrNull?.url,
        date: ep.date,
        showMenuButton: true,
      ),
      _ => const SizedBox.shrink(),
    };
  }

  void _runQuickAction(BuildContext context, YtmLibraryQuickActionItem item) {
    switch (item.action) {
      case YtmLibraryQuickAction.createPlaylist:
        unawaited(CreateYtmPlaylistDialog.showCreate(context));
    }
  }

  String _quickActionLabel(
    AppLocalizations l10n,
    YtmLibraryQuickActionItem item,
  ) {
    return switch (item.action) {
      YtmLibraryQuickAction.createPlaylist => l10n.ytmNewPlaylist,
    };
  }

  IconData _quickActionIcon(YtmLibraryQuickActionItem item) {
    return switch (item.action) {
      YtmLibraryQuickAction.createPlaylist => LucideIcons.plus,
    };
  }
}

class _YtmQuickActionCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _YtmQuickActionCard({
    required this.label,
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: ScaleButton(
        onTap: enabled ? onTap : null,
        child: ShelfCardLayout(
          cardWidth: 150,
          coverBuilder: (size) => Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: cs.surfaceContainer,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Icon(icon, size: size * 0.32, color: cs.primary),
          ),
          textBlock: [
            const SizedBox(height: 8),
            Text(
              label,
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _YtmQuickActionTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _YtmQuickActionTile({
    required this.label,
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: ListTile(
        enabled: enabled,
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: cs.surfaceContainer,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: cs.outlineVariant),
          ),
          child: Icon(icon, size: 22, color: cs.primary),
        ),
        title: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
        onTap: enabled ? onTap : null,
      ),
    );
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
    item is PodcastDetailed ||
    item is YtmLibraryQuickActionItem;

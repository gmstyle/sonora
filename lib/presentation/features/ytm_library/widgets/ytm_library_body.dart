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
import '../../../shared/widgets/song_tile.dart';

import 'package:lucide_icons_flutter/lucide_icons.dart';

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
                          (context, index) => _buildGridCard(run.items[index]),
                          childCount: run.items.length,
                        ),
                      ),
                    )
                  else
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => _buildRowTile(run.items[index]),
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

  Widget _buildGridCard(Object item) {
    return switch (item) {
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

  Widget _buildRowTile(Object item) {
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

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/player_colors.dart';
import '../../../../domain/models/queue_track.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../providers/music_repository_provider.dart';
import '../../../providers/player_provider.dart';
import '../../../shared/widgets/album_card.dart';
import '../../../shared/widgets/artist_card.dart';
import '../../../shared/widgets/error_retry_widget.dart';
import '../../../shared/widgets/hover_carousel_arrows.dart';
import '../../../shared/widgets/playlist_card.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import '../../../shared/widgets/song_tile.dart';
import '../../../shared/widgets/video_card.dart';
import '../../podcast/providers/podcast_provider.dart';
import '../player_navigation.dart';
import '../../../../core/utils/artists_utils.dart';

final songRelatedProvider = FutureProvider.family<List<RelatedSection>, String>(
  (ref, videoId) async {
    final repo = ref.watch(musicRepositoryProvider);
    final watch = await repo.getWatchPlaylist(videoId: videoId);
    final relatedId = watch.relatedBrowseId;
    if (relatedId == null || relatedId.isEmpty) return [];
    return repo.getSongRelated(relatedId);
  },
);

class RelatedView extends ConsumerWidget {
  final String videoId;

  /// Renders the shelves in a [Column] so a parent scroll can own them.
  final bool embedded;

  const RelatedView({super.key, required this.videoId, this.embedded = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(playerStateProvider.select((s) => s.currentSong));
    final track = current != null ? QueueTrack.fromMediaItem(current) : null;
    if (track != null && track.isEpisode) {
      final browseId = track.podcastBrowseId;
      if (browseId == null || browseId.isEmpty) {
        return const SizedBox.shrink();
      }
      return _PodcastEpisodesRelated(
        key: ValueKey('podcast_related_$browseId'),
        browseId: browseId,
        embedded: embedded,
      );
    }

    final relatedAsync = ref.watch(songRelatedProvider(videoId));
    final pc = PlayerColors.of(context);
    final l10n = AppLocalizations.of(context)!;

    return relatedAsync.when(
      loading: () => embedded
          ? const Column(
              children: [
                ShimmerLoading(variant: ShimmerVariant.tile),
                ShimmerLoading(variant: ShimmerVariant.tile),
                ShimmerLoading(
                  variant: ShimmerVariant.carousel,
                  cardWidth: 140,
                ),
              ],
            )
          : const _RelatedShimmer(),
      error: (e, _) => embedded
          ? Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => ref.invalidate(songRelatedProvider(videoId)),
                child: Text(l10n.failedToLoadRelated),
              ),
            )
          : ErrorRetryWidget(
              message: l10n.failedToLoadRelated,
              onRetry: () => ref.invalidate(songRelatedProvider(videoId)),
            ),
      data: (sections) {
        if (sections.isEmpty) {
          final empty = Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.orbit, size: 48, color: pc.labelMuted),
              const SizedBox(height: 16),
              Text(
                l10n.noRelatedContent,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: pc.subtitle),
                textAlign: TextAlign.center,
              ),
            ],
          );
          return embedded
              ? Padding(padding: const EdgeInsets.all(24), child: empty)
              : Center(child: empty);
        }

        final blocks = [
          for (final section in sections)
            _RelatedSectionBlock(section: section),
          const SizedBox(height: 24),
        ];
        if (embedded) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: blocks,
          );
        }
        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: blocks,
        );
      },
    );
  }
}

class _PodcastEpisodesRelated extends ConsumerWidget {
  final String browseId;
  final bool embedded;

  const _PodcastEpisodesRelated({
    super.key,
    required this.browseId,
    this.embedded = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final podcastAsync = ref.watch(podcastProvider(browseId));
    final pc = PlayerColors.of(context);
    final l10n = AppLocalizations.of(context)!;

    return podcastAsync.when(
      loading: () => embedded
          ? const Column(
              children: [
                ShimmerLoading(variant: ShimmerVariant.tile),
                ShimmerLoading(variant: ShimmerVariant.tile),
                ShimmerLoading(variant: ShimmerVariant.tile),
              ],
            )
          : const _RelatedShimmer(),
      error: (e, _) => embedded
          ? Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => ref.invalidate(podcastProvider(browseId)),
                child: Text(l10n.failedToLoadRelated),
              ),
            )
          : ErrorRetryWidget(
              message: l10n.failedToLoadRelated,
              onRetry: () => ref.invalidate(podcastProvider(browseId)),
            ),
      data: (podcast) {
        final episodes = podcast.episodes
            .where((e) => e.videoId.isNotEmpty)
            .toList();
        if (episodes.isEmpty) {
          final empty = Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.orbit, size: 48, color: pc.labelMuted),
              const SizedBox(height: 16),
              Text(
                l10n.noRelatedContent,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: pc.subtitle),
                textAlign: TextAlign.center,
              ),
            ],
          );
          return embedded
              ? Padding(padding: const EdgeInsets.all(24), child: empty)
              : Center(child: empty);
        }

        final authorName = podcast.author?.name ?? podcast.name;

        Widget itemAt(int index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                l10n.moreFromPodcast,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: pc.titlePrimary,
                ),
              ),
            );
          }
          final episode = episodes[index - 1];
          final seconds = Parser.parseDuration(episode.duration);
          return SongTile(
            videoId: episode.videoId,
            title: episode.name,
            artist: authorName,
            artistId: podcast.author?.artistId,
            thumbnailUrl: episode.thumbnails.isNotEmpty
                ? episode.thumbnails.last.url
                : null,
            duration: seconds,
            playCount: episode.date,
            isVideo: false,
            onTap: () async {
              final playableIndex = episodes.indexWhere(
                (e) => e.videoId == episode.videoId,
              );
              if (playableIndex < 0) return;
              await ref
                  .read(playerStateProvider.notifier)
                  .playPodcast(
                    episodes,
                    podcastBrowseId: browseId,
                    podcastName: podcast.name,
                    authorName: authorName,
                    authorId: podcast.author?.artistId,
                    startIndex: playableIndex,
                  );
            },
          );
        }

        if (embedded) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < episodes.length + 1; i++) itemAt(i),
              const SizedBox(height: 24),
            ],
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 24),
          itemCount: episodes.length + 1,
          itemBuilder: (context, index) => itemAt(index),
        );
      },
    );
  }
}

class _RelatedSectionBlock extends ConsumerStatefulWidget {
  final RelatedSection section;

  const _RelatedSectionBlock({required this.section});

  @override
  ConsumerState<_RelatedSectionBlock> createState() =>
      _RelatedSectionBlockState();
}

class _RelatedSectionBlockState extends ConsumerState<_RelatedSectionBlock> {
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final section = widget.section;
    final title = section.title.isNotEmpty ? section.title : '';
    final contents = section.contents;
    if (contents.isEmpty) return const SizedBox.shrink();

    // Description-only shelf
    if (contents.length == 1 && contents.first is String) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            Text(
              contents.first as String,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      );
    }

    final hasSongs = contents.any((c) => c is SongDetailed);
    final hasCards = contents.any(
      (c) =>
          c is AlbumDetailed ||
          c is ArtistDetailed ||
          c is PlaylistDetailed ||
          c is VideoDetailed,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        if (hasSongs)
          ...contents.whereType<SongDetailed>().map(
            (song) => SongTile(
              videoId: song.videoId,
              title: song.name,
              artist: displayArtists(song.artists),
              artists: song.artists,
              artistId: primaryArtistId(song.artists),
              albumId: song.album?.albumId,
              thumbnailUrl: song.thumbnails.isNotEmpty
                  ? song.thumbnails.last.url
                  : null,
              duration: song.duration,
              isVideo: song.type == 'VIDEO',
              isExplicit: song.isExplicit,
              isPlayable: song.isPlayable,
              onTap: song.isPlayable
                  ? () => ref
                        .read(playerStateProvider.notifier)
                        .playVideoId(
                          song.videoId,
                          isVideo: song.type == 'VIDEO',
                          isExplicit: song.isExplicit,
                        )
                  : null,
            ),
          ),
        if (hasCards)
          SizedBox(
            height: 200,
            child: HoverCarouselArrows(
              controller: _scrollController,
              scrollAmount: 300.0,
              child: ListView.separated(
                controller: _scrollController,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: contents.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final item = contents[index];
                  return _buildCard(context, item);
                },
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCard(BuildContext context, dynamic item) {
    const cardWidth = 140.0;
    if (item is AlbumDetailed) {
      final heroTag = 'related_album_${item.albumId}';
      return AlbumCard(
        albumId: item.albumId,
        name: item.name,
        artist: displayArtists(item.artists),
        artistId: primaryArtistId(item.artists),
        thumbnailUrl: item.thumbnails.isNotEmpty
            ? item.thumbnails.last.url
            : null,
        year: item.year,
        cardWidth: cardWidth,
        heroTag: heroTag,
        onTap: () => closeFullPlayerAndNavigate(
          context,
          '/album/${item.albumId}?heroTag=${Uri.encodeComponent(heroTag)}',
        ),
      );
    }
    if (item is ArtistDetailed) {
      final heroTag = 'related_artist_${item.artistId}';
      return ArtistCard(
        artistId: item.artistId,
        name: item.name,
        thumbnailUrl: item.thumbnails.isNotEmpty
            ? item.thumbnails.last.url
            : null,
        cardWidth: 120,
        heroTag: heroTag,
        onTap: () => closeFullPlayerAndNavigate(
          context,
          '/artist/${item.artistId}?heroTag=${Uri.encodeComponent(heroTag)}',
        ),
      );
    }
    if (item is PlaylistDetailed) {
      final heroTag = 'related_playlist_${item.playlistId}';
      return PlaylistCard(
        playlistId: item.playlistId,
        name: item.name,
        artist: displayArtists(item.artists),
        thumbnailUrl: item.thumbnails.isNotEmpty
            ? item.thumbnails.last.url
            : null,
        cardWidth: cardWidth,
        heroTag: heroTag,
        onTap: () => closeFullPlayerAndNavigate(
          context,
          '/playlist/${item.playlistId}?heroTag=${Uri.encodeComponent(heroTag)}',
        ),
      );
    }
    if (item is VideoDetailed) {
      return VideoCard(
        videoId: item.videoId,
        title: item.name,
        artist: displayArtists(item.artists),
        artists: item.artists,
        thumbnailUrl: item.thumbnails.isNotEmpty
            ? item.thumbnails.last.url
            : null,
        artistId: primaryArtistId(item.artists),
        isExplicit: item.isExplicit,
        isPlayable: item.isPlayable,
      );
    }
    return const SizedBox.shrink();
  }
}

class _RelatedShimmer extends StatelessWidget {
  const _RelatedShimmer();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: const [
        SizedBox(height: 8),
        ShimmerLoading(variant: ShimmerVariant.tile),
        ShimmerLoading(variant: ShimmerVariant.tile),
        ShimmerLoading(variant: ShimmerVariant.tile),
        ShimmerLoading(variant: ShimmerVariant.tile),
        SizedBox(height: 16),
        ShimmerLoading(variant: ShimmerVariant.carousel, cardWidth: 140),
        SizedBox(height: 16),
        ShimmerLoading(variant: ShimmerVariant.tile),
        ShimmerLoading(variant: ShimmerVariant.tile),
        ShimmerLoading(variant: ShimmerVariant.tile),
        SizedBox(height: 16),
        ShimmerLoading(variant: ShimmerVariant.carousel, cardWidth: 140),
      ],
    );
  }
}

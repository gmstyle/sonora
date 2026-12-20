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
import '../../../artist/artist_sections.dart';
import '../../../artist/providers/artist_provider.dart';
import '../../../artist/providers/artist_releases_provider.dart';
import '../../tv_metrics.dart';
import '../../widgets/tv_collection_scaffold.dart';
import '../../widgets/tv_focusable.dart';
import '../../widgets/tv_poster_card.dart';
import '../../widgets/tv_poster_grid.dart';
import '../../widgets/tv_shimmer.dart';

/// Android TV grid for an artist's full albums or singles discography.
class TvArtistReleasesScreen extends ConsumerStatefulWidget {
  final String artistId;
  final ArtistReleaseKind kind;
  final String? artistName;

  const TvArtistReleasesScreen({
    super.key,
    required this.artistId,
    required this.kind,
    this.artistName,
  });

  @override
  ConsumerState<TvArtistReleasesScreen> createState() =>
      _TvArtistReleasesScreenState();
}

class _TvArtistReleasesScreenState
    extends ConsumerState<TvArtistReleasesScreen> {
  ArtistReleaseSort _sort = ArtistReleaseSort.year;

  ArtistReleasesKey get _key => (artistId: widget.artistId, kind: widget.kind);

  String _title(AppLocalizations l10n) {
    final sectionTitle = switch (widget.kind) {
      ArtistReleaseKind.albums => l10n.albums,
      ArtistReleaseKind.singles => l10n.singles,
    };
    final artistName = widget.artistName;
    if (artistName != null && artistName.isNotEmpty) {
      return '$sectionTitle · $artistName';
    }
    return sectionTitle;
  }

  Widget _sortPill(BuildContext context, ArtistReleaseSort sort, String label) {
    final selected = _sort == sort;
    final scheme = Theme.of(context).colorScheme;
    return TvFocusable(
      onSelect: () {
        if (_sort != sort) setState(() => _sort = sort);
      },
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? scheme.primary : TvColors.surfaceButton,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? scheme.primary : TvColors.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: selected ? scheme.onPrimary : TvColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final title = _title(l10n);
    final releasesAsync = ref.watch(artistReleasesProvider(_key));

    return releasesAsync.when(
      loading: () => TvCollectionScaffold(
        title: title,
        body: const TvPosterGridShimmer(padding: EdgeInsets.zero),
      ),
      error: (_, _) => TvCollectionScaffold(
        title: title,
        body: ErrorRetryWidget(
          message: switch (widget.kind) {
            ArtistReleaseKind.albums => l10n.failedToLoadAlbums,
            ArtistReleaseKind.singles => l10n.failedToLoadSingles,
          },
          onRetry: () => ref.invalidate(artistReleasesProvider(_key)),
        ),
      ),
      data: (releases) {
        if (releases.isEmpty) {
          return TvCollectionScaffold(
            title: title,
            body: EmptyStateWidget(
              icon: LucideIcons.disc,
              title: l10n.noContentAvailable,
            ),
          );
        }

        final sorted = sortArtistReleases(releases, _sort);
        final subtitle = switch (widget.kind) {
          ArtistReleaseKind.albums => l10n.albumCount(releases.length),
          ArtistReleaseKind.singles => l10n.singleCount(releases.length),
        };

        return TvCollectionScaffold(
          title: title,
          subtitle: subtitle,
          trailingActions: [
            _sortPill(context, ArtistReleaseSort.year, l10n.sortByYear),
            _sortPill(context, ArtistReleaseSort.title, l10n.sortByTitle),
          ],
          body: TvPosterGrid(
            padding: EdgeInsets.zero,
            itemCount: sorted.length,
            itemBuilder: (context, index) {
              final release = sorted[index];
              return TvPosterCard(
                title: release.name,
                subtitle: [
                  displayArtists(release.artists),
                  if (release.year != null) '${release.year}',
                ].where((part) => part.isNotEmpty).join(' • '),
                imageUrl: release.thumbnails.isNotEmpty
                    ? release.thumbnails.last.url
                    : null,
                onSelect: () => context.push('/album/${release.albumId}'),
                onLongSelect: () => ContextMenuSheet.showForAlbum(
                  context,
                  albumId: release.albumId,
                  name: release.name,
                  artist: displayArtists(release.artists),
                  artistId: primaryArtistId(release.artists),
                  thumbnailUrl: release.thumbnails.isNotEmpty
                      ? release.thumbnails.last.url
                      : null,
                  year: release.year,
                ),
              );
            },
          ),
        );
      },
    );
  }
}

/// Android TV grid for an artist's music videos.
class TvArtistVideosScreen extends ConsumerWidget {
  final String artistId;
  final String? artistName;

  const TvArtistVideosScreen({
    super.key,
    required this.artistId,
    this.artistName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final name = artistName;
    final title = name != null && name.isNotEmpty
        ? '${l10n.videos} · $name'
        : l10n.videos;
    final videosAsync = ref.watch(artistVideosProvider(artistId));

    return videosAsync.when(
      loading: () => TvCollectionScaffold(
        title: title,
        body: const TvPosterGridShimmer(padding: EdgeInsets.zero),
      ),
      error: (_, _) => TvCollectionScaffold(
        title: title,
        body: ErrorRetryWidget(
          message: l10n.failedToLoadVideos,
          onRetry: () => ref.invalidate(artistVideosProvider(artistId)),
        ),
      ),
      data: (videos) {
        if (videos.isEmpty) {
          return TvCollectionScaffold(
            title: title,
            body: EmptyStateWidget(
              icon: LucideIcons.video,
              title: l10n.noContentAvailable,
            ),
          );
        }

        return TvCollectionScaffold(
          title: title,
          subtitle: l10n.videoCount(videos.length),
          body: TvPosterGrid(
            padding: EdgeInsets.zero,
            itemCount: videos.length,
            itemBuilder: (context, index) {
              final video = videos[index];
              return TvPosterCard(
                title: video.name,
                subtitle: displayArtists(video.artists),
                imageUrl: video.thumbnails.isNotEmpty
                    ? video.thumbnails.last.url
                    : null,
                onSelect: video.isPlayable
                    ? () => ref
                          .read(playerStateProvider.notifier)
                          .playPlaylist(videos, startIndex: index)
                    : null,
                onLongSelect: () => ContextMenuSheet.showForSong(
                  context,
                  videoId: video.videoId,
                  title: video.name,
                  artist: displayArtists(video.artists),
                  artists: video.artists,
                  thumbnailUrl: video.thumbnails.isNotEmpty
                      ? video.thumbnails.last.url
                      : null,
                  duration: video.duration,
                  artistId: primaryArtistId(video.artists) ?? artistId,
                  isVideo: true,
                  isExplicit: video.isExplicit,
                  isPlayable: video.isPlayable,
                  playCount: video.viewCount,
                ),
              );
            },
          ),
        );
      },
    );
  }
}

/// Android TV grid for playlists featuring an artist.
class TvArtistFeaturedScreen extends ConsumerWidget {
  final String artistId;
  final String? artistName;

  const TvArtistFeaturedScreen({
    super.key,
    required this.artistId,
    this.artistName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final name = artistName;
    final title = name != null && name.isNotEmpty
        ? '${l10n.featuredOn} · $name'
        : l10n.featuredOn;
    final artistAsync = ref.watch(artistProvider(artistId));

    return artistAsync.when(
      loading: () => TvCollectionScaffold(
        title: title,
        body: const TvPosterGridShimmer(padding: EdgeInsets.zero),
      ),
      error: (_, _) => TvCollectionScaffold(
        title: title,
        body: ErrorRetryWidget(
          message: l10n.failedToLoadArtist,
          onRetry: () => ref.invalidate(artistProvider(artistId)),
        ),
      ),
      data: (artist) {
        final playlists = artistFeaturedOnOnly(artist);
        if (playlists.isEmpty) {
          return TvCollectionScaffold(
            title: title,
            body: EmptyStateWidget(
              icon: LucideIcons.listMusic,
              title: l10n.noContentAvailable,
            ),
          );
        }

        return TvCollectionScaffold(
          title: title,
          subtitle: l10n.playlistCount(playlists.length),
          body: TvPosterGrid(
            padding: EdgeInsets.zero,
            itemCount: playlists.length,
            itemBuilder: (context, index) {
              final playlist = playlists[index];
              return TvPosterCard(
                title: playlist.name,
                subtitle: displayArtists(playlist.artists),
                imageUrl: playlist.thumbnails.isNotEmpty
                    ? playlist.thumbnails.last.url
                    : null,
                onSelect: () =>
                    context.push('/playlist/${playlist.playlistId}'),
                onLongSelect: () => ContextMenuSheet.showForPlaylist(
                  context,
                  playlistId: playlist.playlistId,
                  name: playlist.name,
                  thumbnailUrl: playlist.thumbnails.isNotEmpty
                      ? playlist.thumbnails.last.url
                      : null,
                ),
              );
            },
          ),
        );
      },
    );
  }
}

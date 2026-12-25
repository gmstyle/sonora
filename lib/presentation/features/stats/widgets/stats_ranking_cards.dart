import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/sonora_pulse_tokens.dart';
import '../../../../data/datasources/local/database.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../providers/stats_provider.dart';

Widget _statsCardFrame(
  ThemeData theme, {
  required String title,
  required List<Widget> children,
}) {
  return Card(
    elevation: 0,
    color: theme.colorScheme.surfaceContainer,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(SonoraPulseTokens.radiusMedia),
    ),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ...children,
        ],
      ),
    ),
  );
}

Widget _roundedThumb(
  ThemeData theme, {
  required String? imageUrl,
  required IconData fallbackIcon,
}) {
  return ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: SizedBox(
      width: 40,
      height: 40,
      child: imageUrl != null
          ? CachedNetworkImage(
              imageUrl: imageUrl,
              fit: BoxFit.cover,
              errorWidget: (_, _, _) => Container(
                color: theme.colorScheme.surfaceContainerHighest,
                child: Icon(fallbackIcon, size: 16),
              ),
            )
          : Container(
              color: theme.colorScheme.surfaceContainerHighest,
              child: Icon(fallbackIcon, size: 16),
            ),
    ),
  );
}

class StatsTopArtistsCard extends StatelessWidget {
  const StatsTopArtistsCard({super.key, required this.artists});

  final List<ArtistStats> artists;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return _statsCardFrame(
      theme,
      title: l10n.topArtists,
      children: [
        for (final artist in artists)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  backgroundImage: artist.thumbnailUrl != null
                      ? CachedNetworkImageProvider(artist.thumbnailUrl!)
                      : null,
                  child: artist.thumbnailUrl == null
                      ? const Icon(LucideIcons.user, size: 18)
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        artist.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${artist.playCount} ${l10n.plays}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class StatsTopSongsCard extends StatelessWidget {
  const StatsTopSongsCard({super.key, required this.songs, this.onSongTap});

  final List<HistoryData> songs;
  final ValueChanged<HistoryData>? onSongTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return _statsCardFrame(
      theme,
      title: l10n.topSongs,
      children: [
        for (final song in songs)
          InkWell(
            onTap: onSongTap != null ? () => onSongTap!(song) : null,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  _roundedThumb(
                    theme,
                    imageUrl: song.thumbnailUrl,
                    fallbackIcon: LucideIcons.music,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          song.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          song.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${song.playCount} ${l10n.plays}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class StatsTopPodcastsCard extends StatelessWidget {
  const StatsTopPodcastsCard({super.key, required this.podcasts});

  final List<PodcastStats> podcasts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return _statsCardFrame(
      theme,
      title: l10n.topPodcasts,
      children: [
        for (final podcast in podcasts)
          InkWell(
            onTap: podcast.podcastBrowseId != null
                ? () => context.push('/podcast/${podcast.podcastBrowseId}')
                : null,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  _roundedThumb(
                    theme,
                    imageUrl: podcast.thumbnailUrl,
                    fallbackIcon: LucideIcons.mic,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          podcast.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${podcast.playCount} ${l10n.plays}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class StatsTopEpisodesCard extends StatelessWidget {
  const StatsTopEpisodesCard({super.key, required this.episodes});

  final List<HistoryData> episodes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return _statsCardFrame(
      theme,
      title: l10n.topEpisodes,
      children: [
        for (final episode in episodes)
          InkWell(
            onTap: () => context.push('/episode/${episode.videoId}'),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  _roundedThumb(
                    theme,
                    imageUrl: episode.thumbnailUrl,
                    fallbackIcon: LucideIcons.micVocal,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          episode.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          episode.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${episode.playCount} ${l10n.plays}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

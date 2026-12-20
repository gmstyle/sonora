import 'package:audio_service/audio_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../domain/models/queue_track.dart';
import '../../../../core/theme/player_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../providers/equalizer_provider.dart';
import '../../../providers/player_provider.dart';
import '../../../shared/widgets/context_menu_sheet.dart';
import '../player_navigation.dart';
import 'cast_button.dart';

class TopBar extends ConsumerWidget {
  const TopBar({
    super.key,
    required this.currentSong,
    required this.albumName,
    this.onClose,
    this.showCastButton = false,
    this.showUtilityBadge = false,
  });

  final MediaItem currentSong;
  final String? albumName;
  final VoidCallback? onClose;
  final bool showCastButton;
  final bool showUtilityBadge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final pc = PlayerColors.of(context);
    final track = QueueTrack.fromMediaItem(currentSong);
    final videoId = track.videoId;
    final artistId = track.artistId;
    final albumId = track.albumId;
    final hasActiveUtility =
        showUtilityBadge &&
        (ref.watch(equalizerNotifierProvider.select((s) => s.enabled)) ||
            ref.watch(playerStateProvider.select((s) => s.hasSleepTimer)));

    final moreIcon = Icon(LucideIcons.moreVertical, color: pc.iconPrimary);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          icon: Icon(LucideIcons.chevronDown, color: pc.iconPrimary),
          onPressed: onClose ?? () => Navigator.of(context).pop(),
          tooltip: AppLocalizations.of(context)!.close,
        ),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppLocalizations.of(context)!.playingFrom,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: pc.subtitle,
                  letterSpacing: 1.2,
                ),
              ),
              if (albumName != null)
                Text(
                  albumName!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: pc.titlePrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                )
              else
                Text(
                  AppLocalizations.of(context)!.nowPlaying,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: pc.titlePrimary,
                  ),
                ),
            ],
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showCastButton)
              CastButton(
                size: 20,
                color: pc.iconPrimary,
                style: IconButton.styleFrom(
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                  minimumSize: const Size(38, 38),
                  padding: EdgeInsets.zero,
                ),
              ),
            IconButton(
              icon: hasActiveUtility
                  ? Badge(
                      smallSize: 7,
                      backgroundColor: pc.accent,
                      child: moreIcon,
                    )
                  : moreIcon,
              onPressed: () {
                if (track.isEpisode) {
                  ContextMenuSheet.showForEpisode(
                    context,
                    videoId: videoId,
                    name: currentSong.title,
                    podcastName: currentSong.artist,
                    podcastBrowseId: track.podcastBrowseId,
                    thumbnailUrl: currentSong.artUri?.toString(),
                    date: track.publishDate,
                    showPlayerTools: true,
                    onGoToPodcast: (podcastBrowseId) {
                      closeFullPlayerAndNavigate(
                        context,
                        '/podcast/$podcastBrowseId',
                      );
                    },
                  );
                } else {
                  ContextMenuSheet.showForNowPlaying(
                    context,
                    videoId: videoId,
                    title: currentSong.title,
                    artist: currentSong.artist ?? '',
                    artistsJson: track.artistsJson,
                    thumbnailUrl: currentSong.artUri?.toString(),
                    duration: currentSong.duration?.inSeconds,
                    albumName: albumName,
                    isVideo: track.isVideo,
                    artistId: artistId,
                    albumId: albumId,
                    isExplicit: track.isExplicit,
                    onGoToArtist: (artistId) {
                      closeFullPlayerAndNavigate(context, '/artist/$artistId');
                    },
                    onGoToAlbum: (albumId) {
                      closeFullPlayerAndNavigate(context, '/album/$albumId');
                    },
                  );
                }
              },
            ),
          ],
        ),
      ],
    );
  }
}

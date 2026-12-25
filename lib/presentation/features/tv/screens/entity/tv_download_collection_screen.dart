import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/download_group.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../../providers/download_provider.dart';
import '../../../../providers/player_provider.dart';
import '../../../../shared/widgets/context_menu_sheet.dart';
import '../../../../shared/widgets/thumbnail_widget.dart';
import '../../../downloads/widgets/completed_downloads_view.dart';
import '../../tv_metrics.dart';
import '../../widgets/tv_entity_side_column.dart';
import '../../widgets/tv_focusable.dart';
import '../../widgets/tv_track_row.dart';

/// Dedicated 10-foot Android TV 40/60 split screen for a downloaded collection.
class TvDownloadCollectionScreen extends ConsumerStatefulWidget {
  final String groupKey;

  const TvDownloadCollectionScreen({super.key, required this.groupKey});

  @override
  ConsumerState<TvDownloadCollectionScreen> createState() =>
      _TvDownloadCollectionScreenState();
}

class _TvDownloadCollectionScreenState
    extends ConsumerState<TvDownloadCollectionScreen> {
  final FocusNode _playAllFocus = FocusNode(
    debugLabel: 'tvDownloadCollectionPlayAll',
  );
  bool _popScheduled = false;

  @override
  void dispose() {
    _playAllFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final groups = ref.watch(downloadGroupsProvider);
    DownloadGroup? group;
    for (final g in groups) {
      if (g.key == widget.groupKey) {
        group = g;
        break;
      }
    }

    if (group == null) {
      if (!_popScheduled) {
        _popScheduled = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) Navigator.of(context).maybePop();
        });
      }
      return const Scaffold(
        backgroundColor: TvColors.bg,
        body: SizedBox.shrink(),
      );
    }

    final resolvedGroup = group;
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final playingVideoId = ref.watch(
      playerStateProvider.select((s) => s.currentSong?.id),
    );
    final tracks = sortDownloadTracks(
      resolvedGroup.tracks,
      DownloadsSort.newest,
    );
    final metaParts = <String>[
      downloadGroupSectionTitle(l10n, resolvedGroup.kind),
      downloadGroupCountLabel(l10n, resolvedGroup),
      if (resolvedGroup.totalBytes > 0)
        formatDownloadBytes(resolvedGroup.totalBytes),
    ];

    return Scaffold(
      backgroundColor: TvColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            TvMetrics.overscanHorizontal,
            TvMetrics.overscanVertical,
            TvMetrics.overscanHorizontal,
            TvMetrics.overscanVertical,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TvEntitySideColumn(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TvFocusable(
                      onSelect: () => Navigator.of(context).maybePop(),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: TvColors.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              LucideIcons.chevronLeft,
                              size: 16,
                              color: TvColors.textPrimary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              l10n.back,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: TvColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.6),
                          blurRadius: 24,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: ThumbnailWidget(
                      imageUrl: resolvedGroup.thumbnailUrl,
                      size: 164,
                      shape: ThumbnailShape.rounded,
                      borderRadius: 16,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    resolvedGroup.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: TvColors.textPrimary,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                  ),
                  if (resolvedGroup.artist != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      resolvedGroup.artist!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    metaParts.join(' • '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: TvColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: 224,
                    child: Column(
                      children: [
                        TvFocusable(
                          focusNode: _playAllFocus,
                          autofocus: true,
                          onSelect: tracks.isEmpty
                              ? null
                              : () => playDownloadGroup(
                                  ref,
                                  resolvedGroup,
                                  DownloadsSort.newest,
                                ),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: colorScheme.primary,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: colorScheme.primary.withValues(
                                    alpha: 0.25,
                                  ),
                                  blurRadius: 14,
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  LucideIcons.play,
                                  size: 16,
                                  color: colorScheme.onPrimary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  l10n.playAll,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: colorScheme.onPrimary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        _SideActionButton(
                          icon: LucideIcons.shuffle,
                          label: l10n.shufflePlay,
                          onSelect: tracks.isEmpty
                              ? null
                              : () => playDownloadGroup(
                                  ref,
                                  resolvedGroup,
                                  DownloadsSort.newest,
                                  shuffle: true,
                                ),
                        ),
                        const SizedBox(height: 8),
                        _SideActionButton(
                          icon: LucideIcons.listMusic,
                          label: l10n.addToQueue,
                          onSelect: tracks.isEmpty
                              ? null
                              : () => enqueueDownloadGroup(
                                  context,
                                  ref,
                                  resolvedGroup,
                                  DownloadsSort.newest,
                                ),
                        ),
                        if (resolvedGroup.isCollection) ...[
                          const SizedBox(height: 8),
                          _SideActionButton(
                            icon: LucideIcons.trash2,
                            label: l10n.deleteDownloadCollection,
                            destructive: true,
                            onSelect: () => confirmDeleteDownloadGroup(
                              context,
                              ref,
                              resolvedGroup,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 28),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: tracks.length,
                  itemBuilder: (context, index) {
                    final track = tracks[index];
                    return TvTrackRow(
                      index: index,
                      title: track.title,
                      subtitle: track.artist,
                      duration: formatDownloadBytes(track.fileSize),
                      isExplicit: track.isExplicit,
                      isPlaying: playingVideoId == track.videoId,
                      onLeftAtEdge: () => _playAllFocus.requestFocus(),
                      onSelect: () => playDownloadGroup(
                        ref,
                        resolvedGroup,
                        DownloadsSort.newest,
                        startIndex: index,
                      ),
                      onLongSelect: () {
                        final rootContext = Navigator.of(
                          context,
                          rootNavigator: true,
                        ).context;
                        ContextMenuSheet.showForSong(
                          context,
                          videoId: track.videoId,
                          title: track.title,
                          artist: track.artist,
                          artistsJson: track.artistsJson,
                          thumbnailUrl: track.thumbnailUrl,
                          isVideo: track.isVideo,
                          isExplicit: track.isExplicit,
                          albumName: track.collectionType == 'album'
                              ? track.collectionName
                              : null,
                          albumId: track.collectionType == 'album'
                              ? track.collectionId
                              : null,
                          onDeleteDownload: () => confirmDeleteSingleDownload(
                            rootContext,
                            ref,
                            track,
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SideActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onSelect;
  final bool destructive;

  const _SideActionButton({
    required this.icon,
    required this.label,
    this.onSelect,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final errorColor = theme.colorScheme.error;
    final fg = destructive ? errorColor : TvColors.textPrimary;

    return TvFocusable(
      onSelect: onSelect,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: destructive
              ? errorColor.withValues(alpha: 0.08)
              : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: destructive
                ? errorColor.withValues(alpha: 0.35)
                : TvColors.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: fg),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

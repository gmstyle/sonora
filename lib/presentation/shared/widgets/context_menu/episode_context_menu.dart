import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/link/sonora_link.dart';
import '../../../../domain/models/library_models.dart';
import '../../../../domain/models/queue_track.dart';
import '../../../../domain/usecases/player/play_video_id_use_case.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../features/player/widgets/equalizer_panel.dart';
import '../../../features/player/widgets/player_shared_widgets.dart';
import '../../../providers/action_feedback_provider.dart';
import '../../../providers/android_tv_provider.dart';
import '../../../providers/equalizer_provider.dart';
import '../../../providers/library_notifier.dart';
import '../../../providers/play_video_id_use_case_provider.dart';
import '../../../providers/player_provider.dart';
import '../detail_affinity_button.dart';
import '../thumbnail_widget.dart';
import 'action_tiles.dart';
import 'context_menu_presenter.dart';

class EpisodeContextMenuSheet extends ConsumerWidget {
  final String videoId;
  final String name;
  final String? podcastName;
  final String? podcastBrowseId;
  final String? thumbnailUrl;
  final String? date;
  final void Function(String podcastBrowseId)? onGoToPodcast;
  final bool hideGoToPodcast;
  final VoidCallback? onRemoveFromHistory;
  final bool showPlayerTools;

  const EpisodeContextMenuSheet({
    super.key,
    required this.videoId,
    required this.name,
    this.podcastName,
    this.podcastBrowseId,
    this.thumbnailUrl,
    this.date,
    this.onGoToPodcast,
    this.hideGoToPodcast = false,
    this.onRemoveFromHistory,
    this.showPlayerTools = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isTv = ref.watch(isAndroidTvProvider);
    final isWide = MediaQuery.sizeOf(context).width >= kExpandedBreakpoint;
    final cs = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final eqEnabled = showPlayerTools
        ? ref.watch(equalizerNotifierProvider.select((s) => s.enabled))
        : false;
    final sleepRemaining = showPlayerTools
        ? ref.watch(playerStateProvider.select((s) => s.sleepTimerRemaining))
        : null;
    final hasSleepTimer = showPlayerTools
        ? ref.watch(playerStateProvider.select((s) => s.hasSleepTimer))
        : false;
    final player = ref.read(playerStateProvider.notifier);

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                ThumbnailWidget(
                  imageUrl: thumbnailUrl,
                  size: 48,
                  shape: ThumbnailShape.rounded,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (podcastName != null && podcastName!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          podcastName!,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: cs.onSurfaceVariant),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                if (isWide && !isTv) ...[
                  const SizedBox(width: 6),
                  IconButton(
                    icon: const Icon(LucideIcons.x, size: 18),
                    tooltip: l10n.close,
                    onPressed: () => Navigator.pop(context),
                    style: IconButton.styleFrom(
                      minimumSize: const Size(34, 34),
                      fixedSize: const Size(34, 34),
                      padding: EdgeInsets.zero,
                      foregroundColor: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Divider(),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showPlayerTools && !isTv)
                    ContextQuickActionRow(
                      actions: [
                        ContextQuickAction(
                          icon: LucideIcons.sliders,
                          label: l10n.equalizer,
                          isActive: eqEnabled,
                          onTap: () {
                            final rootCtx = Navigator.of(
                              context,
                              rootNavigator: true,
                            ).context;
                            Navigator.pop(context);
                            if (rootCtx.mounted) {
                              EqualizerPanel.show(rootCtx);
                            }
                          },
                        ),
                        ContextQuickAction(
                          icon: LucideIcons.timer,
                          label: sleepRemaining != null
                              ? '${sleepRemaining.inMinutes.clamp(1, 999)}m'
                              : l10n.quickActionTimer,
                          tooltip: hasSleepTimer
                              ? l10n.sleepTimerActive
                              : l10n.sleepTimer,
                          isActive: hasSleepTimer,
                          onTap: () {
                            final rootCtx = Navigator.of(
                              context,
                              rootNavigator: true,
                            ).context;
                            Navigator.pop(context);
                            if (rootCtx.mounted) {
                              showPlayerTimerDialog(rootCtx, player);
                            }
                          },
                        ),
                        ContextQuickAction(
                          icon: LucideIcons.share2,
                          label: l10n.share,
                          onTap: () {
                            final share = shareSonoraLinkFromMenu(
                              ref,
                              context,
                              link: SonoraLink(
                                kind: SonoraLinkKind.episode,
                                id: videoId,
                              ),
                              title: name,
                              subtitle: podcastName,
                            );
                            Navigator.pop(context);
                            unawaited(share);
                          },
                        ),
                      ],
                    ),
                  if (!showPlayerTools)
                    ActionTile(
                      icon: LucideIcons.play,
                      label: l10n.playNow,
                      onTap: () {
                        final useCase = ref.read(playVideoIdUseCaseProvider);
                        final player = ref.read(playerStateProvider.notifier);
                        final feedback = ref.read(
                          actionFeedbackProvider.notifier,
                        );
                        Navigator.pop(context);
                        _playEpisode(useCase, player, feedback, l10n);
                      },
                    ),
                  if (podcastBrowseId != null && !hideGoToPodcast)
                    ActionTile(
                      icon: LucideIcons.micVocal,
                      label: l10n.goToPodcast,
                      onTap: () {
                        final browseId = podcastBrowseId!;
                        final goToPodcast = onGoToPodcast;
                        if (goToPodcast != null) {
                          Navigator.pop(context);
                          goToPodcast(browseId);
                        } else {
                          pushFromContextMenu(context, '/podcast/$browseId');
                        }
                      },
                    ),
                  LikeEpisodeActionTile(
                    videoId: videoId,
                    name: name,
                    podcastName: podcastName,
                    podcastBrowseId: podcastBrowseId,
                    thumbnailUrl: thumbnailUrl,
                    date: date,
                  ),
                  if (!isTv && !showPlayerTools)
                    ActionTile(
                      icon: LucideIcons.share2,
                      label: l10n.share,
                      onTap: () {
                        final share = shareSonoraLinkFromMenu(
                          ref,
                          context,
                          link: SonoraLink(
                            kind: SonoraLinkKind.episode,
                            id: videoId,
                          ),
                          title: name,
                          subtitle: podcastName,
                        );
                        Navigator.pop(context);
                        unawaited(share);
                      },
                    ),
                  if (onRemoveFromHistory != null)
                    ActionTile(
                      icon: LucideIcons.trash2,
                      label: l10n.removeFromHistory,
                      onTap: () {
                        Navigator.pop(context);
                        onRemoveFromHistory!();
                      },
                    ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _playEpisode(
    PlayVideoIdUseCase useCase,
    PlayerNotifier player,
    ActionFeedbackNotifier feedback,
    AppLocalizations l10n,
  ) async {
    try {
      final url = await useCase.resolveUrl(videoId);
      final track = QueueTrack(
        videoId: videoId,
        url: url,
        isVideo: false,
        contentType: 'episode',
        podcastBrowseId: podcastBrowseId,
        title: name,
        artist: podcastName,
        artUri: thumbnailUrl != null ? Uri.tryParse(thumbnailUrl!) : null,
      );
      await player.playNow([track.toFreshMediaItem()]);
    } catch (e) {
      debugPrint('Failed to play: $e');
      feedback.report(l10n.failedToPlay, kind: FeedbackKind.error);
    }
  }
}

class LikeEpisodeActionTile extends ConsumerWidget {
  final String videoId;
  final String name;
  final String? podcastName;
  final String? podcastBrowseId;
  final String? thumbnailUrl;
  final String? date;

  const LikeEpisodeActionTile({
    super.key,
    required this.videoId,
    required this.name,
    this.podcastName,
    this.podcastBrowseId,
    this.thumbnailUrl,
    this.date,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isTv = ref.watch(isAndroidTvProvider);
    final likedAsync = ref.watch(likedEpisodeProvider(videoId));
    return likedAsync.when(
      loading: () => isTv
          ? TvContextMenuTile(
              icon: LucideIcons.bookmark,
              label: AppLocalizations.of(context)!.like,
              enabled: false,
            )
          : ListTile(
              leading: const Icon(LucideIcons.bookmark),
              title: Text(AppLocalizations.of(context)!.like),
              enabled: false,
              dense: true,
            ),
      error: (e, _) => const SizedBox.shrink(),
      data: (liked) {
        final isSaved = liked != null;
        final icon = isSaved
            ? DetailAffinityButton.bookmarkActive
            : DetailAffinityButton.bookmarkIdle;
        final color = DetailAffinityButton.glyphColor(
          Theme.of(context).colorScheme,
          isActive: isSaved,
          activeColor: DetailAffinityButton.brandColor(
            Theme.of(context).colorScheme,
          ),
        );
        final label = isSaved
            ? AppLocalizations.of(context)!.unlike
            : AppLocalizations.of(context)!.like;
        void toggle() {
          if (isSaved) {
            ref
                .read(libraryNotifierProvider.notifier)
                .deleteLikedEpisode(videoId);
          } else {
            ref
                .read(libraryNotifierProvider.notifier)
                .toggleLikedEpisode(
                  LikedEpisodeModel(
                    videoId: videoId,
                    name: name,
                    podcastName: podcastName,
                    podcastBrowseId: podcastBrowseId,
                    thumbnailUrl: thumbnailUrl,
                    date: date,
                    addedAt: DateTime.now(),
                  ),
                );
          }
        }

        if (isTv) {
          return TvContextMenuTile(
            icon: icon,
            iconColor: color,
            label: label,
            onTap: toggle,
          );
        }
        return ListTile(
          leading: Icon(icon, color: color),
          title: Text(label),
          onTap: toggle,
          dense: true,
        );
      },
    );
  }
}

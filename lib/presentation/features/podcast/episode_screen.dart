import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/android_tv_provider.dart';
import '../tv/screens/entity/tv_episode_screen.dart';

import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/layout_breakpoints.dart';
import '../../../core/link/sonora_link.dart';
import '../../../domain/models/library_models.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/action_feedback_provider.dart';
import '../../providers/library_notifier.dart';
import '../../providers/player_provider.dart';
import '../../shared/widgets/detail_affinity_button.dart';
import '../../shared/widgets/entity_state_scaffold.dart';
import '../../shared/widgets/error_retry_widget.dart';
import '../../shared/widgets/detail_actions_bar.dart';
import '../../shared/widgets/entity_banner_header.dart';
import '../../shared/widgets/header_credit_line.dart';
import '../../shared/widgets/entity_wide_body.dart';
import '../../shared/widgets/expandable_text.dart';
import '../../shared/widgets/entity_shimmer.dart';
import 'providers/episode_provider.dart';

class EpisodeScreen extends ConsumerWidget {
  final String videoId;

  const EpisodeScreen({super.key, required this.videoId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(isAndroidTvProvider)) {
      return TvEpisodeScreen(videoId: videoId);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = MediaQuery.sizeOf(context);
        if (isCompactShell(size)) {
          return _EpisodeMobileLayout(
            videoId: videoId,
            contentWidth: constraints.maxWidth,
          );
        } else if (size.width < kExpandedBreakpoint) {
          return _EpisodeTabletLayout(
            videoId: videoId,
            contentWidth: constraints.maxWidth,
          );
        } else {
          return _EpisodeWideLayout(
            videoId: videoId,
            contentWidth: constraints.maxWidth,
          );
        }
      },
    );
  }
}

class _EpisodeMobileLayout extends ConsumerWidget {
  final String videoId;
  final double contentWidth;

  const _EpisodeMobileLayout({
    required this.videoId,
    required this.contentWidth,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final episodeAsync = ref.watch(episodeProvider(videoId));

    return episodeAsync.when(
      loading: () => EntityStateScaffold(
        body: EntityShimmer(
          kind: EntityShimmerKind.episode,
          contentWidth: contentWidth,
        ),
      ),
      error: (e, _) => EntityStateScaffold(
        body: ErrorRetryWidget(
          message: AppLocalizations.of(context)!.failedToLoadEpisode,
          onRetry: () => ref.invalidate(episodeProvider(videoId)),
        ),
      ),
      data: (episode) =>
          _EpisodeContent(episode: episode, contentWidth: contentWidth),
    );
  }
}

class _EpisodeTabletLayout extends ConsumerWidget {
  final String videoId;
  final double contentWidth;

  const _EpisodeTabletLayout({
    required this.videoId,
    required this.contentWidth,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final episodeAsync = ref.watch(episodeProvider(videoId));

    return episodeAsync.when(
      loading: () => EntityStateScaffold(
        body: EntityShimmer(
          kind: EntityShimmerKind.episode,
          contentWidth: contentWidth,
        ),
      ),
      error: (e, _) => EntityStateScaffold(
        body: ErrorRetryWidget(
          message: AppLocalizations.of(context)!.failedToLoadEpisode,
          onRetry: () => ref.invalidate(episodeProvider(videoId)),
        ),
      ),
      data: (episode) => _EpisodeContent(
        episode: episode,
        isTablet: true,
        contentWidth: contentWidth,
      ),
    );
  }
}

class _EpisodeWideLayout extends ConsumerWidget {
  final String videoId;
  final double contentWidth;

  const _EpisodeWideLayout({required this.videoId, required this.contentWidth});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final episodeAsync = ref.watch(episodeProvider(videoId));

    return episodeAsync.when(
      loading: () => EntityStateScaffold(
        body: EntityShimmer(
          kind: EntityShimmerKind.episode,
          contentWidth: contentWidth,
        ),
      ),
      error: (e, _) => EntityStateScaffold(
        body: ErrorRetryWidget(
          message: AppLocalizations.of(context)!.failedToLoadEpisode,
          onRetry: () => ref.invalidate(episodeProvider(videoId)),
        ),
      ),
      data: (episode) => _EpisodeContent(
        episode: episode,
        isWide: true,
        contentWidth: contentWidth,
      ),
    );
  }
}

class _EpisodeContent extends ConsumerStatefulWidget {
  final EpisodeFull episode;
  final bool isTablet;
  final bool isWide;
  final double contentWidth;

  const _EpisodeContent({
    required this.episode,
    required this.contentWidth,
    this.isTablet = false,
    this.isWide = false,
  });

  @override
  ConsumerState<_EpisodeContent> createState() => _EpisodeContentState();
}

class _EpisodeContentState extends ConsumerState<_EpisodeContent> {
  late final ScrollController _scrollController;
  double _scrollProgress = 0.0;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final double delta = EntityDetailHeader.collapseDistance(
      wide: widget.isWide,
      compact: !widget.isTablet && !widget.isWide,
    );
    final double progress = (_scrollController.offset / delta).clamp(0.0, 1.0);
    if (progress != _scrollProgress) {
      setState(() {
        _scrollProgress = progress;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTabletOrWide = widget.isTablet || widget.isWide;
    final thumbnailUrl = widget.episode.thumbnails.isNotEmpty
        ? widget.episode.thumbnails.last.url
        : null;

    return Scaffold(
      body: CustomScrollView(
        controller: _scrollController,
        slivers: [
          EntitySliverAppBar(
            scrollProgress: _scrollProgress,
            collapsedTitle: Text(
              widget.episode.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SliverPadding(
            padding: entityBodyPadding(
              widget.contentWidth,
              top: isTabletOrWide ? 8 : 4,
              bottomInset: MediaQuery.paddingOf(context).bottom,
              shellShortestSide: MediaQuery.sizeOf(context).shortestSide,
            ),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildEpisodeHeader(context, thumbnailUrl),
                  const SizedBox(height: 16),
                  EntityWideBody(
                    list:
                        widget.episode.description != null &&
                            widget.episode.description!.isNotEmpty
                        ? ExpandableText(text: widget.episode.description!)
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEpisodeHeader(BuildContext context, String? thumbnailUrl) {
    final isTabletOrWide = widget.isTablet || widget.isWide;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final textAlign = isTabletOrWide ? TextAlign.start : TextAlign.center;

    return EntityDetailHeader(
      eyebrow: l10n.entityKindEpisode,
      title: widget.episode.name,
      isTablet: widget.isTablet,
      isWide: widget.isWide,
      meta: Column(
        crossAxisAlignment: isTabletOrWide
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          if (widget.episode.podcastName != null &&
              widget.episode.podcastName!.isNotEmpty) ...[
            HeaderCreditLine(
              credits: [
                CreditSpan(
                  widget.episode.podcastName!,
                  route:
                      widget.episode.podcastId != null &&
                          widget.episode.podcastId!.isNotEmpty
                      ? '/podcast/${widget.episode.podcastId}'
                      : null,
                ),
              ],
              style:
                  (isTabletOrWide
                          ? theme.textTheme.titleMedium
                          : theme.textTheme.bodyMedium)
                      ?.copyWith(
                        fontWeight: isTabletOrWide ? FontWeight.w600 : null,
                        color: scheme.onSurface,
                      ),
              textAlign: textAlign,
            ),
            SizedBox(height: isTabletOrWide ? 6 : 4),
          ],
          if (widget.episode.date != null)
            Text(
              widget.episode.date!,
              style:
                  (isTabletOrWide
                          ? theme.textTheme.bodyMedium
                          : theme.textTheme.bodySmall)
                      ?.copyWith(color: scheme.onSurfaceVariant),
              textAlign: textAlign,
            ),
        ],
      ),
      imageUrl: thumbnailUrl,
      placeholderIcon: LucideIcons.headphones,
      actions: _EpisodeActions(episode: widget.episode),
    );
  }
}

class _EpisodeActions extends ConsumerWidget {
  final EpisodeFull episode;

  const _EpisodeActions({required this.episode});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final podcastId = episode.podcastId;
    final hasPodcast = podcastId != null && podcastId.isNotEmpty;

    return DetailActionsBar(
      onPlay: () => _play(context, ref, episode),
      playLabel: l10n.playNow,
      onShuffle: null,
      secondary: [
        DetailAction(
          id: DetailActionId.save,
          icon: LucideIcons.bookmark,
          label: l10n.saveEpisode,
          tooltip: l10n.saveEpisode,
          buildControl: (context, compact) =>
              _SaveEpisodeButton(episode: episode, iconOnly: compact),
        ),
        if (hasPodcast)
          DetailAction(
            id: 'goToPodcast',
            icon: LucideIcons.micVocal,
            label: l10n.goToPodcast,
            tooltip: l10n.goToPodcast,
            onPressed: () => context.push('/podcast/$podcastId'),
          ),
        DetailAction(
          id: DetailActionId.share,
          icon: LucideIcons.share2,
          label: l10n.share,
          tooltip: l10n.share,
          onPressed: () => _share(context, ref, episode),
        ),
      ],
    );
  }

  Future<void> _share(
    BuildContext context,
    WidgetRef ref,
    EpisodeFull episode,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final result = await shareSonoraLink(
      SonoraLink(kind: SonoraLinkKind.episode, id: episode.videoId),
      title: episode.name,
      subtitle: episode.podcastName,
    );
    if (result == SonoraShareResult.copied && context.mounted) {
      ref.read(actionFeedbackProvider.notifier).report(l10n.linkCopied);
    }
  }

  Future<void> _play(
    BuildContext context,
    WidgetRef ref,
    EpisodeFull episode,
  ) async {
    ref
        .read(actionFeedbackProvider.notifier)
        .report(AppLocalizations.of(context)!.playingPlaylist(episode.name));
    final player = ref.read(playerStateProvider.notifier);
    final podcastEpisode = PodcastEpisode(
      videoId: episode.videoId,
      browseId: episode.browseId,
      name: episode.name,
      description: episode.description,
      duration: episode.duration,
      date: episode.date,
      thumbnails: episode.thumbnails,
    );
    try {
      await player.playPodcast(
        [podcastEpisode],
        podcastBrowseId: episode.podcastId ?? episode.browseId,
        podcastName: episode.podcastName,
        authorName: episode.podcastName,
      );
    } catch (e) {
      debugPrint('Failed to play episode: $e');
      if (context.mounted) {
        ref
            .read(actionFeedbackProvider.notifier)
            .report(
              AppLocalizations.of(context)!.failedToPlay,
              kind: FeedbackKind.error,
            );
      }
    }
  }
}

class _SaveEpisodeButton extends ConsumerWidget {
  final EpisodeFull episode;
  final bool iconOnly;

  const _SaveEpisodeButton({required this.episode, this.iconOnly = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final likedAsync = ref.watch(likedEpisodeProvider(episode.videoId));

    return likedAsync.when(
      loading: () => DetailAffinityButton(
        iconOnly: iconOnly,
        isActive: false,
        enabled: false,
        idleIcon: DetailAffinityButton.bookmarkIdle,
        activeIcon: DetailAffinityButton.bookmarkActive,
        idleLabel: l10n.saveEpisode,
        activeLabel: l10n.unsaveEpisode,
        activeColor: DetailAffinityButton.brandColor(scheme),
        onPressed: null,
      ),
      error: (e, _) => const SizedBox.shrink(),
      data: (liked) {
        final isSaved = liked != null;
        return DetailAffinityButton(
          iconOnly: iconOnly,
          isActive: isSaved,
          idleIcon: DetailAffinityButton.bookmarkIdle,
          activeIcon: DetailAffinityButton.bookmarkActive,
          idleLabel: l10n.saveEpisode,
          activeLabel: l10n.unsaveEpisode,
          activeColor: DetailAffinityButton.brandColor(scheme),
          tooltip: isSaved ? l10n.unsaveEpisode : l10n.saveEpisode,
          onPressed: () => _toggle(ref),
        );
      },
    );
  }

  Future<void> _toggle(WidgetRef ref) async {
    final notifier = ref.read(libraryNotifierProvider.notifier);
    await notifier.toggleLikedEpisode(
      LikedEpisodeModel(
        videoId: episode.videoId,
        browseId: episode.browseId,
        name: episode.name,
        podcastName: episode.podcastName,
        podcastBrowseId: episode.podcastId,
        thumbnailUrl: episode.thumbnails.isNotEmpty
            ? episode.thumbnails.last.url
            : null,
        durationSec: Parser.parseDuration(episode.duration),
        date: episode.date,
        addedAt: DateTime.now(),
      ),
    );
  }
}

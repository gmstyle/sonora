import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/android_tv_provider.dart';
import '../tv/screens/entity/tv_playlist_screen.dart';

import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/layout_breakpoints.dart';
import '../../../domain/models/library_models.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/action_feedback_provider.dart';
import '../../providers/connectivity_provider.dart';
import '../../providers/library_notifier.dart';
import '../../providers/play_playlist_use_case_provider.dart';
import '../../providers/player_provider.dart';
import '../../providers/start_radio_use_case_provider.dart';
import '../../providers/youtube_account_provider.dart';
import '../../shared/widgets/ytm_detail_action_button.dart';
import '../../shared/widgets/playlist_suggestions_section.dart';
import '../../shared/widgets/entity_state_scaffold.dart';
import '../../shared/widgets/error_retry_widget.dart';
import '../../shared/widgets/entity_shimmer.dart';
import '../../shared/widgets/shimmer_loading.dart';
import '../../shared/widgets/song_tile.dart';
import '../../shared/widgets/context_menu_sheet.dart';
import '../../shared/widgets/entity_wide_body.dart';
import '../../shared/widgets/expandable_text.dart';
import '../../shared/widgets/explicit_badge.dart';
import '../../shared/widgets/detail_actions_bar.dart';
import '../../shared/widgets/entity_banner_header.dart';
import '../../shared/widgets/header_credit_line.dart';
import '../../shared/widgets/detail_affinity_button.dart';
import 'providers/playlist_provider.dart';
import '../../../core/utils/artists_utils.dart';
import '../../../core/utils/playable_tracks.dart';
import '../../../core/utils/ytm_ids.dart';

class PlaylistScreen extends ConsumerWidget {
  final String playlistId;
  final String? heroTag;

  const PlaylistScreen({super.key, required this.playlistId, this.heroTag});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(isAndroidTvProvider)) {
      return TvPlaylistScreen(playlistId: playlistId);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = MediaQuery.sizeOf(context);
        if (isCompactShell(size)) {
          return _PlaylistMobileLayout(
            playlistId: playlistId,
            heroTag: heroTag,
            contentWidth: constraints.maxWidth,
          );
        } else if (size.width < kExpandedBreakpoint) {
          return _PlaylistTabletLayout(
            playlistId: playlistId,
            heroTag: heroTag,
            contentWidth: constraints.maxWidth,
          );
        } else {
          return _PlaylistWideLayout(
            playlistId: playlistId,
            heroTag: heroTag,
            contentWidth: constraints.maxWidth,
          );
        }
      },
    );
  }
}

class _PlaylistMobileLayout extends ConsumerWidget {
  final String playlistId;
  final String? heroTag;
  final double contentWidth;

  const _PlaylistMobileLayout({
    required this.playlistId,
    required this.contentWidth,
    this.heroTag,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metaAsync = ref.watch(playlistProvider(playlistId));
    final videosAsync = ref.watch(playlistVideosProvider(playlistId));

    return metaAsync.when(
      loading: () => EntityStateScaffold(
        body: EntityShimmer(
          kind: EntityShimmerKind.tracks,
          contentWidth: contentWidth,
        ),
      ),
      error: (e, _) => EntityStateScaffold(
        body: ErrorRetryWidget(
          message: AppLocalizations.of(context)!.failedToLoadPlaylist,
          onRetry: () {
            ref.invalidate(playlistProvider(playlistId));
            ref.invalidate(playlistVideosProvider(playlistId));
          },
        ),
      ),
      data: (playlist) => _PlaylistContent(
        playlist: playlist,
        videosAsync: videosAsync,
        heroTag: heroTag,
        contentWidth: contentWidth,
      ),
    );
  }
}

class _PlaylistTabletLayout extends ConsumerWidget {
  final String playlistId;
  final String? heroTag;
  final double contentWidth;

  const _PlaylistTabletLayout({
    required this.playlistId,
    required this.contentWidth,
    this.heroTag,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metaAsync = ref.watch(playlistProvider(playlistId));
    final videosAsync = ref.watch(playlistVideosProvider(playlistId));

    return metaAsync.when(
      loading: () => EntityStateScaffold(
        body: EntityShimmer(
          kind: EntityShimmerKind.tracks,
          contentWidth: contentWidth,
        ),
      ),
      error: (e, _) => EntityStateScaffold(
        body: ErrorRetryWidget(
          message: AppLocalizations.of(context)!.failedToLoadPlaylist,
          onRetry: () {
            ref.invalidate(playlistProvider(playlistId));
            ref.invalidate(playlistVideosProvider(playlistId));
          },
        ),
      ),
      data: (playlist) => _PlaylistContent(
        playlist: playlist,
        videosAsync: videosAsync,
        isTablet: true,
        heroTag: heroTag,
        contentWidth: contentWidth,
      ),
    );
  }
}

class _PlaylistWideLayout extends ConsumerWidget {
  final String playlistId;
  final String? heroTag;
  final double contentWidth;

  const _PlaylistWideLayout({
    required this.playlistId,
    required this.contentWidth,
    this.heroTag,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metaAsync = ref.watch(playlistProvider(playlistId));
    final videosAsync = ref.watch(playlistVideosProvider(playlistId));

    return metaAsync.when(
      loading: () => EntityStateScaffold(
        body: EntityShimmer(
          kind: EntityShimmerKind.tracks,
          contentWidth: contentWidth,
        ),
      ),
      error: (e, _) => EntityStateScaffold(
        body: ErrorRetryWidget(
          message: AppLocalizations.of(context)!.failedToLoadPlaylist,
          onRetry: () {
            ref.invalidate(playlistProvider(playlistId));
            ref.invalidate(playlistVideosProvider(playlistId));
          },
        ),
      ),
      data: (playlist) => _PlaylistContent(
        playlist: playlist,
        videosAsync: videosAsync,
        isWide: true,
        heroTag: heroTag,
        contentWidth: contentWidth,
      ),
    );
  }
}

class _PlaylistContent extends ConsumerStatefulWidget {
  final PlaylistFull playlist;
  final AsyncValue<List<VideoDetailed>> videosAsync;
  final bool isTablet;
  final bool isWide;
  final double contentWidth;
  final String? heroTag;

  const _PlaylistContent({
    required this.playlist,
    required this.videosAsync,
    required this.contentWidth,
    this.isTablet = false,
    this.isWide = false,
    this.heroTag,
  });

  @override
  ConsumerState<_PlaylistContent> createState() => _PlaylistContentState();
}

class _PlaylistContentState extends ConsumerState<_PlaylistContent> {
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
    final tag = widget.heroTag ?? 'playlist_art_${widget.playlist.playlistId}';
    final thumbnailUrl = widget.playlist.thumbnails.isNotEmpty
        ? widget.playlist.thumbnails.last.url
        : null;

    return Scaffold(
      body: CustomScrollView(
        controller: _scrollController,
        slivers: [
          EntitySliverAppBar(
            scrollProgress: _scrollProgress,
            collapsedTitle: Text.rich(
              TextSpan(
                children: [
                  if (widget.playlist.isExplicit)
                    const WidgetSpan(
                      child: Padding(
                        padding: EdgeInsets.only(right: 6.0),
                        child: ExplicitBadge(),
                      ),
                      alignment: PlaceholderAlignment.middle,
                    ),
                  TextSpan(text: widget.playlist.name),
                ],
              ),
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
                  _buildPlaylistHeader(context, thumbnailUrl, tag),
                  const SizedBox(height: 16),
                  EntityWideBody(
                    about:
                        widget.playlist.description != null &&
                            widget.playlist.description!.isNotEmpty
                        ? ExpandableText(text: widget.playlist.description!)
                        : null,
                    list: widget.videosAsync.when(
                      loading: () => _videoShimmerList(),
                      error: (e, _) => ErrorRetryWidget(
                        message: AppLocalizations.of(context)!
                            .failedToLoadVideos,
                        onRetry: () => ref.invalidate(
                          playlistVideosProvider(widget.playlist.playlistId),
                        ),
                      ),
                      data: (videos) {
                        final isEditable =
                            widget.playlist.isEditable &&
                            !isYtmSystemPlaylistId(widget.playlist.playlistId);
                        final showSuggestions =
                            isEditable &&
                            ref.watch(youtubeAccountProvider).signedIn &&
                            !ref.watch(isOfflineProvider);
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _VideoTracklist(
                              videos: videos,
                              playlistId: widget.playlist.playlistId,
                              isEditable: isEditable,
                            ),
                            if (showSuggestions)
                              PlaylistSuggestionsSection.ytm(
                                playlistId: widget.playlist.playlistId,
                                playlistName: widget.playlist.name,
                                initialContinuation:
                                    widget.playlist.suggestionsContinuation,
                                existingVideoIds: {
                                  for (final v in videos) v.videoId,
                                },
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaylistHeader(
    BuildContext context,
    String? thumbnailUrl,
    String tag,
  ) {
    final isTabletOrWide = widget.isTablet || widget.isWide;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final textAlign = isTabletOrWide ? TextAlign.start : TextAlign.center;

    return EntityDetailHeader(
      eyebrow: l10n.entityKindPlaylist,
      title: widget.playlist.name,
      explicit: widget.playlist.isExplicit,
      isTablet: widget.isTablet,
      isWide: widget.isWide,
      meta: Column(
        crossAxisAlignment: isTabletOrWide
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          HeaderCreditLine(
            credits: artistCreditSpans(widget.playlist.artists),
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
          Text(
            l10n.videoCount(widget.playlist.videoCount),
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
      heroTag: tag,
      placeholderIcon: LucideIcons.listVideo,
      actions: _PlaylistActions(
        playlist: widget.playlist,
        videosAsync: widget.videosAsync,
      ),
    );
  }
}

class _PlaylistActions extends ConsumerWidget {
  final PlaylistFull playlist;
  final AsyncValue<List<VideoDetailed>> videosAsync;

  const _PlaylistActions({required this.playlist, required this.videosAsync});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final videos = videosAsync.asData?.value;
    final hasVideos = videos != null && playableVideos(videos).isNotEmpty;

    final secondary = rankDetailActions([
      DetailAction(
        id: DetailActionId.queue,
        icon: LucideIcons.listMusic,
        label: l10n.addToQueue,
        tooltip: l10n.addToQueue,
        onPressed: hasVideos ? () => _addToQueue(context, ref, videos) : null,
      ),
      DetailAction(
        id: DetailActionId.save,
        icon: Icons.favorite_border,
        label: l10n.like,
        tooltip: l10n.like,
        buildControl: (context, compact) => _LikePlaylistButton(
          playlist: playlist,
          videosAsync: videosAsync,
          iconOnly: compact,
        ),
      ),
    ]);

    final isEditable =
        playlist.isEditable && !isYtmSystemPlaylistId(playlist.playlistId);

    return DetailActionsBar(
      secondary: secondary,
      onPlay: hasVideos ? () => _playSequential(context, ref, videos) : null,
      playLabel: l10n.playAll,
      onShuffle: hasVideos ? () => _shufflePlay(context, ref, videos) : null,
      shuffleLabel: l10n.shufflePlay,
      ytmControl: ref.watch(youtubeAccountProvider).signedIn
          ? YtmDetailActionButton.playlist(
              playlistId: playlist.playlistId,
              name: playlist.name,
              initialSaved: playlist.isSaved,
              isEditable: isEditable,
            )
          : null,
      alwaysShowOverflow: true,
      onOverflow: () {
        ContextMenuSheet.showForPlaylist(
          context,
          playlistId: playlist.playlistId,
          name: playlist.name,
          artist: displayArtists(playlist.artists),
          thumbnailUrl: playlist.thumbnails.isNotEmpty
              ? playlist.thumbnails.last.url
              : null,
          omitActionIds: {
            DetailActionId.play,
            DetailActionId.shuffle,
            DetailActionId.queue,
            DetailActionId.save,
          },
          initialYtmSaved: playlist.isSaved,
          isYtmEditable: isEditable,
        );
      },
    );
  }

  Future<void> _addToQueue(
    BuildContext context,
    WidgetRef ref,
    List<VideoDetailed> videos,
  ) async {
    final player = ref.read(playerStateProvider.notifier);
    final useCase = ref.read(playPlaylistUseCaseProvider);
    try {
      // playIndex: -1 → nessuna risoluzione URL (nessun item viene riprodotto subito)
      final items = await useCase.execute(videos, playIndex: -1);
      if (items.isNotEmpty) await player.addAllToQueue(items);
      if (context.mounted) {
        ref
            .read(actionFeedbackProvider.notifier)
            .report(AppLocalizations.of(context)!.addedToQueue(items.length));
      }
    } catch (e) {
      debugPrint('Failed to add playlist to queue: $e');
      if (context.mounted) {
        ref
            .read(actionFeedbackProvider.notifier)
            .report(
              AppLocalizations.of(context)!.failedToAddToQueue,
              kind: FeedbackKind.error,
            );
      }
    }
  }

  Future<void> _playSequential(
    BuildContext context,
    WidgetRef ref,
    List<VideoDetailed> videos,
  ) async {
    ref
        .read(actionFeedbackProvider.notifier)
        .report(AppLocalizations.of(context)!.playingPlaylist(playlist.name));
    final player = ref.read(playerStateProvider.notifier);
    try {
      await player.playPlaylist(videos, startIndex: 0);
    } catch (e) {
      debugPrint('Failed to play playlist: $e');
      if (context.mounted) {
        ref
            .read(actionFeedbackProvider.notifier)
            .report(
              AppLocalizations.of(context)!.failedToPlayPlaylist,
              kind: FeedbackKind.error,
            );
      }
    }
  }

  Future<void> _shufflePlay(
    BuildContext context,
    WidgetRef ref,
    List<VideoDetailed> videos,
  ) async {
    ref
        .read(actionFeedbackProvider.notifier)
        .report(AppLocalizations.of(context)!.shufflingPlaylist(playlist.name));
    final player = ref.read(playerStateProvider.notifier);
    final useCase = ref.read(startRadioUseCaseProvider);

    try {
      // Prefer YouTube's native shuffle watch playlist when available.
      var playlistId = playlist.playlistId;
      if (playlistId.startsWith('VL')) {
        playlistId = playlistId.substring(2);
      }
      final result = await useCase.execute(
        videos.isNotEmpty ? videos.first.videoId : '',
        playlistId: playlistId,
        radio: false,
        shuffle: true,
      );
      await player.playNow([result.firstItem]);
      if (result.remaining.isNotEmpty) {
        player.addAllToQueue(useCase.toPendingItems(result.remaining));
      }
    } catch (_) {
      final shuffled = List<VideoDetailed>.from(videos)..shuffle();
      try {
        await player.playPlaylist(shuffled, startIndex: 0);
      } catch (e) {
        debugPrint('Failed to shuffle play playlist: $e');
        if (context.mounted) {
          ref
              .read(actionFeedbackProvider.notifier)
              .report(
                AppLocalizations.of(context)!.failedToPlayPlaylist,
                kind: FeedbackKind.error,
              );
        }
      }
    }
  }
}

class _LikePlaylistButton extends ConsumerWidget {
  final PlaylistFull playlist;
  final AsyncValue<List<VideoDetailed>> videosAsync;
  final bool iconOnly;

  const _LikePlaylistButton({
    required this.playlist,
    required this.videosAsync,
    this.iconOnly = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final likedAsync = ref.watch(likedPlaylistProvider(playlist.playlistId));
    return likedAsync.when(
      loading: () => DetailAffinityButton(
        iconOnly: iconOnly,
        isActive: false,
        enabled: false,
        idleIcon: DetailAffinityButton.likeIdle,
        activeIcon: DetailAffinityButton.likeActive,
        idleLabel: l10n.like,
        activeLabel: l10n.liked,
        activeColor: DetailAffinityButton.likeColor(
          Theme.of(context).colorScheme,
        ),
        onPressed: null,
      ),
      error: (e, _) => const SizedBox.shrink(),
      data: (liked) {
        final isLiked = liked != null;
        return DetailAffinityButton(
          iconOnly: iconOnly,
          isActive: isLiked,
          idleIcon: DetailAffinityButton.likeIdle,
          activeIcon: DetailAffinityButton.likeActive,
          idleLabel: l10n.like,
          activeLabel: l10n.liked,
          activeColor: DetailAffinityButton.likeColor(
            Theme.of(context).colorScheme,
          ),
          onPressed: () async {
            await ref
                .read(libraryNotifierProvider.notifier)
                .toggleLikedPlaylist(
                  LikedPlaylistModel(
                    playlistId: playlist.playlistId,
                    name: playlist.name,
                    thumbnailUrl: playlist.thumbnails.isNotEmpty
                        ? playlist.thumbnails.last.url
                        : null,
                    videoCount: playlist.videoCount,
                    addedAt: DateTime.now(),
                  ),
                );
          },
        );
      },
    );
  }
}

class _VideoTracklist extends ConsumerWidget {
  final List<VideoDetailed> videos;
  final String playlistId;
  final bool isEditable;

  const _VideoTracklist({
    required this.videos,
    required this.playlistId,
    required this.isEditable,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (videos.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: Text(
            AppLocalizations.of(context)!.playlistEmpty,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }
    return Column(
      children: [
        for (int i = 0; i < videos.length; i++)
          SongTile(
            videoId: videos[i].videoId,
            title: videos[i].name,
            artist: displayArtists(videos[i].artists),
            artists: videos[i].artists,
            artistId: primaryArtistId(videos[i].artists),
            thumbnailUrl: videos[i].thumbnails.isNotEmpty
                ? videos[i].thumbnails.last.url
                : null,
            duration: videos[i].duration,
            isVideo: videos[i].type == 'VIDEO',
            isExplicit: videos[i].isExplicit,
            isPlayable: videos[i].isPlayable,
            ytmPlaylistId: isEditable ? playlistId : null,
            ytmSetVideoId: isEditable ? videos[i].setVideoId : null,
            showMenuButton: isEditable,
            onTap: () => _playFromIndex(context, ref, i),
          ),
      ],
    );
  }

  Future<void> _playFromIndex(
    BuildContext context,
    WidgetRef ref,
    int startIndex,
  ) async {
    final track = videos[startIndex];
    if (!track.isPlayable) {
      if (context.mounted) {
        ref
            .read(actionFeedbackProvider.notifier)
            .report(
              AppLocalizations.of(context)!.trackUnplayable(track.name),
              kind: FeedbackKind.error,
            );
      }
      return;
    }
    final player = ref.read(playerStateProvider.notifier);
    try {
      await player.playPlaylist(videos, startIndex: startIndex);
    } catch (e) {
      debugPrint('Failed to play playlist track: $e');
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

Widget _videoShimmerList() => Column(
  children: List.generate(
    6,
    (_) => const Padding(
      padding: EdgeInsets.only(bottom: 4),
      child: ShimmerLoading(variant: ShimmerVariant.tile),
    ),
  ),
);

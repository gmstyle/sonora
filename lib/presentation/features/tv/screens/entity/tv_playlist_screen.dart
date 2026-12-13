import 'dart:async';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../core/utils/artists_utils.dart';
import '../../../../../core/utils/playable_tracks.dart';
import '../../../../../core/utils/ytm_ids.dart';
import '../../../../../domain/models/library_models.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../../providers/action_feedback_provider.dart';
import '../../../../providers/connectivity_provider.dart';
import '../../../../providers/library_notifier.dart';
import '../../../../providers/play_playlist_use_case_provider.dart';
import '../../../../providers/player_provider.dart';
import '../../../../providers/playlist_suggestions_provider.dart';
import '../../../../providers/youtube_account_provider.dart';
import '../../../../shared/widgets/context_menu_sheet.dart';
import '../../../../shared/widgets/detail_actions_bar.dart';
import '../../../../shared/widgets/error_retry_widget.dart';
import '../../../../shared/widgets/thumbnail_widget.dart';
import '../../../playlist/providers/playlist_provider.dart';
import '../../tv_metrics.dart';
import '../../widgets/tv_entity_side_column.dart';
import '../../widgets/tv_entity_format.dart';
import '../../widgets/tv_focusable.dart';
import '../../widgets/tv_shimmer.dart';
import '../../widgets/tv_track_row.dart';

class TvPlaylistScreen extends ConsumerWidget {
  final String playlistId;

  const TvPlaylistScreen({super.key, required this.playlistId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(playlistProvider(playlistId));
    final videosAsync = ref.watch(playlistVideosProvider(playlistId));
    final l10n = AppLocalizations.of(context)!;

    return async.when(
      loading: () => const TvEntityShimmer(),
      error: (e, _) => Scaffold(
        body: ErrorRetryWidget(
          message: l10n.failedToLoadPlaylist,
          onRetry: () {
            ref.invalidate(playlistProvider(playlistId));
            ref.invalidate(playlistVideosProvider(playlistId));
          },
        ),
      ),
      data: (playlist) => videosAsync.when(
        loading: () => const TvEntityShimmer(),
        error: (e, _) => Scaffold(
          body: ErrorRetryWidget(
            message: l10n.failedToLoadPlaylist,
            onRetry: () => ref.invalidate(playlistVideosProvider(playlistId)),
          ),
        ),
        data: (videos) => _TvPlaylistBody(playlist: playlist, videos: videos),
      ),
    );
  }
}

class _TvPlaylistBody extends ConsumerStatefulWidget {
  final PlaylistFull playlist;
  final List<VideoDetailed> videos;

  const _TvPlaylistBody({required this.playlist, required this.videos});

  @override
  ConsumerState<_TvPlaylistBody> createState() => _TvPlaylistBodyState();
}

class _TvPlaylistBodyState extends ConsumerState<_TvPlaylistBody> {
  final FocusNode _playAllFocus = FocusNode(debugLabel: 'tvPlaylistPlayAll');

  @override
  void dispose() {
    _playAllFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final playlist = widget.playlist;
    final videos = widget.videos;
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final offline = ref.watch(isOfflineProvider);
    final liked = ref
        .watch(likedPlaylistProvider(playlist.playlistId))
        .asData
        ?.value;
    final playingVideoId = ref.watch(
      playerStateProvider.select((s) => s.currentSong?.id),
    );
    final playable = playableVideos(videos);
    final isEditable =
        playlist.isEditable && !isYtmSystemPlaylistId(playlist.playlistId);
    final showSuggestions =
        isEditable && ref.watch(youtubeAccountProvider).signedIn && !offline;
    final art = playlist.thumbnails.isNotEmpty
        ? playlist.thumbnails.last.url
        : null;
    final trackCount = playlist.videoCount > 0
        ? playlist.videoCount
        : videos.length;
    final curator = displayArtists(playlist.artists);
    final metaParts = <String>[
      l10n.entityKindPlaylist,
      if (curator.isNotEmpty) curator,
      l10n.catalogSongCount(trackCount),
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
              // Left Column (Split 40%): Centered Artwork, Meta & Action Stack
              TvEntitySideColumn(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TvFocusable(
                      onSelect: () => context.pop(),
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
                      imageUrl: art,
                      size: 164,
                      shape: ThumbnailShape.rounded,
                      borderRadius: 16,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (playlist.isExplicit) ...[
                        const TvExplicitBadge(),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        child: Text(
                          playlist.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: TvColors.textPrimary,
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    metaParts.join(' • '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: TvColors.textSecondary,
                    ),
                  ),
                  if (playlist.description != null &&
                      playlist.description!.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      playlist.description!.trim(),
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: TvColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],

                  const SizedBox(height: 14),

                  SizedBox(
                    width: 224,
                    child: Column(
                      children: [
                        TvFocusable(
                          focusNode: _playAllFocus,
                          autofocus: true,
                          onSelect: playable.isEmpty
                              ? null
                              : () => ref
                                    .read(playerStateProvider.notifier)
                                    .playPlaylist(playable, startIndex: 0),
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
                        TvFocusable(
                          onSelect: playable.isEmpty
                              ? null
                              : () {
                                  final shuffled = List<VideoDetailed>.from(
                                    playable,
                                  )..shuffle();
                                  ref
                                      .read(playerStateProvider.notifier)
                                      .playPlaylist(shuffled, startIndex: 0);
                                },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: TvColors.border),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  LucideIcons.shuffle,
                                  size: 15,
                                  color: TvColors.textPrimary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  l10n.shufflePlay,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: TvColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TvFocusable(
                                onSelect: () {
                                  ref
                                      .read(libraryNotifierProvider.notifier)
                                      .toggleLikedPlaylist(
                                        LikedPlaylistModel(
                                          playlistId: playlist.playlistId,
                                          name: playlist.name,
                                          thumbnailUrl: art,
                                          videoCount: videos.length,
                                          addedAt: DateTime.now(),
                                        ),
                                      );
                                },
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: liked != null
                                        ? colorScheme.primary.withValues(
                                            alpha: 0.16,
                                          )
                                        : Colors.white.withValues(alpha: 0.05),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: liked != null
                                          ? colorScheme.primary.withValues(
                                              alpha: 0.4,
                                            )
                                          : TvColors.borderSubtle,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        liked != null
                                            ? Icons.favorite
                                            : Icons.favorite_border,
                                        size: 15,
                                        color: liked != null
                                            ? colorScheme.primary
                                            : TvColors.textSecondary,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        l10n.like,
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                              color: liked != null
                                                  ? colorScheme.primary
                                                  : TvColors.textPrimary,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            TvFocusable(
                              onSelect: playable.isEmpty
                                  ? null
                                  : () => _addToQueue(context, ref, playable),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: TvColors.borderSubtle,
                                  ),
                                ),
                                child: const Icon(
                                  LucideIcons.listMusic,
                                  size: 17,
                                  color: TvColors.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            TvFocusable(
                              onSelect: () => ContextMenuSheet.showForPlaylist(
                                context,
                                playlistId: playlist.playlistId,
                                name: playlist.name,
                                thumbnailUrl: art,
                                initialYtmSaved: playlist.isSaved,
                                isYtmEditable: isEditable,
                                omitActionIds: {
                                  DetailActionId.play,
                                  DetailActionId.shuffle,
                                  DetailActionId.queue,
                                  DetailActionId.save,
                                  DetailActionId.share,
                                  if (offline) DetailActionId.download,
                                  if (offline) DetailActionId.radio,
                                },
                              ),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: TvColors.borderSubtle,
                                  ),
                                ),
                                child: const Icon(
                                  LucideIcons.ellipsisVertical,
                                  size: 17,
                                  color: TvColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(width: 32),

              // Right Column (Split 60%): High-Contrast Scrollable Tracklist
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          Text(
                            l10n.songs.toUpperCase(),
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: TvColors.textSecondary,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            l10n.duration.toUpperCase(),
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: TvColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: TvColors.border),

                    Expanded(
                      child: CustomScrollView(
                        slivers: [
                          if (videos.isEmpty)
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 20,
                                ),
                                child: Text(
                                  l10n.playlistEmpty,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: TvColors.textSecondary,
                                  ),
                                ),
                              ),
                            )
                          else
                            SliverPadding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              sliver: SliverList.builder(
                                itemCount: videos.length,
                                itemBuilder: (context, index) {
                                  final song = videos[index];
                                  return TvTrackRow(
                                    index: index,
                                    title: song.name,
                                    subtitle: displayArtists(song.artists),
                                    duration: formatTrackDuration(
                                      song.duration,
                                    ),
                                    playCount: formatPlayCount(song.viewCount),
                                    isExplicit: song.isExplicit,
                                    isPlaying: playingVideoId == song.videoId,
                                    enabled: song.isPlayable,
                                    onLeftAtEdge: () =>
                                        _playAllFocus.requestFocus(),
                                    onSelect: () {
                                      final start = playable.indexWhere(
                                        (s) => s.videoId == song.videoId,
                                      );
                                      if (start < 0) return;
                                      ref
                                          .read(playerStateProvider.notifier)
                                          .playPlaylist(
                                            playable,
                                            startIndex: start,
                                          );
                                    },
                                    onLongSelect: () =>
                                        ContextMenuSheet.showForSong(
                                          context,
                                          videoId: song.videoId,
                                          title: song.name,
                                          artist: displayArtists(song.artists),
                                          artists: song.artists,
                                          thumbnailUrl:
                                              song.thumbnails.isNotEmpty
                                              ? song.thumbnails.last.url
                                              : null,
                                          isVideo: song.type == 'VIDEO',
                                          isExplicit: song.isExplicit,
                                          isPlayable: song.isPlayable,
                                          ytmPlaylistId: isEditable
                                              ? playlist.playlistId
                                              : null,
                                          ytmSetVideoId: isEditable
                                              ? song.setVideoId
                                              : null,
                                        ),
                                  );
                                },
                              ),
                            ),
                          if (showSuggestions)
                            SliverToBoxAdapter(
                              child: _TvPlaylistSuggestionsSection(
                                playlistId: playlist.playlistId,
                                playlistName: playlist.name,
                                initialContinuation:
                                    playlist.suggestionsContinuation,
                                existingVideoIds: {
                                  for (final v in videos) v.videoId,
                                },
                                onLeftAtEdge: () =>
                                    _playAllFocus.requestFocus(),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addToQueue(
    BuildContext context,
    WidgetRef ref,
    List<VideoDetailed> videos,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final items = await ref
          .read(playPlaylistUseCaseProvider)
          .execute(videos, playIndex: -1);
      if (items.isNotEmpty) {
        await ref.read(playerStateProvider.notifier).addAllToQueue(items);
      }
      if (context.mounted) {
        ref
            .read(actionFeedbackProvider.notifier)
            .report(l10n.addedToQueue(items.length));
      }
    } catch (e) {
      debugPrint('Failed to add playlist to queue: $e');
      if (context.mounted) {
        ref
            .read(actionFeedbackProvider.notifier)
            .report(l10n.failedToAddToQueue, kind: FeedbackKind.error);
      }
    }
  }
}

class _TvPlaylistSuggestionsSection extends ConsumerStatefulWidget {
  final String playlistId;
  final String playlistName;
  final String? initialContinuation;
  final Set<String> existingVideoIds;
  final VoidCallback onLeftAtEdge;

  const _TvPlaylistSuggestionsSection({
    required this.playlistId,
    required this.playlistName,
    required this.existingVideoIds,
    required this.onLeftAtEdge,
    this.initialContinuation,
  });

  @override
  ConsumerState<_TvPlaylistSuggestionsSection> createState() =>
      _TvPlaylistSuggestionsSectionState();
}

class _TvPlaylistSuggestionsSectionState
    extends ConsumerState<_TvPlaylistSuggestionsSection> {
  YtmPlaylistSuggestionsKey get _key =>
      YtmPlaylistSuggestionsKey(widget.playlistId);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _ensureLoaded();
    });
  }

  @override
  void didUpdateWidget(covariant _TvPlaylistSuggestionsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.playlistId != widget.playlistId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _ensureLoaded();
      });
    }
  }

  void _ensureLoaded() {
    unawaited(
      ref
          .read(playlistSuggestionsProvider(_key).notifier)
          .ensureLoaded(
            playlistName: widget.playlistName,
            existingVideoIds: widget.existingVideoIds,
            initialContinuation: widget.initialContinuation,
            isOffline: false,
          ),
    );
  }

  Future<void> _refresh() async {
    await ref
        .read(playlistSuggestionsProvider(_key).notifier)
        .refresh(
          playlistName: widget.playlistName,
          existingVideoIds: widget.existingVideoIds,
          isOffline: false,
        );
  }

  Future<void> _addTrack(VideoDetailed track) async {
    final l10n = AppLocalizations.of(context)!;
    final feedback = ref.read(actionFeedbackProvider.notifier);
    final ok = await ref
        .read(playlistSuggestionsProvider(_key).notifier)
        .addTrack(track: track);
    feedback.report(
      ok ? l10n.ytmAddedToPlaylist : l10n.ytmActionFailed,
      kind: ok ? FeedbackKind.confirm : FeedbackKind.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(playlistSuggestionsProvider(_key));
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final visibleTracks = state.tracks
        .where((t) => !widget.existingVideoIds.contains(t.videoId))
        .toList();
    final isInitialLoading =
        (state.isLoading || !state.initialized) && visibleTracks.isEmpty;
    final busy = state.isLoading || state.isRefreshing || !state.initialized;

    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(height: 1, color: TvColors.border),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Text(
                  l10n.suggestedSongs.toUpperCase(),
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: TvColors.textSecondary,
                  ),
                ),
                const Spacer(),
                TvFocusable(
                  key: const Key('tv-playlist-suggestions-refresh'),
                  onSelect: busy ? null : () => unawaited(_refresh()),
                  onLeftAtEdge: widget.onLeftAtEdge,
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
                        if (state.isRefreshing)
                          SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colorScheme.primary,
                            ),
                          )
                        else
                          const Icon(
                            LucideIcons.refreshCw,
                            size: 14,
                            color: TvColors.textPrimary,
                          ),
                        const SizedBox(width: 6),
                        Text(
                          l10n.refresh,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: TvColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (isInitialLoading)
            for (var i = 0; i < 3; i++)
              Container(
                height: 54,
                margin: const EdgeInsets.symmetric(vertical: 3),
                decoration: BoxDecoration(
                  color: TvColors.surface.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: TvColors.borderFaint),
                ),
              )
          else if (visibleTracks.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Text(
                l10n.suggestedSongsEmpty,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: TvColors.textSecondary,
                ),
              ),
            )
          else
            for (final song in visibleTracks)
              _TvSuggestedTrackRow(
                key: ValueKey('tv-suggestion-${song.videoId}'),
                title: song.name,
                subtitle: displayArtists(song.artists),
                duration: formatTrackDuration(song.duration),
                isExplicit: song.isExplicit,
                isAdding: state.addingVideoIds.contains(song.videoId),
                onLeftAtEdge: widget.onLeftAtEdge,
                onSelect: () => unawaited(_addTrack(song)),
                onLongSelect: () => ContextMenuSheet.showForSong(
                  context,
                  videoId: song.videoId,
                  title: song.name,
                  artist: displayArtists(song.artists),
                  artists: song.artists,
                  thumbnailUrl: song.thumbnails.isNotEmpty
                      ? song.thumbnails.last.url
                      : null,
                  isVideo: song.type == 'VIDEO',
                  isExplicit: song.isExplicit,
                  isPlayable: song.isPlayable,
                ),
              ),
        ],
      ),
    );
  }
}

class _TvSuggestedTrackRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? duration;
  final bool isExplicit;
  final bool isAdding;
  final VoidCallback onSelect;
  final VoidCallback onLongSelect;
  final VoidCallback onLeftAtEdge;

  const _TvSuggestedTrackRow({
    super.key,
    required this.title,
    this.subtitle,
    this.duration,
    this.isExplicit = false,
    this.isAdding = false,
    required this.onSelect,
    required this.onLongSelect,
    required this.onLeftAtEdge,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: TvFocusable(
        onSelect: isAdding ? null : onSelect,
        onLongSelect: isAdding ? null : onLongSelect,
        onLeftAtEdge: onLeftAtEdge,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: TvColors.surface.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: TvColors.borderFaint),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 30,
                child: Center(
                  child: isAdding
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colorScheme.primary,
                          ),
                        )
                      : Icon(
                          LucideIcons.plus,
                          size: 18,
                          color: colorScheme.primary,
                        ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (isExplicit) ...[
                          const TvExplicitBadge(),
                          const SizedBox(width: 6),
                        ],
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: TvColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty)
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: TvColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              if (duration != null && duration!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Text(
                    duration!,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: TvColors.textSecondary,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

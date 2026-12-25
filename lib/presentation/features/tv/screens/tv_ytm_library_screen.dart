import 'dart:async';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../providers/connectivity_provider.dart';
import '../../../providers/player_provider.dart';
import '../../../providers/youtube_account_provider.dart';
import '../../../shared/widgets/context_menu_sheet.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/error_retry_widget.dart';
import '../../../shared/widgets/thumbnail_widget.dart';
import '../../../shared/widgets/youtube_account_button.dart';
import '../../../shared/widgets/ytm_logo_icon.dart';
import '../../ytm_library/providers/ytm_library_provider.dart';
import '../../ytm_library/widgets/create_ytm_playlist_dialog.dart';
import '../tv_metrics.dart';
import '../tv_shell_focus.dart';
import '../widgets/tv_focusable.dart';
import '../widgets/tv_poster_card.dart';
import '../widgets/tv_poster_grid.dart';
import '../widgets/tv_shimmer.dart';

/// Dedicated 10-foot Android TV screen for YouTube Music personal library.
class TvYtmLibraryScreen extends ConsumerStatefulWidget {
  final bool embedded;

  const TvYtmLibraryScreen({super.key, this.embedded = false});

  @override
  ConsumerState<TvYtmLibraryScreen> createState() => _TvYtmLibraryScreenState();
}

class _TvYtmLibraryScreenState extends ConsumerState<TvYtmLibraryScreen> {
  final FocusNode _firstContentFocus = FocusNode(
    debugLabel: 'tvYtmLibraryFirstItem',
  );

  @override
  void dispose() {
    _firstContentFocus.dispose();
    super.dispose();
  }

  void _focusContent() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_firstContentFocus.context != null &&
          _firstContentFocus.canRequestFocus) {
        _firstContentFocus.requestFocus();
        return;
      }
      TvShellFocus.requestContent(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final signedIn = ref.watch(youtubeAccountProvider).signedIn;
    final isOffline = ref.watch(isOfflineProvider);

    if (!signedIn) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: TvColors.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: TvColors.border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: YtmLogoIcon(size: 44, color: cs.primary),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  l10n.ytmSignInTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: TvColors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.ytmSignInSubtitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: TvColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 24),
                TvFocusable(
                  key: const Key('tv-ytm-signin-button'),
                  autofocus: !widget.embedded,
                  onLeftAtEdge: () => TvShellFocus.requestSidebar(context),
                  onSelect: isOffline
                      ? null
                      : () => unawaited(handleYoutubeAccountTap(context, ref)),
                  borderRadius: BorderRadius.circular(99),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: isOffline
                          ? TvColors.surfaceButton.withValues(alpha: 0.5)
                          : cs.primary,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.logIn,
                          size: 18,
                          color: isOffline
                              ? TvColors.textSecondary
                              : cs.onPrimary,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          l10n.accountSignIn,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: isOffline
                                ? TvColors.textSecondary
                                : cs.onPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (isOffline) ...[
                  const SizedBox(height: 12),
                  Text(
                    l10n.offlineNotification,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: TvColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    final feed = ref.watch(ytmLibraryFeedProvider);
    final hasSelectedChip = feed.chips.any((c) => c.isSelected);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            TvMetrics.contentPadding,
            widget.embedded ? 8 : TvMetrics.browseTopPadding,
            widget.embedded ? TvMetrics.contentPadding : 220,
            8,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!widget.embedded) ...[
                Row(
                  children: [
                    YtmLogoIcon(size: 24, color: cs.primary),
                    const SizedBox(width: 10),
                    Text(
                      l10n.ytmLibraryTitle,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: TvColors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              SizedBox(
                height: 36,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _TvLibraryChip(
                        label: l10n.ytmAll,
                        selected:
                            !hasSelectedChip &&
                            feed.selectedBrowseId == feMusicLibraryLanding,
                        autofocus: !widget.embedded,
                        enabled: !isOffline,
                        onLeftAtEdge: () =>
                            TvShellFocus.requestSidebar(context),
                        onDownAtEdge: _focusContent,
                        onSelect: () {
                          ref
                              .read(ytmLibraryFeedProvider.notifier)
                              .selectLanding();
                          _focusContent();
                        },
                      ),
                      for (final chip in feed.chips)
                        _TvLibraryChip(
                          label: chip.title,
                          selected: chip.isSelected,
                          enabled: !isOffline,
                          onDownAtEdge: _focusContent,
                          onSelect: () {
                            ref
                                .read(ytmLibraryFeedProvider.notifier)
                                .selectChip(chip);
                            _focusContent();
                          },
                        ),
                      if (!feed.chips.any((c) => c.browseId == feMusicHistory))
                        _TvLibraryChip(
                          label: l10n.history,
                          selected: feed.selectedBrowseId == feMusicHistory,
                          enabled: !isOffline,
                          onDownAtEdge: _focusContent,
                          onSelect: () {
                            ref
                                .read(ytmLibraryFeedProvider.notifier)
                                .selectBrowseId(feMusicHistory);
                            _focusContent();
                          },
                        ),
                      _TvLibraryChip(
                        label: l10n.ytmNewPlaylist,
                        selected: false,
                        enabled: !isOffline,
                        onDownAtEdge: _focusContent,
                        onSelect: () =>
                            CreateYtmPlaylistDialog.showCreate(context),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(child: _buildBody(context, feed, l10n, isOffline: isOffline)),
      ],
    );
  }

  Widget _buildBody(
    BuildContext context,
    YtmLibraryFeedState feed,
    AppLocalizations l10n, {
    required bool isOffline,
  }) {
    if (feed.isLoading && feed.items.isEmpty) {
      return const TvPosterGridShimmer();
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

    final hasMore = feed.continuation != null;
    final total = items.length + (hasMore ? 1 : 0);

    return TvPosterGrid(
      itemCount: total,
      itemBuilder: (context, index) {
        if (hasMore && index == items.length) {
          return TvPosterCard(
            title: l10n.ytmLoadMore,
            subtitle: feed.isLoadingMore ? '...' : null,
            focusNode: index == 0 ? _firstContentFocus : null,
            onSelect: isOffline || feed.isLoadingMore
                ? null
                : () => ref.read(ytmLibraryFeedProvider.notifier).loadMore(),
            placeholderOverride: const Center(
              child: Icon(
                LucideIcons.chevronDown,
                size: 32,
                color: TvColors.textSecondary,
              ),
            ),
          );
        }

        final item = items[index];
        final isFirst = index == 0;
        return _buildPosterCard(
          context,
          item,
          focusNode: isFirst ? _firstContentFocus : null,
          isOffline: isOffline,
          onLeftAtEdge: isFirst
              ? () => TvShellFocus.requestSidebar(context)
              : null,
        );
      },
    );
  }

  Widget _buildPosterCard(
    BuildContext context,
    Object item, {
    FocusNode? focusNode,
    required bool isOffline,
    VoidCallback? onLeftAtEdge,
  }) {
    return switch (item) {
      YtmLibraryQuickActionItem() => TvPosterCard(
        title: AppLocalizations.of(context)!.ytmNewPlaylist,
        focusNode: focusNode,
        onLeftAtEdge: onLeftAtEdge,
        onSelect: isOffline
            ? null
            : () => CreateYtmPlaylistDialog.showCreate(context),
        placeholderOverride: const Center(
          child: Icon(
            LucideIcons.plus,
            size: 32,
            color: TvColors.textSecondary,
          ),
        ),
      ),
      PlaylistDetailed p => TvPosterCard(
        title: p.name,
        subtitle: ArtistBasic.formatNames(p.artists),
        imageUrl: p.thumbnails.lastOrNull?.url,
        focusNode: focusNode,
        onLeftAtEdge: onLeftAtEdge,
        onSelect: () => context.push('/playlist/${p.playlistId}'),
        onLongSelect: () => ContextMenuSheet.showForPlaylist(
          context,
          playlistId: p.playlistId,
          name: p.name,
          artist: ArtistBasic.formatNames(p.artists),
          thumbnailUrl: p.thumbnails.lastOrNull?.url,
        ),
      ),
      AlbumDetailed a => TvPosterCard(
        title: a.name,
        subtitle: ArtistBasic.formatNames(a.artists),
        imageUrl: a.thumbnails.lastOrNull?.url,
        focusNode: focusNode,
        onLeftAtEdge: onLeftAtEdge,
        onSelect: () => context.push('/album/${a.albumId}'),
        onLongSelect: () => ContextMenuSheet.showForAlbum(
          context,
          albumId: a.albumId,
          name: a.name,
          artist: ArtistBasic.formatNames(a.artists),
          thumbnailUrl: a.thumbnails.lastOrNull?.url,
          year: a.year,
        ),
      ),
      ArtistDetailed ar => TvPosterCard(
        title: ar.name,
        subtitle: ar.monthlyListeners,
        imageUrl: ar.thumbnails.lastOrNull?.url,
        shape: ThumbnailShape.circle,
        focusNode: focusNode,
        onLeftAtEdge: onLeftAtEdge,
        onSelect: () => context.push('/artist/${ar.artistId}'),
        onLongSelect: () => ContextMenuSheet.showForArtist(
          context,
          artistId: ar.artistId,
          name: ar.name,
          thumbnailUrl: ar.thumbnails.lastOrNull?.url,
        ),
      ),
      PodcastDetailed pod => TvPosterCard(
        title: pod.name,
        subtitle: pod.author,
        imageUrl: pod.thumbnails.lastOrNull?.url,
        focusNode: focusNode,
        onLeftAtEdge: onLeftAtEdge,
        onSelect: () => context.push('/podcast/${pod.browseId}'),
        onLongSelect: () => ContextMenuSheet.showForPodcast(
          context,
          browseId: pod.browseId,
          name: pod.name,
          author: pod.author,
          thumbnailUrl: pod.thumbnails.lastOrNull?.url,
        ),
      ),
      SongDetailed s => TvPosterCard(
        title: s.name,
        subtitle: ArtistBasic.formatNames(s.artists),
        imageUrl: s.thumbnails.lastOrNull?.url,
        focusNode: focusNode,
        onLeftAtEdge: onLeftAtEdge,
        onSelect: () => ref
            .read(playerStateProvider.notifier)
            .playVideoId(s.videoId, isVideo: false, isExplicit: s.isExplicit),
        onLongSelect: () => ContextMenuSheet.showForSong(
          context,
          videoId: s.videoId,
          title: s.name,
          artist: ArtistBasic.formatNames(s.artists),
          thumbnailUrl: s.thumbnails.lastOrNull?.url,
          duration: s.duration,
          albumName: s.album?.name,
          albumId: s.album?.albumId,
          artists: s.artists,
          isExplicit: s.isExplicit,
          ytmHistoryFeedbackToken: s.feedbackToken,
        ),
      ),
      VideoDetailed v => TvPosterCard(
        title: v.name,
        subtitle: ArtistBasic.formatNames(v.artists),
        imageUrl: v.thumbnails.lastOrNull?.url,
        focusNode: focusNode,
        onLeftAtEdge: onLeftAtEdge,
        onSelect: () => ref
            .read(playerStateProvider.notifier)
            .playVideoId(v.videoId, isVideo: true),
        onLongSelect: () => ContextMenuSheet.showForSong(
          context,
          videoId: v.videoId,
          title: v.name,
          artist: ArtistBasic.formatNames(v.artists),
          thumbnailUrl: v.thumbnails.lastOrNull?.url,
          duration: v.duration,
          isVideo: true,
          artists: v.artists,
        ),
      ),
      EpisodeDetailed ep => TvPosterCard(
        title: ep.name,
        subtitle: ep.podcastName,
        imageUrl: ep.thumbnails.lastOrNull?.url,
        focusNode: focusNode,
        onLeftAtEdge: onLeftAtEdge,
        onSelect: () => context.push('/episode/${ep.videoId}'),
        onLongSelect: () => ContextMenuSheet.showForEpisode(
          context,
          videoId: ep.videoId,
          name: ep.name,
          podcastName: ep.podcastName,
          podcastBrowseId: ep.podcastId,
          thumbnailUrl: ep.thumbnails.lastOrNull?.url,
          date: ep.date,
        ),
      ),
      _ => TvPosterCard(
        title: item.toString(),
        focusNode: focusNode,
        onLeftAtEdge: onLeftAtEdge,
      ),
    };
  }
}

class _TvLibraryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final bool autofocus;
  final bool enabled;
  final VoidCallback? onSelect;
  final VoidCallback? onLeftAtEdge;
  final VoidCallback? onDownAtEdge;

  const _TvLibraryChip({
    required this.label,
    required this.selected,
    this.autofocus = false,
    this.enabled = true,
    this.onSelect,
    this.onLeftAtEdge,
    this.onDownAtEdge,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: TvFocusable(
        autofocus: autofocus,
        onSelect: enabled ? onSelect : null,
        onLeftAtEdge: onLeftAtEdge,
        onDownAtEdge: onDownAtEdge,
        borderRadius: BorderRadius.circular(99),
        child: AnimatedContainer(
          duration: TvMetrics.drawerAnimDuration,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? cs.primary.withValues(alpha: 0.18)
                : Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
              color: selected
                  ? cs.primary.withValues(alpha: 0.45)
                  : TvColors.border,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: selected ? cs.primary : TvColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

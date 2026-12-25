import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/download_group.dart';
import '../../../../domain/models/library_models.dart';
import '../../../../domain/utils/download_grouping.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../providers/connectivity_provider.dart';
import '../../../providers/download_provider.dart';
import '../../../providers/player_provider.dart';
import '../../../shared/widgets/context_menu_sheet.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/error_retry_widget.dart';
import '../../../shared/widgets/thumbnail_widget.dart';
import '../../downloads/widgets/download_group_actions.dart';
import '../tv_metrics.dart';
import '../tv_shell_focus.dart';
import '../widgets/tv_focusable.dart';
import '../widgets/tv_poster_card.dart';
import '../widgets/tv_poster_grid.dart';
import '../widgets/tv_shelf.dart';
import '../widgets/tv_shimmer.dart';
import '../widgets/tv_track_row.dart';
import 'entity/tv_download_collection_screen.dart';

/// Dedicated 10-foot Android TV downloads browser: category chips, horizontal
/// shelves, category poster grids, singles list, and D-pad active queue.
class TvDownloadsScreen extends ConsumerStatefulWidget {
  final bool embedded;

  const TvDownloadsScreen({super.key, this.embedded = false});

  @override
  ConsumerState<TvDownloadsScreen> createState() => _TvDownloadsScreenState();
}

class _TvDownloadsScreenState extends ConsumerState<TvDownloadsScreen> {
  final FocusNode _firstContentFocus = FocusNode(
    debugLabel: 'tvDownloadsFirstItem',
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

  void _openCollection(DownloadGroup group) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TvDownloadCollectionScreen(groupKey: group.key),
      ),
    );
  }

  DownloadsNavTab _resolveSection(
    DownloadsNavTab selectedTab,
    List<DownloadGroup> groups,
    Map<String, ActiveDownload> active,
  ) {
    if (groups.isEmpty && active.isNotEmpty) {
      return DownloadsNavTab.active;
    }
    if (selectedTab == DownloadsNavTab.active && active.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            ref.read(downloadsNavTabProvider) != DownloadsNavTab.all) {
          ref
              .read(downloadsNavTabProvider.notifier)
              .update(DownloadsNavTab.all);
        }
      });
      return DownloadsNavTab.all;
    }
    final cat = selectedTab.filterCategory;
    if (cat != null && cat != DownloadFilterCategory.all) {
      final exists = groups.any(
        (g) => downloadFilterCategoryForKind(g.kind) == cat,
      );
      if (!exists) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted &&
              ref.read(downloadsNavTabProvider) != DownloadsNavTab.all) {
            ref
                .read(downloadsNavTabProvider.notifier)
                .update(DownloadsNavTab.all);
          }
        });
        return DownloadsNavTab.all;
      }
    }
    return selectedTab;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final allAsync = ref.watch(allDownloadsProvider);
    final groups = ref.watch(downloadGroupsProvider);
    final active = ref.watch(activeDownloadsProvider);
    final selectedTab = ref.watch(downloadsNavTabProvider);

    return allAsync.when(
      loading: () => const TvPosterGridShimmer(),
      error: (e, _) => TvFocusable(
        onLeftAtEdge: () => TvShellFocus.requestSidebar(context),
        child: ErrorRetryWidget(
          message: l10n.failedToLoadDownloads,
          onRetry: () => ref.invalidate(allDownloadsProvider),
        ),
      ),
      data: (_) {
        if (groups.isEmpty && active.isEmpty) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!widget.embedded)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    TvMetrics.contentPadding,
                    TvMetrics.browseTopPadding,
                    TvMetrics.contentPadding,
                    12,
                  ),
                  child: Text(
                    l10n.downloads,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: TvColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              Expanded(
                child: TvFocusable(
                  onLeftAtEdge: () => TvShellFocus.requestSidebar(context),
                  child: EmptyStateWidget(
                    icon: LucideIcons.download,
                    title: l10n.noDownloadsYet,
                  ),
                ),
              ),
            ],
          );
        }

        final effectiveTab = _resolveSection(selectedTab, groups, active);
        final failedCount = active.values
            .where((d) => d.status == DownloadStatus.error)
            .length;
        final totalBytes = groups.fold<int>(0, (sum, g) => sum + g.totalBytes);

        int countForCategory(DownloadFilterCategory cat) {
          if (cat == DownloadFilterCategory.singles) {
            return groups
                .where((g) => g.kind == DownloadGroupKind.singles)
                .fold<int>(0, (sum, g) => sum + g.tracks.length);
          }
          return groups
              .where((g) => downloadFilterCategoryForKind(g.kind) == cat)
              .length;
        }

        final albumsCount = countForCategory(DownloadFilterCategory.albums);
        final playlistsCount = countForCategory(
          DownloadFilterCategory.playlists,
        );
        final podcastsCount = countForCategory(DownloadFilterCategory.podcasts);
        final singlesCount = countForCategory(DownloadFilterCategory.singles);

        final chips = <({DownloadsNavTab tab, String label, bool alert})>[
          if (groups.isNotEmpty)
            (tab: DownloadsNavTab.all, label: l10n.all, alert: false),
          if (albumsCount > 0)
            (
              tab: DownloadsNavTab.albums,
              label: '${l10n.albums} ($albumsCount)',
              alert: false,
            ),
          if (playlistsCount > 0)
            (
              tab: DownloadsNavTab.playlists,
              label: '${l10n.playlists} ($playlistsCount)',
              alert: false,
            ),
          if (podcastsCount > 0)
            (
              tab: DownloadsNavTab.podcasts,
              label: '${l10n.podcasts} ($podcastsCount)',
              alert: false,
            ),
          if (singlesCount > 0)
            (
              tab: DownloadsNavTab.singles,
              label: '${l10n.downloadSingles} ($singlesCount)',
              alert: false,
            ),
          if (active.isNotEmpty)
            (
              tab: DownloadsNavTab.active,
              label: '${l10n.activeDownloads} (${active.length})',
              alert: failedCount > 0,
            ),
        ];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                TvMetrics.contentPadding,
                widget.embedded ? 8 : TvMetrics.browseTopPadding,
                TvMetrics.contentPadding,
                12,
              ),
              child: Row(
                children: [
                  if (!widget.embedded) ...[
                    Text(
                      l10n.downloads,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: TvColors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 24),
                  ],
                  Expanded(
                    child: SizedBox(
                      height: 38,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (var i = 0; i < chips.length; i++)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: TvFocusable(
                                  onSelect: () {
                                    ref
                                        .read(downloadsNavTabProvider.notifier)
                                        .update(chips[i].tab);
                                    _focusContent();
                                  },
                                  onLeftAtEdge: i == 0
                                      ? () =>
                                            TvShellFocus.requestSidebar(context)
                                      : null,
                                  borderRadius: BorderRadius.circular(999),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: effectiveTab == chips[i].tab
                                          ? (chips[i].alert
                                                ? cs.error
                                                : cs.primary)
                                          : TvColors.surfaceCard,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: effectiveTab == chips[i].tab
                                            ? Colors.transparent
                                            : (chips[i].alert
                                                  ? cs.error.withValues(
                                                      alpha: 0.65,
                                                    )
                                                  : TvColors.border),
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      chips[i].label,
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            color: effectiveTab == chips[i].tab
                                                ? (chips[i].alert
                                                      ? cs.onError
                                                      : cs.onPrimary)
                                                : (chips[i].alert
                                                      ? cs.error
                                                      : TvColors.textPrimary),
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (totalBytes > 0) ...[
                    const SizedBox(width: 12),
                    Text(
                      formatDownloadBytes(totalBytes),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: TvColors.textSecondary,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: KeyedSubtree(
                key: ValueKey(effectiveTab),
                child: _buildBody(context, effectiveTab, groups, active),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    DownloadsNavTab tab,
    List<DownloadGroup> groups,
    Map<String, ActiveDownload> active,
  ) {
    return switch (tab) {
      DownloadsNavTab.all => _buildAllShelves(context, groups),
      DownloadsNavTab.albums => _buildCategoryGrid(
        context,
        groups,
        DownloadFilterCategory.albums,
      ),
      DownloadsNavTab.playlists => _buildCategoryGrid(
        context,
        groups,
        DownloadFilterCategory.playlists,
      ),
      DownloadsNavTab.podcasts => _buildCategoryGrid(
        context,
        groups,
        DownloadFilterCategory.podcasts,
      ),
      DownloadsNavTab.singles => _buildSinglesList(context, groups),
      DownloadsNavTab.active => _buildActiveList(context, active),
    };
  }

  Widget _buildAllShelves(BuildContext context, List<DownloadGroup> groups) {
    final l10n = AppLocalizations.of(context)!;
    final albums = sortDownloadGroups(
      groups
          .where(
            (g) =>
                downloadFilterCategoryForKind(g.kind) ==
                DownloadFilterCategory.albums,
          )
          .toList(),
      DownloadsSort.newest,
    );
    final playlists = sortDownloadGroups(
      groups
          .where(
            (g) =>
                downloadFilterCategoryForKind(g.kind) ==
                DownloadFilterCategory.playlists,
          )
          .toList(),
      DownloadsSort.newest,
    );
    final podcasts = sortDownloadGroups(
      groups
          .where(
            (g) =>
                downloadFilterCategoryForKind(g.kind) ==
                DownloadFilterCategory.podcasts,
          )
          .toList(),
      DownloadsSort.newest,
    );
    final singlesGroup = groups
        .where((g) => g.kind == DownloadGroupKind.singles)
        .firstOrNull;
    final singlesTracks = singlesGroup == null
        ? const <DownloadModel>[]
        : sortDownloadTracks(singlesGroup.tracks, DownloadsSort.newest);

    var assignedFirstFocus = false;
    FocusNode? takeFirstFocus() {
      if (assignedFirstFocus) return null;
      assignedFirstFocus = true;
      return _firstContentFocus;
    }

    TvShelf buildCollectionShelf(
      String title,
      List<DownloadGroup> items,
      DownloadsNavTab seeAllTab,
    ) {
      return TvShelf(
        title: title,
        onSeeAll: () {
          ref.read(downloadsNavTabProvider.notifier).update(seeAllTab);
          _focusContent();
        },
        children: [
          for (var i = 0; i < items.length; i++)
            TvPosterCard(
              focusNode: i == 0 ? takeFirstFocus() : null,
              title: items[i].name,
              subtitle:
                  items[i].artist ?? downloadGroupCountLabel(l10n, items[i]),
              imageUrl: items[i].thumbnailUrl,
              onLeftAtEdge: i == 0
                  ? () => TvShellFocus.requestSidebar(context)
                  : null,
              onSelect: () => _openCollection(items[i]),
              onLongSelect: () => showDownloadGroupMenu(
                context,
                ref,
                items[i],
                DownloadsSort.newest,
              ),
            ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.only(top: 4, bottom: 28),
      children: [
        if (albums.isNotEmpty)
          buildCollectionShelf(l10n.albums, albums, DownloadsNavTab.albums),
        if (playlists.isNotEmpty)
          buildCollectionShelf(
            l10n.playlists,
            playlists,
            DownloadsNavTab.playlists,
          ),
        if (podcasts.isNotEmpty)
          buildCollectionShelf(
            l10n.podcasts,
            podcasts,
            DownloadsNavTab.podcasts,
          ),
        if (singlesGroup != null && singlesTracks.isNotEmpty)
          TvShelf(
            title: l10n.downloadSingles,
            onSeeAll: () {
              ref
                  .read(downloadsNavTabProvider.notifier)
                  .update(DownloadsNavTab.singles);
              _focusContent();
            },
            children: [
              for (var i = 0; i < singlesTracks.length; i++)
                TvPosterCard(
                  focusNode: i == 0 ? takeFirstFocus() : null,
                  title: singlesTracks[i].title,
                  subtitle: singlesTracks[i].artist,
                  imageUrl: singlesTracks[i].thumbnailUrl,
                  onLeftAtEdge: i == 0
                      ? () => TvShellFocus.requestSidebar(context)
                      : null,
                  onSelect: () => playDownloadGroup(
                    ref,
                    singlesGroup,
                    DownloadsSort.newest,
                    startIndex: i,
                  ),
                  onLongSelect: () => _showTrackMenu(context, singlesTracks[i]),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildCategoryGrid(
    BuildContext context,
    List<DownloadGroup> groups,
    DownloadFilterCategory category,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final items = sortDownloadGroups(
      groups
          .where((g) => downloadFilterCategoryForKind(g.kind) == category)
          .toList(),
      DownloadsSort.newest,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = TvPosterGrid.crossAxisCountFor(
          constraints.maxWidth - (TvMetrics.contentPadding * 2),
        );
        return TvPosterGrid(
          itemCount: items.length,
          itemBuilder: (context, index) {
            final group = items[index];
            return TvPosterCard(
              focusNode: index == 0 ? _firstContentFocus : null,
              title: group.name,
              subtitle: group.artist ?? downloadGroupCountLabel(l10n, group),
              imageUrl: group.thumbnailUrl,
              onLeftAtEdge: index % cols == 0
                  ? () => TvShellFocus.requestSidebar(context)
                  : null,
              onSelect: () => _openCollection(group),
              onLongSelect: () => showDownloadGroupMenu(
                context,
                ref,
                group,
                DownloadsSort.newest,
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSinglesList(BuildContext context, List<DownloadGroup> groups) {
    final l10n = AppLocalizations.of(context)!;
    final singlesGroup = groups
        .where((g) => g.kind == DownloadGroupKind.singles)
        .firstOrNull;
    if (singlesGroup == null || singlesGroup.tracks.isEmpty) {
      return const SizedBox.shrink();
    }
    final tracks = sortDownloadTracks(
      singlesGroup.tracks,
      DownloadsSort.newest,
    );
    final playingVideoId = ref.watch(
      playerStateProvider.select((s) => s.currentSong?.id),
    );
    final cs = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            TvMetrics.contentPadding,
            0,
            TvMetrics.contentPadding,
            10,
          ),
          child: Row(
            children: [
              TvFocusable(
                focusNode: _firstContentFocus,
                onLeftAtEdge: () => TvShellFocus.requestSidebar(context),
                onSelect: () =>
                    playDownloadGroup(ref, singlesGroup, DownloadsSort.newest),
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: cs.primary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.play, size: 15, color: cs.onPrimary),
                      const SizedBox(width: 6),
                      Text(
                        l10n.playAll,
                        style: TextStyle(
                          color: cs.onPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              TvFocusable(
                onSelect: () => playDownloadGroup(
                  ref,
                  singlesGroup,
                  DownloadsSort.newest,
                  shuffle: true,
                ),
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: TvColors.surfaceCard,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: TvColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        LucideIcons.shuffle,
                        size: 15,
                        color: TvColors.textPrimary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        l10n.shufflePlay,
                        style: const TextStyle(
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
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(
              TvMetrics.contentPadding,
              0,
              TvMetrics.contentPadding,
              24,
            ),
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
                onLeftAtEdge: () => TvShellFocus.requestSidebar(context),
                onSelect: () => playDownloadGroup(
                  ref,
                  singlesGroup,
                  DownloadsSort.newest,
                  startIndex: index,
                ),
                onLongSelect: () => _showTrackMenu(context, track),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildActiveList(
    BuildContext context,
    Map<String, ActiveDownload> active,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final isOffline = ref.watch(isOfflineProvider);
    final items = [
      for (final d in active.values)
        if (d.status == DownloadStatus.downloading) d,
      for (final d in active.values)
        if (d.status == DownloadStatus.pending) d,
      for (final d in active.values)
        if (d.status == DownloadStatus.error) d,
      for (final d in active.values)
        if (d.status == DownloadStatus.completed) d,
    ];
    final hasFailed = items.any((d) => d.status == DownloadStatus.error);
    final hasCancellable = items.any(
      (d) =>
          d.status == DownloadStatus.downloading ||
          d.status == DownloadStatus.pending ||
          d.status == DownloadStatus.error,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            TvMetrics.contentPadding,
            0,
            TvMetrics.contentPadding,
            10,
          ),
          child: Row(
            children: [
              if (hasFailed) ...[
                TvFocusable(
                  focusNode: _firstContentFocus,
                  onLeftAtEdge: () => TvShellFocus.requestSidebar(context),
                  onSelect: isOffline
                      ? null
                      : () => ref
                            .read(activeDownloadsProvider.notifier)
                            .retryAllFailed(),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isOffline
                          ? TvColors.surfaceButton.withValues(alpha: 0.5)
                          : cs.primary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      l10n.retryFailedDownloads,
                      style: TextStyle(
                        color: isOffline
                            ? TvColors.textSecondary
                            : cs.onPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              if (hasCancellable)
                TvFocusable(
                  focusNode: hasFailed ? null : _firstContentFocus,
                  onLeftAtEdge: !hasFailed
                      ? () => TvShellFocus.requestSidebar(context)
                      : null,
                  onSelect: () =>
                      ref.read(activeDownloadsProvider.notifier).cancelAll(),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: TvColors.surfaceCard,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: TvColors.border),
                    ),
                    child: Text(
                      l10n.cancelAllDownloads,
                      style: const TextStyle(
                        color: TvColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(
              TvMetrics.contentPadding,
              0,
              TvMetrics.contentPadding,
              24,
            ),
            itemCount: items.length,
            itemBuilder: (context, index) => _TvActiveDownloadRow(
              download: items[index],
              onLeftAtEdge: () => TvShellFocus.requestSidebar(context),
            ),
          ),
        ),
      ],
    );
  }

  void _showTrackMenu(BuildContext context, DownloadModel track) {
    final rootContext = Navigator.of(context, rootNavigator: true).context;
    ContextMenuSheet.showForSong(
      context,
      videoId: track.videoId,
      title: track.title,
      artist: track.artist,
      artistsJson: track.artistsJson,
      thumbnailUrl: track.thumbnailUrl,
      isVideo: track.isVideo,
      isExplicit: track.isExplicit,
      onDeleteDownload: () =>
          confirmDeleteSingleDownload(rootContext, ref, track),
    );
  }
}

class _TvActiveDownloadRow extends ConsumerWidget {
  final ActiveDownload download;
  final VoidCallback onLeftAtEdge;

  const _TvActiveDownloadRow({
    required this.download,
    required this.onLeftAtEdge,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final isOffline = ref.watch(isOfflineProvider);
    final isError = download.status == DownloadStatus.error;
    final isDone = download.status == DownloadStatus.completed;
    final isDownloading = download.status == DownloadStatus.downloading;

    final statusText = switch (download.status) {
      DownloadStatus.downloading => '${(download.progress * 100).round()}%',
      DownloadStatus.pending => l10n.downloadQueued,
      DownloadStatus.completed => l10n.downloadComplete,
      DownloadStatus.error => switch (download.error) {
        DownloadError.wifiRestricted => l10n.downloadErrorWifi,
        DownloadError.network => l10n.downloadErrorNetwork,
        DownloadError.storage => l10n.downloadErrorStorage,
        DownloadError.unknown || null => l10n.downloadFailed,
      },
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: TvFocusable(
        onLeftAtEdge: onLeftAtEdge,
        onSelect: isDone || (isError && isOffline)
            ? null
            : () {
                final notifier = ref.read(activeDownloadsProvider.notifier);
                if (isError) {
                  notifier.retry(download.videoId);
                } else {
                  notifier.cancelDownload(download.videoId);
                }
              },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: TvColors.surfaceCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isError
                  ? cs.error.withValues(alpha: 0.5)
                  : TvColors.borderFaint,
            ),
          ),
          child: Row(
            children: [
              ThumbnailWidget(
                imageUrl: download.thumbnailUrl,
                size: 48,
                shape: ThumbnailShape.rounded,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      download.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: TvColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${download.artist} • $statusText',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: isError ? cs.error : TvColors.textSecondary,
                      ),
                    ),
                    if (isDownloading) ...[
                      const SizedBox(height: 6),
                      LinearProgressIndicator(value: download.progress),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                isError
                    ? LucideIcons.refreshCw
                    : isDone
                    ? LucideIcons.checkCircle
                    : LucideIcons.x,
                size: 20,
                color: isError
                    ? (isOffline ? TvColors.textSecondary : cs.error)
                    : isDone
                    ? cs.primary
                    : TvColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/layout_breakpoints.dart';
import '../../../../domain/models/download_group.dart';
import '../../../../domain/models/library_models.dart';
import '../../../../domain/utils/download_grouping.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../providers/download_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../shared/widgets/collection_shimmer.dart';
import '../../../shared/widgets/context_menu_sheet.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/explicit_badge.dart';
import '../../../shared/widgets/facet_wide_scaffold.dart';
import '../../../shared/widgets/hover_play_button.dart';
import '../../../shared/widgets/scale_button.dart';
import '../../../shared/widgets/shelf_card_layout.dart';
import '../../../shared/widgets/thumbnail_widget.dart';
import 'download_group_actions.dart';
import 'downloads_active_list.dart';
import 'downloads_filter_controls.dart';

export 'download_group_actions.dart';
export 'downloads_active_list.dart';
export 'downloads_filter_controls.dart';

String downloadGroupSectionTitle(
  AppLocalizations l10n,
  DownloadGroupKind kind,
) {
  return switch (kind) {
    DownloadGroupKind.album => l10n.albums,
    DownloadGroupKind.playlist => l10n.playlists,
    DownloadGroupKind.podcast => l10n.podcasts,
    DownloadGroupKind.localPlaylist => l10n.myPlaylists,
    DownloadGroupKind.inferred => l10n.downloadGroupFolders,
    DownloadGroupKind.singles => l10n.downloadSingles,
  };
}

List<DownloadGroup> sortDownloadGroups(
  List<DownloadGroup> groups,
  DownloadsSort sort,
) {
  final sorted = List<DownloadGroup>.of(groups);
  switch (sort) {
    case DownloadsSort.newest:
      sorted.sort((a, b) {
        final cmp = latestDownloadGroupAt(b)
            .compareTo(latestDownloadGroupAt(a));
        if (cmp != 0) return cmp;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    case DownloadsSort.title:
      sorted.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
    case DownloadsSort.largest:
      sorted.sort((a, b) {
        final cmp = b.totalBytes.compareTo(a.totalBytes);
        if (cmp != 0) return cmp;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
  }
  return sorted;
}

List<DownloadModel> sortDownloadTracks(
  List<DownloadModel> items,
  DownloadsSort sort,
) {
  final sorted = List<DownloadModel>.of(items);
  switch (sort) {
    case DownloadsSort.newest:
      sorted.sort((a, b) {
        final aIndex = a.collectionIndex;
        final bIndex = b.collectionIndex;
        if (aIndex != null && bIndex != null) {
          return aIndex.compareTo(bIndex);
        }
        if (aIndex != null) return -1;
        if (bIndex != null) return 1;
        return (b.downloadedAt ?? DateTime(0)).compareTo(
          a.downloadedAt ?? DateTime(0),
        );
      });
    case DownloadsSort.title:
      sorted.sort(
        (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      );
    case DownloadsSort.largest:
      sorted.sort((a, b) => (b.fileSize ?? 0).compareTo(a.fileSize ?? 0));
  }
  return sorted;
}

String formatDownloadBytes(int? bytes) {
  if (bytes == null || bytes <= 0) return '';
  const units = ['B', 'KB', 'MB', 'GB'];
  var size = bytes.toDouble();
  var unit = 0;
  while (size >= 1024 && unit < units.length - 1) {
    size /= 1024;
    unit++;
  }
  final digits = unit == 0 ? 0 : 1;
  return '${size.toStringAsFixed(digits)} ${units[unit]}';
}

DownloadsNavTab _resolveEffectiveTab(
  WidgetRef ref,
  List<DownloadGroup> groups,
  Map<String, ActiveDownload> active,
  DownloadsNavTab selected,
) {
  if (groups.isEmpty && active.isNotEmpty) {
    return DownloadsNavTab.active;
  }
  if (selected == DownloadsNavTab.active && active.isEmpty) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(downloadsNavTabProvider.notifier).reset();
    });
    return DownloadsNavTab.all;
  }
  final cat = selected.filterCategory;
  if (cat != null && cat != DownloadFilterCategory.all) {
    final exists = groups.any(
      (g) => downloadFilterCategoryForKind(g.kind) == cat,
    );
    if (!exists) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(downloadsNavTabProvider.notifier).reset();
      });
      return DownloadsNavTab.all;
    }
  }
  return selected;
}

DownloadGroup? _resolveOpenGroup(
  WidgetRef ref,
  List<DownloadGroup> groups,
  String? openKey,
) {
  if (openKey == null) return null;
  for (final g in groups) {
    if (g.key == openKey) return g;
  }
  WidgetsBinding.instance.addPostFrameCallback((_) {
    ref.read(openDownloadGroupKeyProvider.notifier).close();
  });
  return null;
}

Color _storageSegmentColor(ColorScheme cs, DownloadFilterCategory category) {
  return switch (category) {
    DownloadFilterCategory.albums => cs.primary,
    DownloadFilterCategory.playlists => cs.secondary,
    DownloadFilterCategory.podcasts => cs.tertiary,
    DownloadFilterCategory.singles || DownloadFilterCategory.all => cs.outline,
  };
}

class CompletedDownloadsView extends ConsumerWidget {
  final bool isCompact;

  const CompletedDownloadsView({super.key, required this.isCompact});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(downloadGroupsProvider);
    final active = ref.watch(activeDownloadsProvider);
    final sort = ref.watch(downloadsSortProvider);
    final query = ref.watch(downloadsSearchQueryProvider);
    final isGridView = ref.watch(
      settingsProvider.select((s) => s.isLibraryGridView),
    );
    final selectedTab = _resolveEffectiveTab(
      ref,
      groups,
      active,
      ref.watch(downloadsNavTabProvider),
    );
    final openGroup = selectedTab == DownloadsNavTab.active
        ? null
        : _resolveOpenGroup(
            ref,
            groups,
            ref.watch(openDownloadGroupKeyProvider),
          );

    if (groups.isEmpty && active.isEmpty) {
      return const SizedBox.shrink();
    }

    final failedCount = active.values
        .where((d) => d.status == DownloadStatus.error)
        .length;
    final filtered = selectedTab.filterCategory == null
        ? const <DownloadGroup>[]
        : filterDownloadGroups(
            groups,
            category: selectedTab.filterCategory!,
            query: query,
          );

    if (isCompact) {
      return _MobileDownloadsHub(
        allGroups: groups,
        filteredGroups: filtered,
        selectedTab: selectedTab,
        openGroup: openGroup,
        activeCount: active.length,
        failedCount: failedCount,
        sort: sort,
        query: query,
        isGridView: isGridView,
      );
    }

    final viewport = MediaQuery.sizeOf(context).width;
    final isWide = viewport >= kExpandedBreakpoint;
    final showUtility = viewport >= kWideContentBreakpoint;

    final leftRail = _DownloadsCategoryRail(
      allGroups: groups,
      selectedTab: selectedTab,
      activeCount: active.length,
      failedCount: failedCount,
      showCompactFooter: !showUtility && groups.isNotEmpty,
    );

    final center = _DownloadsCenterPane(
      allGroups: groups,
      filteredGroups: filtered,
      selectedTab: selectedTab,
      openGroup: openGroup,
      sort: sort,
      query: query,
      isGridView: isGridView,
      isCompact: false,
      isWide: isWide,
      showUtility: showUtility,
    );

    if (!isWide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(width: kFacetFilterRailWidth, child: leftRail),
          VerticalDivider(
            width: 1,
            color: Theme.of(context).colorScheme.outlineVariant
                .withValues(alpha: 0.4),
          ),
          Expanded(child: center),
        ],
      );
    }

    return FacetWideScaffold(
      showUtility: showUtility,
      filterRail: leftRail,
      utilityRail: _DownloadsUtilityRail(
        allGroups: groups,
        filteredGroups: filtered,
        selectedTab: selectedTab,
        sort: sort,
      ),
      child: center,
    );
  }
}

class _MobileDownloadsHub extends ConsumerWidget {
  final List<DownloadGroup> allGroups;
  final List<DownloadGroup> filteredGroups;
  final DownloadsNavTab selectedTab;
  final DownloadGroup? openGroup;
  final int activeCount;
  final int failedCount;
  final DownloadsSort sort;
  final String query;
  final bool isGridView;

  const _MobileDownloadsHub({
    required this.allGroups,
    required this.filteredGroups,
    required this.selectedTab,
    required this.openGroup,
    required this.activeCount,
    required this.failedCount,
    required this.sort,
    required this.query,
    required this.isGridView,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (openGroup == null)
          DownloadsCategoryChips(
            groups: allGroups,
            selectedTab: selectedTab,
            activeCount: activeCount,
            failedCount: failedCount,
            padding: const EdgeInsets.fromLTRB(
              kCompactContentPadding,
              8,
              kCompactContentPadding,
              4,
            ),
          ),
        Expanded(
          child: _DownloadsCenterPane(
            allGroups: allGroups,
            filteredGroups: filteredGroups,
            selectedTab: selectedTab,
            openGroup: openGroup,
            sort: sort,
            query: query,
            isGridView: isGridView,
            isCompact: true,
            isWide: false,
            showUtility: false,
          ),
        ),
      ],
    );
  }
}

class _DownloadsCategoryRail extends ConsumerWidget {
  final List<DownloadGroup> allGroups;
  final DownloadsNavTab selectedTab;
  final int activeCount;
  final int failedCount;
  final bool showCompactFooter;

  const _DownloadsCategoryRail({
    required this.allGroups,
    required this.selectedTab,
    required this.activeCount,
    required this.failedCount,
    required this.showCompactFooter,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;

    int countForCategory(DownloadFilterCategory category) {
      if (category == DownloadFilterCategory.singles) {
        return allGroups
            .where((g) => g.kind == DownloadGroupKind.singles)
            .fold<int>(0, (sum, g) => sum + g.tracks.length);
      }
      return allGroups
          .where((g) => downloadFilterCategoryForKind(g.kind) == category)
          .length;
    }

    final albumCount = countForCategory(DownloadFilterCategory.albums);
    final playlistCount = countForCategory(DownloadFilterCategory.playlists);
    final podcastCount = countForCategory(DownloadFilterCategory.podcasts);
    final singlesCount = countForCategory(DownloadFilterCategory.singles);
    final allCount = allGroups.length;

    final entries = <({DownloadsNavTab tab, IconData icon, int count})>[
      if (allGroups.isNotEmpty)
        (tab: DownloadsNavTab.all, icon: LucideIcons.layers, count: allCount),
      if (albumCount > 0)
        (
          tab: DownloadsNavTab.albums,
          icon: LucideIcons.disc,
          count: albumCount,
        ),
      if (playlistCount > 0)
        (
          tab: DownloadsNavTab.playlists,
          icon: LucideIcons.listMusic,
          count: playlistCount,
        ),
      if (podcastCount > 0)
        (
          tab: DownloadsNavTab.podcasts,
          icon: LucideIcons.mic,
          count: podcastCount,
        ),
      if (singlesCount > 0)
        (
          tab: DownloadsNavTab.singles,
          icon: LucideIcons.music,
          count: singlesCount,
        ),
      if (activeCount > 0)
        (
          tab: DownloadsNavTab.active,
          icon: LucideIcons.download,
          count: activeCount,
        ),
    ];

    final totalBytes = allGroups.fold<int>(0, (sum, g) => sum + g.totalBytes);
    final breakdown = summarizeDownloadsByCategory(allGroups);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            children: [
              for (final entry in entries)
                _RailNavRow(
                  icon: entry.icon,
                  title: downloadsNavTabLabel(l10n, entry.tab),
                  count: entry.count,
                  isSelected: entry.tab == selectedTab,
                  isAlert:
                      entry.tab == DownloadsNavTab.active && failedCount > 0,
                  onTap: () {
                    ref.read(openDownloadGroupKeyProvider.notifier).close();
                    ref
                        .read(downloadsNavTabProvider.notifier)
                        .update(entry.tab);
                  },
                ),
            ],
          ),
        ),
        if (showCompactFooter)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Divider(
                  height: 1,
                  color: cs.outlineVariant.withValues(alpha: 0.4),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.downloadsStorageBreakdown,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                    if (totalBytes > 0)
                      Text(
                        formatDownloadBytes(totalBytes),
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
                if (totalBytes > 0 && breakdown.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  _StorageStackedBar(
                    totalBytes: totalBytes,
                    breakdown: breakdown,
                  ),
                ],
                if (Platform.isLinux) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () =>
                          openDownloadFolderOnDesktop(context, ref),
                      icon: const Icon(LucideIcons.folderOpen, size: 15),
                      label: Text(
                        l10n.openDownloadFolder,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _RailNavRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final int count;
  final bool isSelected;
  final bool isAlert;
  final VoidCallback onTap;

  const _RailNavRow({
    required this.icon,
    required this.title,
    required this.count,
    required this.isSelected,
    required this.isAlert,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final fg = isSelected ? cs.primary : cs.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: ScaleButton(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: isSelected
                ? cs.secondaryContainer.withValues(alpha: 0.4)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(icon, size: 20, color: fg),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected ? cs.primary : cs.onSurface,
                  ),
                ),
              ),
              if (isAlert)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: cs.error,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$count',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: cs.onError,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else
                Text(
                  '$count',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: isSelected ? cs.primary : cs.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StorageStackedBar extends StatelessWidget {
  final int totalBytes;
  final List<DownloadCategoryStorageSummary> breakdown;

  const _StorageStackedBar({required this.totalBytes, required this.breakdown});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (totalBytes <= 0 || breakdown.isEmpty) return const SizedBox.shrink();

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: 6,
        child: Row(
          children: [
            for (final entry in breakdown)
              if (entry.totalBytes > 0)
                Expanded(
                  flex: entry.totalBytes,
                  child: ColoredBox(
                    color: _storageSegmentColor(cs, entry.category),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _DownloadsCenterPane extends ConsumerWidget {
  final List<DownloadGroup> allGroups;
  final List<DownloadGroup> filteredGroups;
  final DownloadsNavTab selectedTab;
  final DownloadGroup? openGroup;
  final DownloadsSort sort;
  final String query;
  final bool isGridView;
  final bool isCompact;
  final bool isWide;
  final bool showUtility;

  const _DownloadsCenterPane({
    required this.allGroups,
    required this.filteredGroups,
    required this.selectedTab,
    required this.openGroup,
    required this.sort,
    required this.query,
    required this.isGridView,
    required this.isCompact,
    required this.isWide,
    required this.showUtility,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final horizontalPadding = isCompact
        ? kCompactContentPadding
        : (isWide ? 0.0 : kTabletContentPadding);

    if (selectedTab == DownloadsNavTab.active) {
      return ActiveDownloadsView(horizontalPadding: horizontalPadding);
    }

    if (openGroup != null) {
      return _DownloadGroupDetailView(
        group: openGroup!,
        sort: sort,
        isCompact: isCompact,
        horizontalPadding: horizontalPadding,
      );
    }

    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isSinglesTab = selectedTab == DownloadsNavTab.singles;
    final showGridToggle = !isSinglesTab;
    final showToolbarShuffle =
        !isSinglesTab &&
        !showUtility &&
        selectedTab != DownloadsNavTab.podcasts &&
        filteredGroups.isNotEmpty;

    final toolbar = Padding(
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        isCompact ? 6 : 14,
        horizontalPadding,
        8,
      ),
      child: Row(
        children: [
          if (isCompact)
            const Expanded(
              child: DownloadsSearchField(
                dense: true,
                padding: EdgeInsets.zero,
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 280),
              child: const DownloadsSearchField(
                dense: true,
                padding: EdgeInsets.zero,
              ),
            ),
          if (!isCompact) const Spacer(),
          const SizedBox(width: 8),
          if (isSinglesTab && filteredGroups.isNotEmpty) ...[
            IconButton(
              tooltip: l10n.playAll,
              icon: const Icon(LucideIcons.play, size: 18),
              onPressed: () =>
                  playDownloadGroup(ref, filteredGroups.first, sort),
              visualDensity: VisualDensity.compact,
            ),
            IconButton(
              tooltip: l10n.shufflePlay,
              icon: const Icon(LucideIcons.shuffle, size: 18),
              onPressed: () => playDownloadGroup(
                ref,
                filteredGroups.first,
                sort,
                shuffle: true,
              ),
              visualDensity: VisualDensity.compact,
            ),
          ],
          if (showToolbarShuffle)
            IconButton(
              tooltip: l10n.shuffle,
              icon: const Icon(LucideIcons.shuffle, size: 18),
              onPressed: () => playAllDownloads(
                ref,
                filteredGroups,
                sort,
                shuffle: true,
                excludePodcasts: true,
              ),
              visualDensity: VisualDensity.compact,
            ),
          DownloadsSortMenu(currentSort: sort, iconOnly: isCompact || !isWide),
          if (showGridToggle)
            IconButton(
              tooltip: isGridView ? l10n.viewList : l10n.viewGrid,
              icon: Icon(
                isGridView ? LucideIcons.list : LucideIcons.layoutGrid,
                size: 18,
              ),
              onPressed: () => ref
                  .read(settingsProvider.notifier)
                  .setLibraryGridView(!isGridView),
              visualDensity: VisualDensity.compact,
            ),
        ],
      ),
    );

    if (filteredGroups.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          toolbar,
          Expanded(
            child: EmptyStateWidget(
              icon: LucideIcons.searchX,
              title: l10n.noResults,
              body: l10n.noResultsHint,
              buttonLabel: l10n.clearFilters,
              onButtonPressed: () {
                ref.read(downloadsNavTabProvider.notifier).reset();
                ref.read(downloadsSearchQueryProvider.notifier).clear();
              },
            ),
          ),
        ],
      );
    }

    if (isSinglesTab) {
      final singlesGroup = filteredGroups.first;
      final tracks = sortDownloadTracks(singlesGroup.tracks, sort);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          toolbar,
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                4,
                horizontalPadding,
                MediaQuery.of(context).padding.bottom + 24,
              ),
              itemCount: tracks.length,
              itemBuilder: (context, index) => _CompletedTrackTile(
                download: tracks[index],
                onTap: () => playDownloadGroup(
                  ref,
                  singlesGroup,
                  sort,
                  startIndex: index,
                ),
              ),
            ),
          ),
        ],
      );
    }

    final sortedAll = sortDownloadGroups(filteredGroups, sort);
    final collections = sortedAll.where((g) => g.isCollection).toList();
    final singlesGroup = sortedAll
        .where((g) => g.kind == DownloadGroupKind.singles)
        .firstOrNull;
    final singlesTracks = singlesGroup == null
        ? const <DownloadModel>[]
        : sortDownloadTracks(singlesGroup.tracks, sort);
    final showInlineSingles =
        selectedTab == DownloadsNavTab.all &&
        singlesGroup != null &&
        singlesTracks.isNotEmpty;
    final inlineLimit = query.trim().isNotEmpty ? singlesTracks.length : 4;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        toolbar,
        Expanded(
          child: CustomScrollView(
            slivers: [
              if (collections.isNotEmpty)
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    isGridView ? 8 : 4,
                    horizontalPadding,
                    showInlineSingles ? 16 : 24,
                  ),
                  sliver: isGridView
                      ? SliverGrid(
                          gridDelegate: libraryCollectionGridDelegate(
                            compact: isCompact,
                            style: LibraryCollectionStyle.media,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) => _DownloadCollectionCard(
                              group: collections[index],
                              sort: sort,
                            ),
                            childCount: collections.length,
                          ),
                        )
                      : SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) => _DownloadCollectionListTile(
                              group: collections[index],
                              sort: sort,
                            ),
                            childCount: collections.length,
                          ),
                        ),
                ),
              if (showInlineSingles) ...[
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    8,
                    horizontalPadding,
                    4,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${l10n.downloadSingles} · ${singlesTracks.length}',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (singlesTracks.length > inlineLimit)
                          TextButton(
                            onPressed: () => ref
                                .read(downloadsNavTabProvider.notifier)
                                .update(DownloadsNavTab.singles),
                            child: Text(l10n.showAll),
                          ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _CompletedTrackTile(
                        download: singlesTracks[index],
                        dense: true,
                        onTap: () => playDownloadGroup(
                          ref,
                          singlesGroup,
                          sort,
                          startIndex: index,
                        ),
                      ),
                      childCount: singlesTracks.length > inlineLimit
                          ? inlineLimit
                          : singlesTracks.length,
                    ),
                  ),
                ),
              ],
              SliverPadding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).padding.bottom + 24,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DownloadCollectionCard extends ConsumerStatefulWidget {
  final DownloadGroup group;
  final DownloadsSort sort;

  const _DownloadCollectionCard({required this.group, required this.sort});

  @override
  ConsumerState<_DownloadCollectionCard> createState() =>
      _DownloadCollectionCardState();
}

class _DownloadCollectionCardState
    extends ConsumerState<_DownloadCollectionCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final group = widget.group;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onSecondaryTap: () =>
            showDownloadGroupMenu(context, ref, group, widget.sort),
        child: ScaleButton(
          onTap: () =>
              ref.read(openDownloadGroupKeyProvider.notifier).open(group.key),
          onLongPress: () =>
              showDownloadGroupMenu(context, ref, group, widget.sort),
          child: ShelfCardLayout(
            cardWidth: 160,
            coverBuilder: (size) => Stack(
              children: [
                ThumbnailWidget(
                  imageUrl: group.thumbnailUrl,
                  size: size,
                  shape: ThumbnailShape.rounded,
                  borderRadius: 24,
                ),
                Positioned(
                  bottom: 8,
                  right: 8,
                  child: HoverPlayButton(
                    isVisible: _isHovered,
                    onTap: () => playDownloadGroup(ref, group, widget.sort),
                  ),
                ),
              ],
            ),
            textBlock: [
              const SizedBox(height: 8),
              Text(
                group.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                group.artist ?? downloadGroupCountLabel(l10n, group),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DownloadCollectionListTile extends ConsumerWidget {
  final DownloadGroup group;
  final DownloadsSort sort;

  const _DownloadCollectionListTile({required this.group, required this.sort});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final subtitle = [
      if (group.artist != null) group.artist!,
      downloadGroupCountLabel(l10n, group),
      if (group.totalBytes > 0) formatDownloadBytes(group.totalBytes),
    ].join(' · ');

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onSecondaryTap: () => showDownloadGroupMenu(context, ref, group, sort),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        leading: ThumbnailWidget(
          imageUrl: group.thumbnailUrl,
          size: 48,
          shape: ThumbnailShape.rounded,
        ),
        title: Text(
          group.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        trailing: IconButton(
          tooltip: l10n.more,
          icon: const Icon(LucideIcons.ellipsisVertical, size: 18),
          onPressed: () => showDownloadGroupMenu(context, ref, group, sort),
        ),
        onTap: () =>
            ref.read(openDownloadGroupKeyProvider.notifier).open(group.key),
        onLongPress: () => showDownloadGroupMenu(context, ref, group, sort),
      ),
    );
  }
}

class _DownloadGroupDetailView extends ConsumerWidget {
  final DownloadGroup group;
  final DownloadsSort sort;
  final bool isCompact;
  final double horizontalPadding;

  const _DownloadGroupDetailView({
    required this.group,
    required this.sort,
    required this.isCompact,
    required this.horizontalPadding,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final tracks = sortDownloadTracks(group.tracks, DownloadsSort.newest);
    final metadata = [
      if (group.artist != null) group.artist!,
      downloadGroupSectionTitle(l10n, group.kind),
      downloadGroupCountLabel(l10n, group),
      if (group.totalBytes > 0) formatDownloadBytes(group.totalBytes),
    ].join(' · ');

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          ref.read(openDownloadGroupKeyProvider.notifier).close();
        }
      },
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              isCompact ? 4 : 12,
              horizontalPadding,
              4,
            ),
            sliver: SliverToBoxAdapter(
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () =>
                      ref.read(openDownloadGroupKeyProvider.notifier).close(),
                  icon: const Icon(LucideIcons.arrowLeft, size: 18),
                  label: Text(l10n.back),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              8,
              horizontalPadding,
              16,
            ),
            sliver: SliverToBoxAdapter(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ThumbnailWidget(
                    imageUrl: group.thumbnailUrl,
                    size: isCompact ? 80 : 104,
                    shape: ThumbnailShape.rounded,
                    borderRadius: 20,
                  ),
                  SizedBox(width: isCompact ? 14 : 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          group.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style:
                              (isCompact
                                      ? theme.textTheme.titleMedium
                                      : theme.textTheme.titleLarge)
                                  ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          metadata,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            FilledButton.tonalIcon(
                              onPressed: () => playDownloadGroup(
                                ref,
                                group,
                                DownloadsSort.newest,
                              ),
                              icon: const Icon(LucideIcons.play, size: 18),
                              label: Text(l10n.playAll),
                            ),
                            IconButton(
                              tooltip: l10n.shufflePlay,
                              icon: const Icon(LucideIcons.shuffle, size: 20),
                              onPressed: () => playDownloadGroup(
                                ref,
                                group,
                                DownloadsSort.newest,
                                shuffle: true,
                              ),
                            ),
                            IconButton(
                              tooltip: l10n.addToQueue,
                              icon: const Icon(LucideIcons.listMusic, size: 20),
                              onPressed: () => enqueueDownloadGroup(
                                context,
                                ref,
                                group,
                                DownloadsSort.newest,
                              ),
                            ),
                            if (group.isCollection)
                              IconButton(
                                tooltip: l10n.more,
                                icon: const Icon(
                                  LucideIcons.ellipsisVertical,
                                  size: 20,
                                ),
                                onPressed: () => showDownloadGroupMenu(
                                  context,
                                  ref,
                                  group,
                                  DownloadsSort.newest,
                                  omitBarActions: true,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            sliver: const SliverToBoxAdapter(child: Divider(height: 1)),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              8,
              horizontalPadding,
              MediaQuery.of(context).padding.bottom + 24,
            ),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => _CompletedTrackTile(
                  download: tracks[index],
                  trackNumber: index + 1,
                  onTap: () => playDownloadGroup(
                    ref,
                    group,
                    DownloadsSort.newest,
                    startIndex: index,
                  ),
                ),
                childCount: tracks.length,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DownloadsUtilityRail extends ConsumerWidget {
  final List<DownloadGroup> allGroups;
  final List<DownloadGroup> filteredGroups;
  final DownloadsNavTab selectedTab;
  final DownloadsSort sort;

  const _DownloadsUtilityRail({
    required this.allGroups,
    required this.filteredGroups,
    required this.selectedTab,
    required this.sort,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final totalTracks = allGroups.fold<int>(
      0,
      (sum, g) => sum + g.tracks.length,
    );
    final totalBytes = allGroups.fold<int>(0, (sum, g) => sum + g.totalBytes);
    final breakdown = summarizeDownloadsByCategory(allGroups);
    final labelStyle = theme.textTheme.bodySmall?.copyWith(
      color: cs.onSurfaceVariant,
    );
    final showShuffle =
        filteredGroups.isNotEmpty &&
        selectedTab != DownloadsNavTab.podcasts &&
        selectedTab != DownloadsNavTab.active;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        if (showShuffle) ...[
          FilledButton.tonalIcon(
            onPressed: () => playAllDownloads(
              ref,
              filteredGroups,
              sort,
              shuffle: true,
              excludePodcasts: true,
            ),
            icon: const Icon(LucideIcons.shuffle, size: 16),
            label: Text(l10n.shuffle),
          ),
          const SizedBox(height: 20),
        ],
        if (allGroups.isNotEmpty) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.downloadsStorageBreakdown,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (totalBytes > 0)
                Text(
                  formatDownloadBytes(totalBytes),
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(l10n.downloadsStats(totalTracks), style: labelStyle),
          if (totalBytes > 0 && breakdown.isNotEmpty) ...[
            const SizedBox(height: 10),
            _StorageStackedBar(totalBytes: totalBytes, breakdown: breakdown),
          ],
          if (breakdown.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final entry in breakdown)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _storageSegmentColor(cs, entry.category),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        downloadFilterCategoryLabel(l10n, entry.category),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: labelStyle,
                      ),
                    ),
                    Text(
                      entry.totalBytes > 0
                          ? formatDownloadBytes(entry.totalBytes)
                          : '${entry.trackCount}',
                      style: labelStyle?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
          ],
        ],
        if (Platform.isLinux) ...[
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => openDownloadFolderOnDesktop(context, ref),
            icon: const Icon(LucideIcons.folderOpen, size: 16),
            label: Text(l10n.openDownloadFolder),
          ),
        ],
      ],
    );
  }
}

class _CompletedTrackTile extends ConsumerWidget {
  final DownloadModel download;
  final VoidCallback onTap;
  final int? trackNumber;
  final bool dense;

  const _CompletedTrackTile({
    required this.download,
    required this.onTap,
    this.trackNumber,
    this.dense = false,
  });

  void _openMenu(BuildContext context, WidgetRef ref) {
    final rootContext = Navigator.of(context, rootNavigator: true).context;
    ContextMenuSheet.showForSong(
      context,
      videoId: download.videoId,
      title: download.title,
      artist: download.artist,
      artistsJson: download.artistsJson,
      thumbnailUrl: download.thumbnailUrl,
      isVideo: download.isVideo,
      isExplicit: download.isExplicit,
      albumName: download.collectionType == 'album'
          ? download.collectionName
          : null,
      albumId: download.collectionType == 'album'
          ? download.collectionId
          : null,
      onDeleteDownload: () =>
          confirmDeleteSingleDownload(rootContext, ref, download),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    final subtitleParts = [
      download.artist,
      if (download.fileSize != null) formatDownloadBytes(download.fileSize),
      if (download.downloadedAt != null)
        MaterialLocalizations.of(context)
            .formatMediumDate(download.downloadedAt!),
    ];

    final leading = trackNumber != null
        ? SizedBox(
            width: 28,
            child: Center(
              child: Text(
                '$trackNumber',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        : ThumbnailWidget(
            imageUrl: download.thumbnailUrl,
            size: dense ? 40 : 48,
            shape: ThumbnailShape.rounded,
          );

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onSecondaryTap: () => _openMenu(context, ref),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        leading: leading,
        title: RichText(
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          text: TextSpan(
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
            children: [
              if (download.isExplicit)
                const WidgetSpan(
                  child: Padding(
                    padding: EdgeInsets.only(right: 6.0),
                    child: ExplicitBadge(),
                  ),
                  alignment: PlaceholderAlignment.middle,
                ),
              TextSpan(text: download.title),
            ],
          ),
        ),
        subtitle: Text(
          subtitleParts.join(' · '),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: IconButton(
          tooltip: l10n.more,
          icon: Icon(
            LucideIcons.ellipsisVertical,
            color: theme.colorScheme.onSurfaceVariant,
            size: 18,
          ),
          onPressed: () => _openMenu(context, ref),
        ),
        onTap: onTap,
        onLongPress: () => _openMenu(context, ref),
      ),
    );
  }
}

class DownloadsSortMenu extends ConsumerWidget {
  final DownloadsSort currentSort;

  /// Icon trigger for compact viewports where the label does not fit.
  final bool iconOnly;

  const DownloadsSortMenu({
    super.key,
    required this.currentSort,
    this.iconOnly = false,
  });

  Map<DownloadsSort, String> _options(AppLocalizations l10n) => {
    DownloadsSort.newest: l10n.sortNewest,
    DownloadsSort.title: l10n.sortByTitle,
    DownloadsSort.largest: l10n.sortBySize,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final label = _options(l10n)[currentSort]!;
    final isMobile = isCompactShell(MediaQuery.sizeOf(context));
    final labelStyle = Theme.of(context).textTheme.labelLarge?.copyWith(
      color: Theme.of(context).colorScheme.primary,
      fontWeight: FontWeight.w600,
    );

    if (iconOnly) {
      return PopupMenuButton<DownloadsSort>(
        tooltip: l10n.sortDownloads,
        initialValue: currentSort,
        onSelected: (value) =>
            ref.read(downloadsSortProvider.notifier).update(value),
        itemBuilder: (context) => [
          for (final entry in _options(l10n).entries)
            PopupMenuItem<DownloadsSort>(
              value: entry.key,
              child: Text(entry.value),
            ),
        ],
        icon: Icon(
          LucideIcons.arrowUpDown,
          size: 18,
          color: Theme.of(context).colorScheme.primary,
        ),
      );
    }

    if (isMobile) {
      return TextButton.icon(
        onPressed: () => _showSortBottomSheet(context, ref),
        icon: const Icon(LucideIcons.arrowUpDown, size: 16),
        label: Text(label, style: labelStyle),
      );
    }

    return PopupMenuButton<DownloadsSort>(
      tooltip: l10n.sortDownloads,
      initialValue: currentSort,
      onSelected: (value) =>
          ref.read(downloadsSortProvider.notifier).update(value),
      itemBuilder: (context) => [
        for (final entry in _options(l10n).entries)
          PopupMenuItem<DownloadsSort>(
            value: entry.key,
            child: Text(entry.value),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(LucideIcons.arrowUpDown, size: 16),
            const SizedBox(width: 8),
            Text(label, style: labelStyle),
          ],
        ),
      ),
    );
  }

  void _showSortBottomSheet(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final options = _options(l10n);

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  l10n.sortBy,
                  style: Theme.of(sheetContext).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              const Divider(height: 1),
              RadioGroup<DownloadsSort>(
                groupValue: currentSort,
                onChanged: (value) {
                  if (value == null) return;
                  ref.read(downloadsSortProvider.notifier).update(value);
                  Navigator.pop(sheetContext);
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final entry in options.entries)
                      ListTile(
                        leading: Icon(
                          entry.key == currentSort ? LucideIcons.check : null,
                          color: Theme.of(sheetContext).colorScheme.primary,
                        ),
                        title: Text(
                          entry.value,
                          style: TextStyle(
                            fontWeight: entry.key == currentSort
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: entry.key == currentSort
                                ? Theme.of(sheetContext).colorScheme.primary
                                : null,
                          ),
                        ),
                        trailing: Radio<DownloadsSort>(value: entry.key),
                        onTap: () {
                          ref
                              .read(downloadsSortProvider.notifier)
                              .update(entry.key);
                          Navigator.pop(sheetContext);
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}

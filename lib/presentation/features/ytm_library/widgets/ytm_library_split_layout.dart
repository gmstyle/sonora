import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../providers/connectivity_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../shared/widgets/facet_wide_scaffold.dart';
import '../../../shared/widgets/scale_button.dart';
import '../../../shared/widgets/ytm_logo_icon.dart';
import '../providers/ytm_library_provider.dart';
import '../widgets/create_ytm_playlist_dialog.dart';
import '../widgets/ytm_library_body.dart';

IconData _chipIconFor(String browseId) {
  return switch (browseId) {
    feMusicLikedPlaylists => LucideIcons.listMusic,
    feMusicLikedVideos => LucideIcons.music,
    feMusicLikedAlbums => LucideIcons.disc,
    feMusicLibraryArtists || feMusicLibrarySubscriptions => LucideIcons.users,
    feMusicLibraryPodcasts => LucideIcons.mic,
    feMusicHistory => LucideIcons.history,
    _ => LucideIcons.tag,
  };
}

/// Shared Tablet (600-1199) and Wide (>= 1200) split facet layout for YT Music.
class YtmLibrarySplitLayout extends ConsumerStatefulWidget {
  const YtmLibrarySplitLayout({super.key, this.embedded = false});

  final bool embedded;

  @override
  ConsumerState<YtmLibrarySplitLayout> createState() =>
      _YtmLibrarySplitLayoutState();
}

class _YtmLibrarySplitLayoutState extends ConsumerState<YtmLibrarySplitLayout> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Widget _navRow({
    required BuildContext context,
    required ThemeData theme,
    required bool isSelected,
    required IconData icon,
    required String title,
    required VoidCallback? onTap,
  }) {
    final fg = isSelected
        ? theme.colorScheme.primary
        : onTap == null
        ? theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.5)
        : theme.colorScheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: ScaleButton(
        onTap: onTap ?? () {},
        child: Container(
          decoration: BoxDecoration(
            color: isSelected
                ? theme.colorScheme.secondaryContainer.withValues(alpha: 0.4)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(icon, size: 20, color: fg),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? theme.colorScheme.primary
                        : onTap == null
                        ? theme.colorScheme.onSurface.withValues(alpha: 0.45)
                        : theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterRail(BuildContext context, {required bool isOffline}) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final feed = ref.watch(ytmLibraryFeedProvider);
    final hasSelectedChip = feed.chips.any((c) => c.isSelected);

    return SafeArea(
      top: !widget.embedded,
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!widget.embedded)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 16, 12),
              child: Row(
                children: [
                  const YtmLogoIcon(size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.ytmLibraryTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: FilledButton.tonalIcon(
              onPressed: isOffline
                  ? null
                  : () => CreateYtmPlaylistDialog.showCreate(context),
              icon: const Icon(LucideIcons.plus, size: 18),
              label: Text(l10n.ytmNewPlaylist),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                _navRow(
                  context: context,
                  theme: theme,
                  isSelected:
                      !hasSelectedChip &&
                      feed.selectedBrowseId == feMusicLibraryLanding,
                  icon: LucideIcons.layers,
                  title: l10n.ytmAll,
                  onTap: isOffline
                      ? null
                      : () => ref
                            .read(ytmLibraryFeedProvider.notifier)
                            .selectLanding(),
                ),
                for (final chip in feed.chips)
                  _navRow(
                    context: context,
                    theme: theme,
                    isSelected: chip.isSelected,
                    icon: _chipIconFor(chip.browseId),
                    title: chip.title,
                    onTap: isOffline
                        ? null
                        : () => ref
                              .read(ytmLibraryFeedProvider.notifier)
                              .selectChip(chip),
                  ),
                if (!feed.chips.any((c) => c.browseId == feMusicHistory))
                  _navRow(
                    context: context,
                    theme: theme,
                    isSelected: feed.selectedBrowseId == feMusicHistory,
                    icon: LucideIcons.history,
                    title: l10n.history,
                    onTap: isOffline
                        ? null
                        : () => ref
                              .read(ytmLibraryFeedProvider.notifier)
                              .selectBrowseId(feMusicHistory),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailPane(
    BuildContext context, {
    required bool wide,
    required bool isOffline,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final feed = ref.watch(ytmLibraryFeedProvider);
    final isGridView = ref.watch(
      settingsProvider.select((s) => s.isLibraryGridView),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              wide ? 0 : kTabletContentPadding,
              16,
              wide ? 0 : kTabletContentPadding,
              8,
            ),
            child: Row(
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 280),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: l10n.ytmFilterHint,
                      prefixIcon: const Icon(LucideIcons.search, size: 18),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(LucideIcons.x, size: 16),
                              onPressed: () {
                                _searchController.clear();
                                ref
                                    .read(ytmLibraryFeedProvider.notifier)
                                    .setSearchQuery('');
                                setState(() {});
                              },
                            ),
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    onChanged: (value) {
                      ref
                          .read(ytmLibraryFeedProvider.notifier)
                          .setSearchQuery(value);
                      setState(() {});
                    },
                  ),
                ),
                const Spacer(),
                if (feed.sortOptions.isNotEmpty)
                  PopupMenuButton<LibrarySortOption>(
                    tooltip: l10n.ytmSortBy,
                    enabled: !isOffline,
                    icon: const Icon(LucideIcons.arrowUpDown),
                    onSelected: (option) => ref
                        .read(ytmLibraryFeedProvider.notifier)
                        .selectSort(option),
                    itemBuilder: (_) => [
                      for (final option in feed.sortOptions)
                        PopupMenuItem<LibrarySortOption>(
                          value: option,
                          child: Row(
                            children: [
                              if (option.isSelected) ...[
                                Icon(
                                  LucideIcons.check,
                                  size: 16,
                                  color: cs.primary,
                                ),
                                const SizedBox(width: 8),
                              ],
                              Expanded(child: Text(option.title)),
                            ],
                          ),
                        ),
                    ],
                  ),
                IconButton(
                  tooltip: l10n.ytmRefresh,
                  icon: const Icon(LucideIcons.refreshCw),
                  onPressed: isOffline
                      ? null
                      : () =>
                            ref.read(ytmLibraryFeedProvider.notifier).refresh(),
                ),
                IconButton(
                  tooltip: isGridView ? l10n.viewList : l10n.viewGrid,
                  icon: Icon(
                    isGridView ? LucideIcons.list : LucideIcons.layoutGrid,
                  ),
                  onPressed: () => ref
                      .read(settingsProvider.notifier)
                      .setLibraryGridView(!isGridView),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: YtmLibraryBody(
            padding: EdgeInsets.symmetric(
              horizontal: wide ? 0 : kTabletContentPadding,
              vertical: 8,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isOffline = ref.watch(isOfflineProvider);
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= kExpandedBreakpoint;
    final filterRail = _buildFilterRail(context, isOffline: isOffline);
    final detail = _buildDetailPane(
      context,
      wide: isWide,
      isOffline: isOffline,
    );

    final Widget content;
    if (!isWide) {
      content = Row(
        children: [
          SizedBox(width: kFacetFilterRailWidth, child: filterRail),
          VerticalDivider(
            width: 1,
            color: Theme.of(context).colorScheme.outlineVariant
                .withValues(alpha: 0.4),
          ),
          Expanded(child: detail),
        ],
      );
    } else {
      content = FacetWideScaffold(filterRail: filterRail, child: detail);
    }

    if (widget.embedded) return content;

    return Scaffold(body: content);
  }
}

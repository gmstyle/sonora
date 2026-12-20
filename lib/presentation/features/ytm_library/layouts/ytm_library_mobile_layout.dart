import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../providers/connectivity_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../shared/widgets/mobile_shared_top_bar.dart';
import '../../../shared/widgets/ytm_logo_icon.dart';
import '../providers/ytm_library_provider.dart';
import '../widgets/create_ytm_playlist_dialog.dart';
import '../widgets/ytm_library_body.dart';

/// Compact / mobile layout for the YouTube Music library section.
class YtmLibraryMobileLayout extends ConsumerStatefulWidget {
  const YtmLibraryMobileLayout({super.key, this.embedded = false});

  final bool embedded;

  @override
  ConsumerState<YtmLibraryMobileLayout> createState() =>
      _YtmLibraryMobileLayoutState();
}

class _YtmLibraryMobileLayoutState
    extends ConsumerState<YtmLibraryMobileLayout> {
  final TextEditingController _searchController = TextEditingController();
  bool _showSearchBar = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final feed = ref.watch(ytmLibraryFeedProvider);
    final isGridView = ref.watch(
      settingsProvider.select((s) => s.isLibraryGridView),
    );
    final isOffline = ref.watch(isOfflineProvider);
    final hasSelectedChip = feed.chips.any((c) => c.isSelected);
    final useSharedBar =
        !widget.embedded && MobileTopBarScope.hasSharedTopBar(context);

    final actionButtons = <Widget>[
      IconButton(
        tooltip: l10n.search,
        icon: Icon(_showSearchBar ? LucideIcons.x : LucideIcons.search),
        onPressed: () {
          MobileTopBarScope.expand(context);
          setState(() {
            _showSearchBar = !_showSearchBar;
            if (!_showSearchBar) {
              _searchController.clear();
              ref.read(ytmLibraryFeedProvider.notifier).setSearchQuery('');
            }
          });
        },
      ),
      if (feed.sortOptions.isNotEmpty)
        PopupMenuButton<LibrarySortOption>(
          tooltip: l10n.ytmSortBy,
          icon: const Icon(LucideIcons.arrowUpDown),
          enabled: !isOffline,
          onSelected: (option) =>
              ref.read(ytmLibraryFeedProvider.notifier).selectSort(option),
          itemBuilder: (context) => [
            for (final option in feed.sortOptions)
              PopupMenuItem<LibrarySortOption>(
                value: option,
                child: Row(
                  children: [
                    if (option.isSelected) ...[
                      Icon(LucideIcons.check, size: 16, color: cs.primary),
                      const SizedBox(width: 8),
                    ],
                    Expanded(child: Text(option.title)),
                  ],
                ),
              ),
          ],
        ),
      IconButton(
        tooltip: isGridView ? l10n.viewList : l10n.viewGrid,
        icon: Icon(isGridView ? LucideIcons.list : LucideIcons.layoutGrid),
        onPressed: () =>
            ref.read(settingsProvider.notifier).setLibraryGridView(!isGridView),
      ),
      IconButton(
        tooltip: l10n.ytmNewPlaylist,
        icon: const Icon(LucideIcons.plus),
        onPressed: isOffline
            ? null
            : () => CreateYtmPlaylistDialog.showCreate(context),
      ),
    ];

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (useSharedBar) const MobileTopBarInset(),
        if (useSharedBar || widget.embedded)
          Padding(
            padding: const EdgeInsets.only(
              left: kCompactContentPadding,
              right: 4,
            ),
            child: Row(
              children: [
                const YtmLogoIcon(size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.ytmLibraryTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                ...actionButtons,
              ],
            ),
          ),
        if (_showSearchBar)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              kCompactContentPadding,
              0,
              kCompactContentPadding,
              8,
            ),
            child: TextField(
              controller: _searchController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: l10n.ytmFilterHint,
                prefixIcon: const Icon(LucideIcons.search, size: 18),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              onChanged: (value) => ref
                  .read(ytmLibraryFeedProvider.notifier)
                  .setSearchQuery(value),
            ),
          ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: kCompactContentPadding,
            ),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(l10n.ytmAll),
                  selected:
                      !hasSelectedChip &&
                      feed.selectedBrowseId == feMusicLibraryLanding,
                  onSelected: isOffline
                      ? null
                      : (_) {
                          MobileTopBarScope.expand(context);
                          ref
                              .read(ytmLibraryFeedProvider.notifier)
                              .selectLanding();
                        },
                ),
              ),
              for (final chip in feed.chips)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(chip.title),
                    selected: chip.isSelected,
                    onSelected: isOffline
                        ? null
                        : (_) {
                            MobileTopBarScope.expand(context);
                            ref
                                .read(ytmLibraryFeedProvider.notifier)
                                .selectChip(chip);
                          },
                  ),
                ),
              if (!feed.chips.any((c) => c.browseId == feMusicHistory))
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(l10n.history),
                    selected: feed.selectedBrowseId == feMusicHistory,
                    onSelected: isOffline
                        ? null
                        : (_) {
                            MobileTopBarScope.expand(context);
                            ref
                                .read(ytmLibraryFeedProvider.notifier)
                                .selectBrowseId(feMusicHistory);
                          },
                  ),
                ),
            ],
          ),
        ),
        const Expanded(
          child: YtmLibraryBody(
            padding: EdgeInsets.fromLTRB(
              kCompactContentPadding,
              8,
              kCompactContentPadding,
              16,
            ),
          ),
        ),
      ],
    );

    if (widget.embedded) return body;

    return Scaffold(
      appBar: useSharedBar
          ? null
          : AppBar(
              titleSpacing: kCompactContentPadding,
              title: Row(
                children: [
                  const YtmLogoIcon(size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.ytmLibraryTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              actions: actionButtons,
            ),
      body: body,
    );
  }
}

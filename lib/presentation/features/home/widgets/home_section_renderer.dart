import 'dart:async';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/player_colors.dart';
import '../../../../domain/models/library_models.dart';
import '../../../../l10n/app_localizations.dart';
import '../providers/home_provider.dart';
import '../../library/providers/library_provider.dart';

import '../../../shared/widgets/album_card.dart';
import '../../../shared/widgets/release_card.dart';
import '../../../shared/widgets/playlist_card.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import '../../../shared/widgets/song_card.dart';
import '../../../shared/widgets/song_tile.dart';
import '../../../shared/widgets/thumbnail_widget.dart';
import '../../../shared/widgets/hover_carousel_arrows.dart';
import '../../../shared/widgets/scale_button.dart';
import '../../../shared/widgets/smart_mix_card.dart';
import '../../../shared/widgets/context_menu_sheet.dart';
import '../../../shared/utils/history_actions.dart';
import '../../../shared/widgets/error_retry_widget.dart';
import '../../../shared/widgets/shelf_card_layout.dart';
import '../layouts/home_layout_metrics.dart';
import '../../../../core/utils/artists_utils.dart';

/// True when async list data is loaded and non-empty (loading/error → false).
bool asyncListHasContent<T>(AsyncValue<List<T>> async) {
  return async.when(
    data: (list) => list.isNotEmpty,
    loading: () => false,
    error: (_, _) => false,
  );
}

/// True when a history/recent-items async value has displayable rows.
bool asyncHistoryHasContent(AsyncValue async) {
  return async.when(
    data: (history) => history.isNotEmpty,
    loading: () => false,
    error: (_, _) => false,
  );
}

class HomeShimmer extends StatelessWidget {
  final HomeLayoutMetrics metrics;

  /// Reserves the pinned chip row when it is showing in the app bar.
  final bool reserveChipBar;

  /// Reserves top toolbar + status-bar padding when rendered outside a sliver.
  final bool reserveAppBar;

  const HomeShimmer({
    super.key,
    required this.metrics,
    this.reserveChipBar = false,
    this.reserveAppBar = true,
  });

  ShimmerLoading _homeShimmer(
    ShimmerVariant variant, {
    double? horizontalPadding,
    bool showHeader = false,
    double? sectionHeaderTop,
    double? sectionHeaderBottom,
  }) {
    return ShimmerLoading(
      variant: variant,
      cardWidth: metrics.cardWidth,
      horizontalPadding: horizontalPadding ?? metrics.horizontalPadding,
      heroHeight: metrics.heroHeight,
      sideBySideQuickRow: metrics.useSideBySideQuickRow,
      zoneHeaderTop: metrics.zoneHeaderTop,
      zoneHeaderBottom: metrics.zoneHeaderBottom,
      zoneGap: metrics.zoneGap,
      avatarSize: metrics.artistAvatarSize,
      gridColumns: metrics.albumGridColumns,
      gridItemCount: metrics.albumGridMaxItems,
      gridSpacing: metrics.albumGridSpacing,
      viewportFraction: metrics.heroViewportFraction,
      showHeader: showHeader,
      sectionHeaderTop: sectionHeaderTop ?? 12,
      sectionHeaderBottom: sectionHeaderBottom ?? 6,
    );
  }

  @override
  Widget build(BuildContext context) {
    final chipBar = reserveChipBar ? HomeChipsBar.height : 0.0;
    final topPadding = reserveAppBar
        ? MediaQuery.of(context).padding.top + kToolbarHeight + chipBar
        : 4.0;
    final editorialHeaderTop = metrics.zoneGap;
    final editorialHeaderBottom = metrics.zoneHeaderBottom;
    final artists = metrics.useSideBySideArtists
        ? Padding(
            padding: EdgeInsets.symmetric(
              horizontal: metrics.horizontalPadding,
            ),
            child: Row(
              key: const Key('home-shimmer-artists'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _homeShimmer(
                    ShimmerVariant.artistShelf,
                    horizontalPadding: 0,
                  ),
                ),
                SizedBox(width: metrics.zoneGap),
                Expanded(
                  child: _homeShimmer(
                    ShimmerVariant.artistShelf,
                    horizontalPadding: 0,
                  ),
                ),
              ],
            ),
          )
        : KeyedSubtree(
            key: const Key('home-shimmer-artists'),
            child: _homeShimmer(ShimmerVariant.artistShelf),
          );
    return ListView(
      shrinkWrap: !reserveAppBar,
      physics: reserveAppBar ? null : const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.only(top: topPadding + 8, bottom: 16),
      children: [
        KeyedSubtree(
          key: const Key('home-shimmer-quick'),
          child: _homeShimmer(ShimmerVariant.homeQuickRow),
        ),
        KeyedSubtree(
          key: const Key('home-shimmer-music'),
          child: _homeShimmer(ShimmerVariant.zoneHeader),
        ),
        _homeShimmer(ShimmerVariant.section),
        artists,
        metrics.useLikedAlbumsGrid
            ? _homeShimmer(ShimmerVariant.mediaGrid)
            : _homeShimmer(ShimmerVariant.section),
        KeyedSubtree(
          key: const Key('home-shimmer-explore'),
          child: _homeShimmer(ShimmerVariant.zoneHeader),
        ),
        _homeShimmer(ShimmerVariant.exploreChips),
        _homeShimmer(ShimmerVariant.section),
        _homeShimmer(ShimmerVariant.section),
        KeyedSubtree(
          key: const Key('home-shimmer-discover'),
          child: _homeShimmer(ShimmerVariant.zoneHeader),
        ),
        KeyedSubtree(
          key: const Key('home-shimmer-hero'),
          child: _homeShimmer(
            ShimmerVariant.hero,
            showHeader: true,
            sectionHeaderTop: editorialHeaderTop,
            sectionHeaderBottom: editorialHeaderBottom,
          ),
        ),
        _homeShimmer(ShimmerVariant.section),
        if (!metrics.useSideBySideArtists)
          _homeShimmer(ShimmerVariant.artistShelf),
        _homeShimmer(
          ShimmerVariant.section,
          sectionHeaderTop: editorialHeaderTop,
          sectionHeaderBottom: editorialHeaderBottom,
        ),
        _homeShimmer(
          ShimmerVariant.section,
          sectionHeaderTop: editorialHeaderTop,
          sectionHeaderBottom: editorialHeaderBottom,
        ),
      ],
    );
  }
}

class HomeEditorialLoading extends StatelessWidget {
  final HomeLayoutMetrics metrics;

  const HomeEditorialLoading({super.key, required this.metrics});

  ShimmerLoading _sectionShimmer() {
    return ShimmerLoading(
      variant: ShimmerVariant.section,
      cardWidth: metrics.cardWidth,
      horizontalPadding: metrics.horizontalPadding,
      sectionHeaderTop: metrics.zoneGap,
      sectionHeaderBottom: metrics.zoneHeaderBottom,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [_sectionShimmer(), _sectionShimmer(), _sectionShimmer()],
    );
  }
}

/// Shelves for the pinned home chip.
///
/// [chipFeed] is the whole page under a selected chip: loading replaces the
/// previous mood instead of keeping it on screen. The unselected feed uses
/// the same shelves as the tail of All, with no zone title.
class HomeFeedShelves extends ConsumerWidget {
  final HomeLayoutMetrics metrics;
  final bool chipFeed;
  final bool excludeNewReleases;
  final bool excludeTrending;
  final String? trendingPlaylistId;

  const HomeFeedShelves({
    super.key,
    required this.metrics,
    this.chipFeed = false,
    this.excludeNewReleases = false,
    this.excludeTrending = false,
    this.trendingPlaylistId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editorialAsync = ref.watch(homeEditorialSectionsProvider);
    final l10n = AppLocalizations.of(context)!;

    if (editorialAsync.isLoading) {
      return chipFeed
          ? HomeEditorialLoading(metrics: metrics)
          : const SizedBox.shrink();
    }
    if (editorialAsync.hasError) {
      if (!chipFeed) return const SizedBox.shrink();
      return Padding(
        padding: EdgeInsets.symmetric(
          horizontal: metrics.horizontalPadding,
          vertical: 16,
        ),
        child: ErrorRetryWidget(
          message: l10n.failedToLoadHomeFeed,
          onRetry: () => ref.invalidate(homeEditorialSectionsProvider),
        ),
      );
    }

    final sections = (editorialAsync.value ?? const <HomeSection>[]).where((
      section,
    ) {
      if (section.contents.isEmpty) return false;
      if (!chipFeed) {
        if (excludeNewReleases &&
            isNewReleasesSection(section, localizedTitle: l10n.newReleases)) {
          return false;
        }
        if (excludeTrending &&
            isTrendingSection(
              section,
              trendingPlaylistId: trendingPlaylistId,
              localizedTitle: l10n.trending,
            )) {
          return false;
        }
      }
      return true;
    }).toList();
    if (sections.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        for (var i = 0; i < sections.length; i++)
          HomeSectionRow(
            section: sections[i],
            isFirst:
                chipFeed && i == 0 && _sectionUsesHeroCarousel(sections[i]),
            metrics: metrics,
            onShowAll: _browseCallback(context, sections[i]),
          ),
      ],
    );
  }

  VoidCallback? _browseCallback(BuildContext context, HomeSection section) {
    if (section.browseId == null) return null;
    return () {
      final titleEncoded = Uri.encodeComponent(section.title);
      final paramsEncoded = section.browseParams != null
          ? '&params=${section.browseParams}'
          : '';
      context.push(
        '/browse-section/${section.browseId}?title=$titleEncoded$paramsEncoded',
      );
    };
  }
}

class HomeContinueListening extends ConsumerWidget {
  final AsyncValue historyAsync;
  final double thumbnailSize;
  final double horizontalPadding;
  final bool showHeader;
  final int maxItems;

  /// When history has loaded empty, show the continue-listening card
  /// instead of removing the column.
  final bool placeholderWhenEmpty;

  const HomeContinueListening(
    this.historyAsync, {
    super.key,
    this.thumbnailSize = 48,
    this.horizontalPadding = 16,
    this.showHeader = true,
    this.maxItems = 5,
    this.placeholderWhenEmpty = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isIt = Localizations.localeOf(context).languageCode == 'it';
    final showAllLabel = isIt ? 'Vedi tutto' : 'Show all';

    return historyAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (history) {
        if (history.isEmpty) {
          if (!placeholderWhenEmpty) return const SizedBox.shrink();
          return _HomeContinuePlaceholder(horizontalPadding: horizontalPadding);
        }
        final items = history.take(maxItems).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showHeader)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  8,
                  horizontalPadding,
                  8,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        AppLocalizations.of(context)!.continueListening,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        ref
                            .read(libraryActiveTabProvider.notifier)
                            .update(LibraryTab.history);
                        context.go('/library');
                      },
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            showAllLabel,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            LucideIcons.chevronRight,
                            size: 14,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              child: Column(
                children: [
                  for (final item in items)
                    Builder(
                      builder: (context) {
                        final l10n = AppLocalizations.of(context)!;
                        final historyItem = item is HistoryModel ? item : null;
                        final isEpisode = historyItem?.contentType == 'episode';
                        void removeSingle() {
                          if (historyItem == null) return;
                          unawaited(
                            removeHistoryEntriesWithFeedback(ref, l10n, [
                              historyItem,
                            ]),
                          );
                        }

                        return SongTile(
                          videoId: item.videoId,
                          title: item.title,
                          artist: item.artist,
                          thumbnailUrl: item.thumbnailUrl,
                          duration: item.duration,
                          isVideo: item.isVideo ?? false,
                          isExplicit: item.isExplicit ?? false,
                          playCount: item.playCount?.toString(),
                          elevated: true,
                          onRemoveFromHistory: historyItem != null
                              ? removeSingle
                              : null,
                          onTap: isEpisode
                              ? () => context.push('/episode/${item.videoId}')
                              : null,
                          onLongPress: isEpisode && historyItem != null
                              ? () => ContextMenuSheet.showForEpisode(
                                  context,
                                  videoId: historyItem.videoId,
                                  name: historyItem.title,
                                  podcastName: historyItem.artist,
                                  podcastBrowseId: historyItem.podcastBrowseId,
                                  thumbnailUrl: historyItem.thumbnailUrl,
                                  onRemoveFromHistory: removeSingle,
                                )
                              : null,
                        );
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }
}

/// Quiet stand-in for the continue column before the first play.
class _HomeContinuePlaceholder extends StatelessWidget {
  final double horizontalPadding;

  const _HomeContinuePlaceholder({required this.horizontalPadding});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            8,
            horizontalPadding,
            8,
          ),
          child: Text(
            l10n.continueListening,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: Card(
            key: const Key('home-continue-placeholder'),
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(LucideIcons.history, color: scheme.onSurfaceVariant),
                  const SizedBox(height: 12),
                  Text(
                    l10n.noListeningHistoryHint,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => context.go('/search'),
                    child: Text(l10n.goToSearch),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

bool _sectionUsesHeroCarousel(HomeSection section) {
  if (section.contents.isEmpty) return false;
  final first = section.contents.first;
  return first is AlbumDetailed || first is PlaylistDetailed;
}

double _sectionCarouselHeight(
  HomeSection section, {
  required bool isFirst,
  required HomeLayoutMetrics metrics,
}) {
  if (isFirst) return metrics.heroHeight;
  if (section.contents.isNotEmpty &&
      section.contents.first is EpisodeDetailed) {
    return HomeLayoutMetrics.episodeShelfHeight;
  }
  return metrics.carouselShelfHeight;
}

class HomeSectionRow extends ConsumerWidget {
  final HomeSection section;
  final bool isFirst;
  final HomeLayoutMetrics metrics;
  final VoidCallback? onShowAll;

  const HomeSectionRow({
    super.key,
    required this.section,
    this.isFirst = false,
    required this.metrics,
    this.onShowAll,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (section.contents.isEmpty) return const SizedBox.shrink();

    final useHero = isFirst && _sectionUsesHeroCarousel(section);
    final carouselHeight = _sectionCarouselHeight(
      section,
      isFirst: useHero,
      metrics: metrics,
    );

    final isIt = Localizations.localeOf(context).languageCode == 'it';
    final showAllLabel = isIt ? 'Vedi tutto' : 'Show all';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: metrics.sectionPadding,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  section.title,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              if (onShowAll != null)
                TextButton(
                  onPressed: onShowAll,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        showAllLabel,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        LucideIcons.chevronRight,
                        size: 14,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        SizedBox(
          height: carouselHeight,
          child: useHero
              ? _HeroCarousel(
                  items: section.contents,
                  viewportFraction: metrics.heroViewportFraction,
                  heroHeight: carouselHeight,
                )
              : _HorizontalCardRow(
                  items: section.contents,
                  metrics: metrics,
                  shelfId: section.shelfId,
                ),
        ),
      ],
    );
  }
}

class _HeroCarousel extends StatefulWidget {
  final List<dynamic> items;
  final double viewportFraction;
  final double heroHeight;

  const _HeroCarousel({
    required this.items,
    this.viewportFraction = 0.85,
    this.heroHeight = 160,
  });

  @override
  State<_HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<_HeroCarousel> {
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: widget.viewportFraction);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HoverCarouselArrows(
      controller: _pageController,
      scrollAmount: 600.0,
      child: PageView.builder(
        controller: _pageController,
        padEnds: false,
        itemCount: widget.items.length,
        itemBuilder: (context, index) {
          final item = widget.items[index];
          return Padding(
            padding: EdgeInsets.only(
              left: index == 0 ? 16 : 8,
              right: index == widget.items.length - 1 ? 16 : 8,
            ),
            child: _buildItem(context, item),
          );
        },
      ),
    );
  }

  Widget _buildItem(BuildContext context, dynamic item) {
    if (item is AlbumDetailed) {
      return _HeroCard(
        thumbnailUrl: item.thumbnails.isNotEmpty
            ? item.thumbnails.last.url
            : null,
        title: item.name,
        subtitle: displayArtists(item.artists),
        heroHeight: widget.heroHeight,
        onTap: () => context.push('/album/${item.albumId}'),
      );
    }
    if (item is PlaylistDetailed) {
      return _HeroCard(
        thumbnailUrl: item.thumbnails.isNotEmpty
            ? item.thumbnails.last.url
            : null,
        title: item.name,
        subtitle: displayArtists(item.artists),
        heroHeight: widget.heroHeight,
        onTap: () => context.push('/playlist/${item.playlistId}'),
      );
    }
    return const SizedBox.shrink();
  }
}

class _HeroCard extends StatelessWidget {
  final String? thumbnailUrl;
  final String title;
  final String? subtitle;
  final double heroHeight;
  final VoidCallback onTap;

  const _HeroCard({
    required this.thumbnailUrl,
    required this.title,
    this.subtitle,
    this.heroHeight = 160,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isCompact = heroHeight <= 180;

    final thumbnailSize = isCompact ? heroHeight - 24 : heroHeight - 32;
    final gap = isCompact ? 12.0 : 20.0;
    final playBtnSize = isCompact ? 36.0 : 44.0;
    final playIconSize = isCompact ? 16.0 : 20.0;

    return ScaleButton(
      onTap: onTap,
      child: Container(
        height: heroHeight,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.3),
            width: 1.0,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (thumbnailUrl != null && thumbnailUrl!.isNotEmpty)
              ThumbnailWidget(
                imageUrl: thumbnailUrl,
                size: heroHeight * 2,
                shape: ThumbnailShape.rounded,
              )
            else
              ColoredBox(color: colorScheme.surfaceContainerHigh),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    colorScheme.surface.withValues(alpha: 0.4),
                    colorScheme.surface.withValues(alpha: 0.92),
                  ],
                  stops: const [0.35, 0.65, 1.0],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(isCompact ? 12 : 16),
              child: Row(
                children: [
                  Hero(
                    tag: 'hero_art_$title',
                    child: ThumbnailWidget(
                      imageUrl: thumbnailUrl,
                      size: thumbnailSize.clamp(80, 140),
                      shape: ThumbnailShape.rounded,
                    ),
                  ),
                  SizedBox(width: gap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Spacer(),
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: isCompact ? 15 : 18,
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Container(
                            width: playBtnSize,
                            height: playBtnSize,
                            decoration: brandPlayDecoration(context),
                            child: Icon(
                              LucideIcons.play,
                              color: brandGlyphOnFill(context),
                              size: playIconSize,
                            ),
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
    );
  }
}

class _HorizontalCardRow extends StatefulWidget {
  final List<dynamic> items;
  final HomeLayoutMetrics metrics;
  final String? shelfId;

  const _HorizontalCardRow({
    required this.items,
    required this.metrics,
    this.shelfId,
  });

  @override
  State<_HorizontalCardRow> createState() => _HorizontalCardRowState();
}

class _HorizontalCardRowState extends State<_HorizontalCardRow> {
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HoverCarouselArrows(
      controller: _scrollController,
      scrollAmount: widget.metrics.cardWidth * 3,
      child: ListView.separated(
        key: widget.shelfId != null ? PageStorageKey(widget.shelfId) : null,
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(
          horizontal: widget.metrics.horizontalPadding,
        ),
        itemCount: widget.items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final item = widget.items[index];
          return _buildItem(context, item);
        },
      ),
    );
  }

  Widget _buildItem(BuildContext context, dynamic item) {
    final cardWidth = widget.metrics.cardWidth;

    if (item is SongDetailed) {
      return SongCard(
        videoId: item.videoId,
        thumbnailUrl: item.thumbnails.isNotEmpty
            ? item.thumbnails.last.url
            : null,
        title: item.name,
        artist: displayArtists(item.artists),
        duration: item.duration,
        playCount: item.playCount,
        artistId: primaryArtistId(item.artists),
        albumId: item.album?.albumId,
        artists: item.artists,
        cardWidth: cardWidth,
        isVideo: item.type == 'VIDEO',
        isExplicit: item.isExplicit,
        isPlayable: item.isPlayable,
      );
    }
    if (item is VideoDetailed) {
      return SongCard(
        videoId: item.videoId,
        thumbnailUrl: item.thumbnails.isNotEmpty
            ? item.thumbnails.last.url
            : null,
        title: item.name,
        artist: displayArtists(item.artists),
        duration: item.duration,
        cardWidth: cardWidth,
        isVideo: item.type == 'VIDEO',
        artistId: primaryArtistId(item.artists),
        artists: item.artists,
        isExplicit: item.isExplicit,
        isPlayable: item.isPlayable,
      );
    }
    if (item is AlbumDetailed) {
      return AlbumCard(
        albumId: item.albumId,
        name: item.name,
        artist: displayArtists(item.artists),
        artistId: primaryArtistId(item.artists),
        thumbnailUrl: item.thumbnails.isNotEmpty
            ? item.thumbnails.last.url
            : null,
        year: item.year,
        cardWidth: cardWidth,
        heroTag: 'home_section_album_${item.albumId}',
      );
    }
    if (item is PlaylistDetailed) {
      return PlaylistCard(
        playlistId: item.playlistId,
        name: item.name,
        artist: displayArtists(item.artists),
        thumbnailUrl: item.thumbnails.isNotEmpty
            ? item.thumbnails.last.url
            : null,
        cardWidth: cardWidth,
        heroTag: 'home_section_playlist_${item.playlistId}',
      );
    }
    if (item is PodcastDetailed) {
      return _PodcastHomeCard(
        browseId: item.browseId,
        name: item.name,
        author: item.author,
        thumbnailUrl: item.thumbnails.isNotEmpty
            ? item.thumbnails.last.url
            : null,
        cardWidth: cardWidth,
      );
    }
    if (item is EpisodeDetailed) {
      return _EpisodeHomeTile(episode: item, metrics: widget.metrics);
    }
    return const SizedBox.shrink();
  }
}

class _EpisodeHomeTile extends StatelessWidget {
  final EpisodeDetailed episode;
  final HomeLayoutMetrics metrics;

  const _EpisodeHomeTile({required this.episode, required this.metrics});

  @override
  Widget build(BuildContext context) {
    final height = HomeLayoutMetrics.episodeShelfHeight;
    const padding = EdgeInsets.all(8);
    final contentHeight = height - padding.vertical;
    final thumbSize = contentHeight;
    final thumbnailUrl = episode.thumbnails.isNotEmpty
        ? episode.thumbnails.last.url
        : null;
    final colorScheme = Theme.of(context).colorScheme;
    final subtitle =
        episode.podcastName != null && episode.podcastName!.isNotEmpty
        ? episode.podcastName!
        : (episode.date != null && episode.date!.isNotEmpty
              ? episode.date!
              : null);

    return ScaleButton(
      onTap: () => context.push('/episode/${episode.videoId}'),
      child: SizedBox(
        width: metrics.episodeTileWidth,
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: padding,
            child: Row(
              children: [
                ThumbnailWidget(
                  imageUrl: thumbnailUrl,
                  size: thumbSize,
                  shape: ThumbnailShape.rounded,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            episode.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w500),
                          ),
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PodcastHomeCard extends StatelessWidget {
  final String browseId;
  final String name;
  final String? author;
  final String? thumbnailUrl;
  final double cardWidth;

  const _PodcastHomeCard({
    required this.browseId,
    required this.name,
    this.author,
    this.thumbnailUrl,
    required this.cardWidth,
  });

  @override
  Widget build(BuildContext context) {
    return ScaleButton(
      onTap: () => context.push('/podcast/$browseId'),
      onLongPress: () => ContextMenuSheet.showForPodcast(
        context,
        browseId: browseId,
        name: name,
        author: author,
        thumbnailUrl: thumbnailUrl,
      ),
      child: ShelfCardLayout(
        cardWidth: cardWidth,
        coverBuilder: (size) => ThumbnailWidget(
          imageUrl: thumbnailUrl,
          size: size,
          shape: ThumbnailShape.rounded,
        ),
        textBlock: [
          const SizedBox(height: 8),
          Text(
            name,
            overflow: TextOverflow.ellipsis,
            maxLines: 2,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w500),
          ),
          if (author != null && author!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              author!,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class HomeYourPlaylists extends ConsumerWidget {
  final AsyncValue<List<dynamic>> playlistsAsync;
  final double cardWidth;
  final double horizontalPadding;

  const HomeYourPlaylists(
    this.playlistsAsync, {
    super.key,
    this.cardWidth = 140,
    this.horizontalPadding = 16,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return playlistsAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (playlists) {
        if (playlists.isEmpty) return const SizedBox.shrink();
        final height = cardWidth + HomeLayoutMetrics.shelfTextHeight;
        return _HomeCarouselSection(
          title: AppLocalizations.of(context)!.yourPlaylists,
          height: height,
          horizontalPadding: horizontalPadding,
          itemCount: playlists.length,
          itemBuilder: (context, index) {
            final item = playlists[index];
            if (item is LocalPlaylistModel) {
              return PlaylistCard(
                localPlaylistId: item.id,
                localPlaylist: item,
                name: item.name,
                artist: item.description,
                cardWidth: cardWidth,
                heroTag: 'home_playlist_${item.id}',
              );
            } else if (item is LikedPlaylistModel) {
              return PlaylistCard(
                playlistId: item.playlistId,
                name: item.name,
                thumbnailUrl: item.thumbnailUrl,
                cardWidth: cardWidth,
                heroTag: 'home_playlist_${item.playlistId}',
              );
            }
            return const SizedBox.shrink();
          },
          onShowAll: () {
            ref
                .read(libraryActiveTabProvider.notifier)
                .update(LibraryTab.playlists);
            context.go('/library');
          },
        );
      },
    );
  }
}

class HomeYourMixes extends ConsumerWidget {
  final double horizontalPadding;
  final bool showHeader;
  final bool compactGrid;
  final double maxCardWidth;

  const HomeYourMixes({
    super.key,
    this.horizontalPadding = 16,
    this.showHeader = true,
    this.compactGrid = false,
    this.maxCardWidth = kHomeMixCardMaxWidth,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final header = showHeader
        ? Padding(
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              12,
              horizontalPadding,
              6,
            ),
            child: Text(
              l10n.yourMixes,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          )
        : null;

    if (compactGrid) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ?header,
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: LayoutBuilder(
              builder: (context, constraints) {
                const gap = 8.0;
                const count = 3;
                final available = constraints.maxWidth;
                final natural = available.isFinite
                    ? (available - gap * (count - 1)) / count
                    : maxCardWidth;
                final cardWidth = natural.clamp(0.0, maxCardWidth);
                return Align(
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < count; i++) ...[
                        if (i > 0) const SizedBox(width: gap),
                        SmartMixCard(
                          type: SmartMixType.values[i],
                          cardWidth: cardWidth,
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      );
    }

    final cardWidth = 140.0;
    final height = cardWidth + HomeLayoutMetrics.shelfTextHeight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ?header,
        _HomeCarouselSection(
          title: l10n.yourMixes,
          height: height,
          horizontalPadding: horizontalPadding,
          showHeader: false,
          itemCount: 3,
          itemBuilder: (context, index) {
            final type = SmartMixType.values[index];
            return SmartMixCard(type: type, cardWidth: cardWidth);
          },
        ),
      ],
    );
  }
}

class HomeExplore extends StatelessWidget {
  final double horizontalPadding;
  final bool showTitle;
  final String? trendingPlaylistId;

  const HomeExplore({
    super.key,
    this.horizontalPadding = 16,
    this.showTitle = true,
    this.trendingPlaylistId,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final items = [
      (title: l10n.charts, route: '/charts', icon: LucideIcons.trophy),
      (title: l10n.moodsAndGenres, route: '/moods', icon: LucideIcons.palette),
      (
        title: l10n.newReleases,
        route: '/new-releases',
        icon: LucideIcons.disc3,
      ),
      if (trendingPlaylistId != null && trendingPlaylistId!.isNotEmpty)
        (
          title: l10n.trending,
          route: '/playlist/$trendingPlaylistId',
          icon: LucideIcons.trendingUp,
        ),
    ];

    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalPadding, 8, horizontalPadding, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showTitle)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                l10n.explore,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final item = items[index];
                return ActionChip(
                  avatar: Icon(item.icon, size: 18, color: colorScheme.primary),
                  label: Text(item.title),
                  onPressed: () => context.push(item.route),
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class HomeYourArtists extends ConsumerWidget {
  final AsyncValue<List<FollowedArtistModel>> artistsAsync;
  final double avatarSize;
  final double horizontalPadding;

  const HomeYourArtists(
    this.artistsAsync, {
    super.key,
    this.avatarSize = 64,
    this.horizontalPadding = 16,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return artistsAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (artists) {
        if (artists.isEmpty) return const SizedBox.shrink();
        final height = avatarSize + 36;
        return _HomeCarouselSection(
          title: AppLocalizations.of(context)!.yourArtists,
          height: height,
          horizontalPadding: horizontalPadding,
          itemCount: artists.length,
          itemBuilder: (context, index) {
            final artist = artists[index];
            return _HomeArtistAvatar(
              artistId: artist.artistId,
              name: artist.name,
              thumbnailUrl: artist.thumbnailUrl,
              avatarSize: avatarSize,
              heroTag: 'home_your_artists_${artist.artistId}',
            );
          },
          onShowAll: () {
            ref
                .read(libraryActiveTabProvider.notifier)
                .update(LibraryTab.artists);
            context.go('/library');
          },
        );
      },
    );
  }
}

class HomeLikedAlbums extends ConsumerWidget {
  final AsyncValue<List<LikedAlbumModel>> albumsAsync;
  final double cardWidth;
  final double horizontalPadding;
  final bool useGrid;
  final int gridColumns;
  final int gridMaxItems;
  final double gridSpacing;

  const HomeLikedAlbums(
    this.albumsAsync, {
    super.key,
    this.cardWidth = 140,
    this.horizontalPadding = 16,
    this.useGrid = false,
    this.gridColumns = 4,
    this.gridMaxItems = 8,
    this.gridSpacing = 12,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return albumsAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (albums) {
        if (albums.isEmpty) return const SizedBox.shrink();

        if (useGrid) {
          final gridAlbums = albums.take(gridMaxItems).toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _HomeSectionHeader(
                title: AppLocalizations.of(context)!.likedAlbumsHome,
                horizontalPadding: horizontalPadding,
                onShowAll: () {
                  ref
                      .read(libraryActiveTabProvider.notifier)
                      .update(LibraryTab.albums);
                  context.go('/library');
                },
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: _HomeAlbumGrid(
                  albums: gridAlbums,
                  columns: gridColumns,
                  spacing: gridSpacing,
                ),
              ),
              const SizedBox(height: 8),
            ],
          );
        }

        final height = cardWidth + HomeLayoutMetrics.shelfTextHeight;
        return _HomeCarouselSection(
          title: AppLocalizations.of(context)!.likedAlbumsHome,
          height: height,
          horizontalPadding: horizontalPadding,
          itemCount: albums.length,
          itemBuilder: (context, index) {
            final album = albums[index];
            return AlbumCard(
              albumId: album.albumId,
              name: album.name,
              artist: album.artistName,
              artistId: album.artistId,
              thumbnailUrl: album.thumbnailUrl,
              year: album.year,
              cardWidth: cardWidth,
              heroTag: 'home_liked_album_${album.albumId}',
            );
          },
          onShowAll: () {
            ref
                .read(libraryActiveTabProvider.notifier)
                .update(LibraryTab.albums);
            context.go('/library');
          },
        );
      },
    );
  }
}

class HomeNewReleases extends StatelessWidget {
  final AsyncValue<List<AlbumDetailed>> albumsAsync;
  final double cardWidth;
  final double horizontalPadding;

  const HomeNewReleases(
    this.albumsAsync, {
    super.key,
    this.cardWidth = 140,
    this.horizontalPadding = 16,
  });

  @override
  Widget build(BuildContext context) {
    return albumsAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (albums) {
        if (albums.isEmpty) return const SizedBox.shrink();
        final height = cardWidth + HomeLayoutMetrics.shelfTextHeight;
        return _HomeCarouselSection(
          title: AppLocalizations.of(context)!.newReleases,
          height: height,
          horizontalPadding: horizontalPadding,
          onShowAll: () => context.push('/new-releases'),
          itemCount: albums.length,
          itemBuilder: (context, index) {
            final album = albums[index];
            return ReleaseCard(
              albumId: album.albumId,
              name: album.name,
              artist: displayArtists(album.artists),
              artistId: primaryArtistId(album.artists),
              thumbnailUrl: album.thumbnails.isNotEmpty
                  ? album.thumbnails.last.url
                  : null,
              year: album.year,
              type: ReleaseType.album,
              cardWidth: cardWidth,
              badgeText: 'NEW',
              showArtist: true,
              heroTag: 'new_release_${album.albumId}',
            );
          },
        );
      },
    );
  }
}

class HomeTrending extends StatelessWidget {
  final AsyncValue<List<SongDetailed>> trendingAsync;
  final String? title;
  final String? playlistId;
  final double cardWidth;
  final double horizontalPadding;

  const HomeTrending(
    this.trendingAsync, {
    super.key,
    this.title,
    this.playlistId,
    this.cardWidth = 140,
    this.horizontalPadding = 16,
  });

  @override
  Widget build(BuildContext context) {
    return trendingAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (songs) {
        if (songs.isEmpty) return const SizedBox.shrink();
        final height = cardWidth + HomeLayoutMetrics.shelfTextHeight;
        final resolvedTitle = (title != null && title!.trim().isNotEmpty)
            ? title!.trim()
            : AppLocalizations.of(context)!.trending;
        return _HomeCarouselSection(
          title: resolvedTitle,
          height: height,
          horizontalPadding: horizontalPadding,
          onShowAll: playlistId != null && playlistId!.isNotEmpty
              ? () => context.push('/playlist/$playlistId')
              : null,
          itemCount: songs.length,
          itemBuilder: (context, index) {
            final song = songs[index];
            return SongCard(
              videoId: song.videoId,
              thumbnailUrl: song.thumbnails.isNotEmpty
                  ? song.thumbnails.last.url
                  : null,
              title: song.name,
              artist: displayArtists(song.artists),
              duration: song.duration,
              artistId: primaryArtistId(song.artists),
              albumId: song.album?.albumId,
              artists: song.artists,
              cardWidth: cardWidth,
              isVideo: song.type == 'VIDEO',
              isExplicit: song.isExplicit,
            );
          },
        );
      },
    );
  }
}

class HomeDiscover extends StatelessWidget {
  final AsyncValue<List<UpNextsDetails>> discoverAsync;
  final double cardWidth;
  final double horizontalPadding;

  const HomeDiscover(
    this.discoverAsync, {
    super.key,
    this.cardWidth = 140,
    this.horizontalPadding = 16,
  });

  @override
  Widget build(BuildContext context) {
    return discoverAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (suggestions) {
        if (suggestions.isEmpty) return const SizedBox.shrink();
        final height = cardWidth + HomeLayoutMetrics.shelfTextHeight;
        return _HomeCarouselSection(
          title: AppLocalizations.of(context)!.pickedForYou,
          height: height,
          horizontalPadding: horizontalPadding,
          itemCount: suggestions.length,
          itemBuilder: (context, index) {
            final song = suggestions[index];
            return SongCard(
              videoId: song.videoId,
              thumbnailUrl: song.thumbnails.isNotEmpty
                  ? song.thumbnails.last.url
                  : null,
              title: song.title,
              artist: displayArtists(song.artists),
              duration: song.duration,
              artistId: primaryArtistId(song.artists),
              albumId: song.album?.albumId,
              artists: song.artists,
              cardWidth: cardWidth,
              isVideo: song.type == 'VIDEO',
              isExplicit: song.isExplicit,
            );
          },
        );
      },
    );
  }
}

class HomeArtistsSimilarRow extends StatelessWidget {
  final AsyncValue<List<FollowedArtistModel>> artistsAsync;
  final AsyncValue<List<ArtistDetailed>> similarArtistsAsync;
  final double avatarSize;
  final double horizontalPadding;
  final double zoneGap;

  const HomeArtistsSimilarRow({
    super.key,
    required this.artistsAsync,
    required this.similarArtistsAsync,
    required this.avatarSize,
    required this.horizontalPadding,
    required this.zoneGap,
  });

  @override
  Widget build(BuildContext context) {
    final hasArtists = asyncListHasContent(artistsAsync);
    final hasSimilar = asyncListHasContent(similarArtistsAsync);

    if (!hasArtists && !hasSimilar) return const SizedBox.shrink();

    if (hasArtists && hasSimilar) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: HomeYourArtists(
                artistsAsync,
                avatarSize: avatarSize,
                horizontalPadding: 0,
              ),
            ),
            SizedBox(width: zoneGap),
            Expanded(
              child: HomeSimilarArtists(
                similarArtistsAsync,
                avatarSize: avatarSize,
                horizontalPadding: 0,
              ),
            ),
          ],
        ),
      );
    }

    if (hasArtists) {
      return HomeYourArtists(
        artistsAsync,
        avatarSize: avatarSize,
        horizontalPadding: horizontalPadding,
      );
    }

    return HomeSimilarArtists(
      similarArtistsAsync,
      avatarSize: avatarSize,
      horizontalPadding: horizontalPadding,
    );
  }
}

class HomeSimilarArtists extends StatelessWidget {
  final AsyncValue<List<ArtistDetailed>> artistsAsync;
  final double avatarSize;
  final double horizontalPadding;
  final bool showHeader;

  const HomeSimilarArtists(
    this.artistsAsync, {
    super.key,
    this.avatarSize = 64,
    this.horizontalPadding = 16,
    this.showHeader = true,
  });

  @override
  Widget build(BuildContext context) {
    return artistsAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (artists) {
        if (artists.isEmpty) return const SizedBox.shrink();
        final height = avatarSize + 36;
        return _HomeCarouselSection(
          title: AppLocalizations.of(context)!.similarArtistsHome,
          height: height,
          horizontalPadding: horizontalPadding,
          showHeader: showHeader,
          itemCount: artists.length,
          itemBuilder: (context, index) {
            final artist = artists[index];
            return _HomeArtistAvatar(
              artistId: artist.artistId,
              name: artist.name,
              thumbnailUrl: artist.thumbnails.isNotEmpty
                  ? artist.thumbnails.last.url
                  : null,
              avatarSize: avatarSize,
              heroTag: 'home_similar_artists_${artist.artistId}',
            );
          },
        );
      },
    );
  }
}

class _HomeArtistAvatar extends ConsumerWidget {
  final String artistId;
  final String name;
  final String? thumbnailUrl;
  final double avatarSize;
  final String? heroTag;

  const _HomeArtistAvatar({
    required this.artistId,
    required this.name,
    this.thumbnailUrl,
    required this.avatarSize,
    this.heroTag,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tag = heroTag ?? 'home_artist_$artistId';

    return ScaleButton(
      onTap: () =>
          context.push('/artist/$artistId?heroTag=${Uri.encodeComponent(tag)}'),
      onLongPress: () => ContextMenuSheet.showForArtist(
        context,
        artistId: artistId,
        name: name,
        thumbnailUrl: thumbnailUrl,
      ),
      child: SizedBox(
        width: avatarSize + 8,
        child: Column(
          children: [
            Hero(
              tag: tag,
              child: ThumbnailWidget(
                imageUrl: thumbnailUrl,
                size: avatarSize,
                shape: ThumbnailShape.circle,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              name,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeSectionHeader extends StatelessWidget {
  final String title;
  final double horizontalPadding;
  final VoidCallback? onShowAll;

  const _HomeSectionHeader({
    required this.title,
    required this.horizontalPadding,
    this.onShowAll,
  });

  @override
  Widget build(BuildContext context) {
    final isIt = Localizations.localeOf(context).languageCode == 'it';
    final showAllLabel = isIt ? 'Vedi tutto' : 'Show all';

    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalPadding, 12, horizontalPadding, 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          if (onShowAll != null)
            TextButton(
              onPressed: onShowAll,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    showAllLabel,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    LucideIcons.chevronRight,
                    size: 14,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _HomeAlbumGrid extends StatelessWidget {
  final List<LikedAlbumModel> albums;
  final int columns;
  final double spacing;

  const _HomeAlbumGrid({
    required this.albums,
    required this.columns,
    required this.spacing,
  });

  int get _columns => columns < 1 ? 1 : columns;

  double _cellWidth(double maxWidth) =>
      (maxWidth - (_columns - 1) * spacing) / _columns;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = _columns;
        final cellWidth = _cellWidth(constraints.maxWidth);
        final rows = <Widget>[];
        for (var i = 0; i < albums.length; i += columns) {
          final chunk = albums.skip(i).take(columns).toList();
          rows.add(
            Padding(
              padding: EdgeInsets.only(
                bottom: i + columns < albums.length ? spacing : 0,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var j = 0; j < chunk.length; j++) ...[
                    if (j > 0) SizedBox(width: spacing),
                    SizedBox(
                      width: cellWidth,
                      child: AlbumCard(
                        albumId: chunk[j].albumId,
                        name: chunk[j].name,
                        artist: chunk[j].artistName,
                        artistId: chunk[j].artistId,
                        thumbnailUrl: chunk[j].thumbnailUrl,
                        year: chunk[j].year,
                        cardWidth: cellWidth,
                        heroTag: 'home_liked_album_${chunk[j].albumId}',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rows,
        );
      },
    );
  }
}

class _HomeCarouselSection extends StatefulWidget {
  final String title;
  final double height;
  final double horizontalPadding;
  final bool showHeader;
  final int itemCount;
  final Widget Function(BuildContext, int) itemBuilder;
  final VoidCallback? onShowAll;

  const _HomeCarouselSection({
    required this.title,
    required this.height,
    this.horizontalPadding = 16,
    this.showHeader = true,
    required this.itemCount,
    required this.itemBuilder,
    this.onShowAll,
  });

  @override
  State<_HomeCarouselSection> createState() => _HomeCarouselSectionState();
}

class _HomeCarouselSectionState extends State<_HomeCarouselSection> {
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.itemCount == 0) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.showHeader)
          _HomeSectionHeader(
            title: widget.title,
            horizontalPadding: widget.horizontalPadding,
            onShowAll: widget.onShowAll,
          ),
        SizedBox(
          height: widget.height,
          child: HoverCarouselArrows(
            controller: _scrollController,
            scrollAmount: 300.0,
            child: ListView.separated(
              controller: _scrollController,
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(
                horizontal: widget.horizontalPadding,
              ),
              itemCount: widget.itemCount,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: widget.itemBuilder,
            ),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class HomeChipsBar extends ConsumerWidget implements PreferredSizeWidget {
  static const double height = 44;

  final double horizontalPadding;

  const HomeChipsBar({super.key, this.horizontalPadding = 16});

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resultAsync = ref.watch(homeBaseResultProvider);

    return resultAsync.when(
      loading: () => ShimmerLoading(
        variant: ShimmerVariant.chipsBar,
        horizontalPadding: horizontalPadding,
      ),
      error: (_, _) => const SizedBox.shrink(),
      data: (data) {
        final chips = data.chips;

        if (chips.isEmpty) return const SizedBox.shrink();

        return SizedBox(
          height: height,
          child: ListView.separated(
            primary: false,
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: 4,
            ),
            itemCount: chips.length + 1,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              if (index == 0) {
                final isTuttoSelected =
                    ref.watch(homeSelectedChipParamsProvider) == null;
                return ChoiceChip(
                  label: Text(AppLocalizations.of(context)!.all),
                  selected: isTuttoSelected,
                  showCheckmark: false,
                  side: BorderSide(
                    color: isTuttoSelected
                        ? Theme.of(context).colorScheme.primaryContainer
                        : Theme.of(context).colorScheme.outlineVariant,
                  ),
                  onSelected: (selected) {
                    if (selected) {
                      ref
                          .read(homeSelectedChipParamsProvider.notifier)
                          .update(null);
                    }
                  },
                );
              }

              final chip = chips[index - 1];
              final isSelected =
                  ref.watch(homeSelectedChipParamsProvider) == chip.params;

              return ChoiceChip(
                label: Text(chip.title),
                selected: isSelected,
                showCheckmark: false,
                side: BorderSide(
                  color: isSelected
                      ? Theme.of(context).colorScheme.primaryContainer
                      : Theme.of(context).colorScheme.outlineVariant,
                ),
                onSelected: (selected) {
                  if (selected) {
                    ref
                        .read(homeSelectedChipParamsProvider.notifier)
                        .update(chip.params);
                  } else {
                    ref
                        .read(homeSelectedChipParamsProvider.notifier)
                        .update(null);
                  }
                },
              );
            },
          ),
        );
      },
    );
  }
}

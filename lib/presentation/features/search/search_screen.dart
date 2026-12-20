import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../l10n/app_localizations.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/layout_breakpoints.dart';
import '../../shared/widgets/mobile_shared_top_bar.dart';
import '../../../core/extensions/stat_format.dart';

import '../../providers/player_provider.dart';
import '../../shared/widgets/album_card.dart';
import '../../shared/widgets/artist_card.dart';
import '../../shared/widgets/empty_state_widget.dart';
import '../../shared/widgets/error_retry_widget.dart';
import '../../shared/widgets/filter_chip_bar.dart';
import '../../shared/widgets/playlist_card.dart';
import '../../shared/widgets/collection_shimmer.dart';
import '../../shared/widgets/shimmer_loading.dart';
import '../../shared/widgets/thumbnail_widget.dart';
import '../../shared/widgets/explicit_badge.dart';
import 'providers/library_matches_provider.dart';
import 'providers/search_provider.dart';
import 'library_match_section.dart';
import 'library_matches.dart';
import '../../../core/utils/artists_utils.dart';
import '../../shared/widgets/facet_wide_scaffold.dart';
import 'search_suggestions_view.dart';
import 'search_wide_layout.dart';
import '../../providers/android_tv_provider.dart';
import '../tv/screens/tv_search_screen.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _searchController = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    ref.read(searchQueryProvider.notifier).update(query);
  }

  Future<void> _submitSearch(String query) async {
    final trimmed = query.trim();
    _searchController.text = trimmed;
    _searchController.selection = TextSelection.fromPosition(
      TextPosition(offset: trimmed.length),
    );
    ref.read(searchQueryProvider.notifier).update(trimmed);
    _focusNode.unfocus();
    await ref.read(activeSearchQueryProvider.notifier).submit(trimmed);
  }

  void _clearSearch() {
    MobileTopBarScope.expand(context);
    _searchController.clear();
    ref.read(searchQueryProvider.notifier).update('');
    ref.read(activeSearchQueryProvider.notifier).update('');
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(isAndroidTvProvider)) {
      return const TvSearchScreen();
    }
    final query = ref.watch(searchQueryProvider);
    final activeQuery = ref.watch(activeSearchQueryProvider);
    final l10n = AppLocalizations.of(context);
    final useSharedBar =
        isCompactShell(MediaQuery.sizeOf(context)) &&
        MobileTopBarScope.hasSharedTopBar(context);

    final searchField = SizedBox(
      height: 40,
      child: TextField(
        controller: _searchController,
        focusNode: _focusNode,
        autofocus: false,
        decoration: InputDecoration(
          hintText: l10n!.searchHint,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 0,
            horizontal: 16,
          ),
          prefixIcon: const Icon(LucideIcons.search, size: 20),
          // Keep suffix slot square so the spinner is not stretched oval
          // inside the 40px search field on compact widths.
          suffixIconConstraints: const BoxConstraints(
            minWidth: 40,
            minHeight: 40,
            maxWidth: 40,
            maxHeight: 40,
          ),
          suffixIcon: query.isNotEmpty
              ? IconButton(
                  icon: const Icon(LucideIcons.x, size: 20),
                  onPressed: _clearSearch,
                )
              : null,
        ),
        style: Theme.of(context).textTheme.bodyLarge,
        onChanged: _onSearchChanged,
        onSubmitted: _submitSearch,
      ),
    );

    if (useSharedBar) {
      return Scaffold(
        resizeToAvoidBottomInset: false,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const MobileTopBarInset(),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                kCompactContentPadding,
                6,
                8,
                6,
              ),
              child: Row(
                children: [
                  Expanded(child: searchField),
                  const SizedBox(width: 4),
                  const SearchOpenAskButton(),
                ],
              ),
            ),
            Expanded(child: _buildBody(query, activeQuery)),
          ],
        ),
      );
    }

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: searchField,
        actions: [
          if (MediaQuery.sizeOf(context).width < kWideContentBreakpoint)
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: SearchOpenAskButton(),
            ),
        ],
      ),
      body: _buildBody(query, activeQuery),
    );
  }

  Widget _buildBody(String query, String activeQuery) {
    final viewport = MediaQuery.sizeOf(context).width;
    final inFacet = viewport >= kExpandedBreakpoint;
    final showUtility = viewport >= kWideContentBreakpoint;

    final Widget center;
    if (query.isEmpty && activeQuery.isEmpty) {
      center = showUtility
          ? const SearchIdlePrompt()
          : SearchRecentSearches(onTapSearch: _submitSearch, inFacet: inFacet);
    } else if (query.isNotEmpty && query != activeQuery) {
      center = SearchSuggestionsView(
        query: query,
        onTapSuggestion: _submitSearch,
        onInsertSuggestion: (val) {
          _searchController.text = val;
          _searchController.selection = TextSelection.fromPosition(
            TextPosition(offset: val.length),
          );
          ref.read(searchQueryProvider.notifier).update(val);
          _focusNode.requestFocus();
        },
        onSelectItem: _focusNode.unfocus,
      );
    } else {
      center = _SearchResults(inFacet: inFacet);
    }

    if (!inFacet) return center;
    return SearchWideFacet(
      onTapSearch: _submitSearch,
      showUtility: showUtility,
      child: center,
    );
  }
}

class _SearchResults extends ConsumerWidget {
  final bool inFacet;

  const _SearchResults({this.inFacet = false});

  /// Page inset outside the wide facet scaffold. Compact stays 16; tablet
  /// uses [kTabletContentPadding]. The facet scaffold supplies its own inset.
  double _contentInset(BuildContext context) {
    if (inFacet) return 0;
    final width = MediaQuery.sizeOf(context).width;
    if (width >= kCompactBreakpoint) return kTabletContentPadding;
    return 16;
  }

  Widget _buildSectionHeader(
    BuildContext context, {
    required String title,
    VoidCallback? onSeeAll,
  }) {
    final inset = _contentInset(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(inset, 20, inset, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          if (onSeeAll != null)
            TextButton(
              onPressed: onSeeAll,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                AppLocalizations.of(context)!.showMore,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTopResultCard(
    BuildContext context,
    WidgetRef ref,
    SearchTopResult top,
  ) {
    final result = top.result;
    String title = '';
    String derivedSubtitle = '';
    String type = '';
    String? imageUrl;
    VoidCallback? onTap;
    bool isExplicit = false;
    bool isPlayable = true;

    if (result is SongDetailed) {
      title = result.name;
      derivedSubtitle = displayArtists(result.artists);
      type = AppLocalizations.of(context)!.songs;
      imageUrl = result.thumbnails.isNotEmpty
          ? result.thumbnails.last.url
          : null;
      isExplicit = result.isExplicit;
      isPlayable = result.isPlayable;
      onTap = isPlayable
          ? () => ref
                .read(playerStateProvider.notifier)
                .playVideoId(
                  result.videoId,
                  isVideo: result.type == 'VIDEO',
                  isExplicit: result.isExplicit,
                )
          : null;
    } else if (result is VideoDetailed) {
      title = result.name;
      derivedSubtitle = displayArtists(result.artists);
      type = AppLocalizations.of(context)!.videos;
      imageUrl = result.thumbnails.isNotEmpty
          ? result.thumbnails.last.url
          : null;
      isExplicit = result.isExplicit;
      isPlayable = result.isPlayable;
      onTap = isPlayable
          ? () => ref
                .read(playerStateProvider.notifier)
                .playVideoId(
                  result.videoId,
                  isVideo: result.type == 'VIDEO',
                  isExplicit: result.isExplicit,
                )
          : null;
    } else if (result is ArtistDetailed) {
      title = result.name;
      derivedSubtitle = result.monthlyListeners != null
          ? (stripYtLabel(result.monthlyListeners) ?? '')
          : '';
      type = AppLocalizations.of(context)!.searchArtists;
      imageUrl = result.thumbnails.isNotEmpty
          ? result.thumbnails.last.url
          : null;
      onTap = () => context.push('/artist/${result.artistId}');
    } else if (result is AlbumDetailed) {
      title = result.name;
      derivedSubtitle = displayArtists(result.artists);
      type = AppLocalizations.of(context)!.searchAlbums;
      imageUrl = result.thumbnails.isNotEmpty
          ? result.thumbnails.last.url
          : null;
      isExplicit = result.isExplicit;
      onTap = () => context.push('/album/${result.albumId}');
    } else if (result is PlaylistDetailed) {
      title = result.name;
      derivedSubtitle = displayArtists(result.artists);
      type = AppLocalizations.of(context)!.searchPlaylists;
      imageUrl = result.thumbnails.isNotEmpty
          ? result.thumbnails.last.url
          : null;
      isExplicit = result.isExplicit;
      onTap = () => context.push('/playlist/${result.playlistId}');
    } else if (result is PodcastDetailed) {
      title = result.name;
      derivedSubtitle = result.author ?? '';
      type = AppLocalizations.of(context)!.podcasts;
      imageUrl = result.thumbnails.isNotEmpty
          ? result.thumbnails.last.url
          : null;
      onTap = () => context.push('/podcast/${result.browseId}');
    } else if (result is EpisodeDetailed) {
      title = result.name;
      derivedSubtitle = [
        if (result.podcastName != null) result.podcastName!,
        if (result.date != null) result.date!,
      ].join(' · ');
      type = AppLocalizations.of(context)!.episodes;
      imageUrl = result.thumbnails.isNotEmpty
          ? result.thumbnails.last.url
          : null;
      onTap = () => context.push('/episode/${result.videoId}');
    } else if (result is ProfileDetailed) {
      title = result.name;
      derivedSubtitle = result.handle ?? '';
      type = AppLocalizations.of(context)!.profiles;
      imageUrl = result.thumbnails.isNotEmpty
          ? result.thumbnails.last.url
          : null;
      onTap = () => context.push('/user/${result.browseId}');
    }

    final rawSubtitle = top.subtitle?.trim();
    final subtitle = rawSubtitle != null && rawSubtitle.isNotEmpty
        ? rawSubtitle
        : derivedSubtitle;

    final bool isCircle = result is ArtistDetailed || result is ProfileDetailed;
    final scheme = Theme.of(context).colorScheme;

    final inset = _contentInset(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: inset, vertical: 8),
      child: Material(
        color: scheme.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.3)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: onTap,
              child: Opacity(
                opacity: isPlayable ? 1.0 : 0.45,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      ThumbnailWidget(
                        imageUrl: imageUrl,
                        size: 72,
                        shape: isCircle
                            ? ThumbnailShape.circle
                            : ThumbnailShape.rounded,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.secondaryContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                type,
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(
                                      color: scheme.onSecondaryContainer,
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (isExplicit) ...[
                                  const SizedBox(width: 6),
                                  const ExplicitBadge(),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              subtitle,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Icon(
                        !isPlayable
                            ? LucideIcons.ban
                            : (result is PodcastDetailed ||
                                      result is ProfileDetailed ||
                                      result is ArtistDetailed ||
                                      result is AlbumDetailed ||
                                      result is PlaylistDetailed
                                  ? LucideIcons.chevronRight
                                  : LucideIcons.playCircle),
                        size: isPlayable ? 36 : 28,
                        color: isPlayable
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (top.items.isNotEmpty) ...[
              Divider(
                height: 1,
                color: scheme.outlineVariant.withValues(alpha: 0.3),
              ),
              for (final item in top.items)
                ListTileTheme.merge(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  child: buildSearchResultTile(context, ref, item),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCardGrid(
    BuildContext context, {
    required int itemCount,
    required double childAspectRatio,
    required Widget Function(BuildContext context, int index, double cardWidth)
    itemBuilder,
  }) {
    final inset = _contentInset(context);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: inset),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const gap = 12.0;
          final columns = facetMediaColumnCount(constraints.maxWidth);
          final rawWidth =
              (constraints.maxWidth - gap * (columns - 1)) / columns;
          final cardWidth = rawWidth.isFinite && rawWidth > 0 ? rawWidth : 0.0;
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: gap,
              mainAxisSpacing: gap,
              childAspectRatio: childAspectRatio,
            ),
            itemCount: itemCount,
            itemBuilder: (context, index) =>
                itemBuilder(context, index, cardWidth),
          );
        },
      ),
    );
  }

  Widget _buildArtistsShelf(
    BuildContext context,
    List<ArtistDetailed> artists, {
    required bool dense,
  }) {
    final count = artists.length > 8 ? 8 : artists.length;
    if (dense) {
      return _buildCardGrid(
        context,
        itemCount: count,
        childAspectRatio: 0.78,
        itemBuilder: (context, idx, cardWidth) {
          final a = artists[idx];
          return ArtistCard(
            artistId: a.artistId,
            name: a.name,
            thumbnailUrl: a.thumbnails.isNotEmpty
                ? a.thumbnails.last.url
                : null,
            monthlyListeners: a.monthlyListeners,
            cardWidth: cardWidth,
          );
        },
      );
    }
    return SizedBox(
      height: 155,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: _contentInset(context)),
        itemCount: count,
        itemBuilder: (context, idx) {
          final a = artists[idx];
          return Padding(
            padding: const EdgeInsets.only(right: 16),
            child: ArtistCard(
              artistId: a.artistId,
              name: a.name,
              thumbnailUrl: a.thumbnails.isNotEmpty
                  ? a.thumbnails.last.url
                  : null,
              monthlyListeners: a.monthlyListeners,
              cardWidth: 100,
            ),
          );
        },
      ),
    );
  }

  Widget _buildAlbumsShelf(
    BuildContext context,
    List<AlbumDetailed> albums, {
    required bool dense,
  }) {
    final count = albums.length > 8 ? 8 : albums.length;
    if (dense) {
      return _buildCardGrid(
        context,
        itemCount: count,
        childAspectRatio: 0.72,
        itemBuilder: (context, idx, cardWidth) {
          final al = albums[idx];
          return AlbumCard(
            albumId: al.albumId,
            name: al.name,
            artist: displayArtists(al.artists),
            artistId: primaryArtistId(al.artists),
            thumbnailUrl: al.thumbnails.isNotEmpty
                ? al.thumbnails.last.url
                : null,
            year: al.year,
            cardWidth: cardWidth,
            heroTag: 'search_album_${al.albumId}',
          );
        },
      );
    }
    return SizedBox(
      height: 200,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: _contentInset(context)),
        itemCount: count,
        itemBuilder: (context, idx) {
          final al = albums[idx];
          return Padding(
            padding: const EdgeInsets.only(right: 16),
            child: AlbumCard(
              albumId: al.albumId,
              name: al.name,
              artist: displayArtists(al.artists),
              artistId: primaryArtistId(al.artists),
              thumbnailUrl: al.thumbnails.isNotEmpty
                  ? al.thumbnails.last.url
                  : null,
              year: al.year,
              cardWidth: 120,
              heroTag: 'search_album_${al.albumId}',
            ),
          );
        },
      ),
    );
  }

  Widget _buildPlaylistsShelf(
    BuildContext context,
    List<PlaylistDetailed> playlists, {
    required bool dense,
  }) {
    final count = playlists.length > 8 ? 8 : playlists.length;
    if (dense) {
      return _buildCardGrid(
        context,
        itemCount: count,
        childAspectRatio: 0.68,
        itemBuilder: (context, idx, cardWidth) {
          final pl = playlists[idx];
          return PlaylistCard(
            playlistId: pl.playlistId,
            name: pl.name,
            artist: displayArtists(pl.artists),
            thumbnailUrl: pl.thumbnails.isNotEmpty
                ? pl.thumbnails.last.url
                : null,
            cardWidth: cardWidth,
            heroTag: 'search_playlist_${pl.playlistId}',
          );
        },
      );
    }
    return SizedBox(
      height: 230,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: _contentInset(context)),
        itemCount: count,
        itemBuilder: (context, idx) {
          final pl = playlists[idx];
          return Padding(
            padding: const EdgeInsets.only(right: 16),
            child: PlaylistCard(
              playlistId: pl.playlistId,
              name: pl.name,
              artist: displayArtists(pl.artists),
              thumbnailUrl: pl.thumbnails.isNotEmpty
                  ? pl.thumbnails.last.url
                  : null,
              cardWidth: 120,
              heroTag: 'search_playlist_${pl.playlistId}',
            ),
          );
        },
      ),
    );
  }

  Widget? _libraryBlock(BuildContext context, WidgetRef ref, int filter) {
    final query = ref.watch(activeSearchQueryProvider);
    final matches = ref.watch(libraryMatchesProvider(query));
    if (matches.isEmptyFor(filter)) return null;
    return LibraryMatchSection(
      matches: matches,
      filter: filter,
      cap: filter == 0 ? kLibraryMatchPreviewLimit : null,
      inset: _contentInset(context),
      onSeeAll: filter == 0
          ? (index) => ref.read(searchFilterProvider.notifier).update(index)
          : null,
    );
  }

  Widget _buildResultsContent(
    BuildContext context,
    WidgetRef ref, {
    required int filter,
    required AsyncValue<SearchResults> resultsAsync,
    required bool denseAllSections,
  }) {
    final library = _libraryBlock(context, ref, filter);
    final bottom = MediaQuery.of(context).padding.bottom + 16;
    return resultsAsync.when(
      loading: () => ListView(
        padding: EdgeInsets.only(bottom: bottom),
        children: [
          ?library,
          if (inFacet && filter == 0)
            const SearchShelfShimmer()
          else
            for (var i = 0; i < 6; i++)
              const ShimmerLoading(variant: ShimmerVariant.tile),
        ],
      ),
      error: (e, _) {
        if (library != null) {
          return ListView(
            padding: EdgeInsets.only(bottom: bottom),
            children: [library],
          );
        }
        return ErrorRetryWidget(
          message: AppLocalizations.of(context)!.searchFailed,
          onRetry: () => ref.invalidate(searchResultsProvider),
        );
      },
      data: (searchResults) {
        final results = searchResults.results;
        final topResult = filter == 0 ? searchResults.topResult : null;
        if (results.isEmpty && topResult == null) {
          if (library != null) {
            return ListView(
              padding: EdgeInsets.only(bottom: bottom),
              children: [library],
            );
          }
          return EmptyStateWidget(
            icon: LucideIcons.searchX,
            title: AppLocalizations.of(context)!.noResults,
            body: AppLocalizations.of(context)!.noResultsHint,
          );
        }

        if (filter > 0) {
          return ListView(
            padding: EdgeInsets.only(top: 4, bottom: bottom),
            children: [
              ?library,
              for (final result in results)
                _buildResultItem(context, ref, result),
            ],
          );
        }

        final songs = results.whereType<SongDetailed>().toList();
        final videos = results.whereType<VideoDetailed>().toList();
        final artists = results.whereType<ArtistDetailed>().toList();
        final albums = results.whereType<AlbumDetailed>().toList();
        final playlists = results.whereType<PlaylistDetailed>().toList();
        final podcasts = results.whereType<PodcastDetailed>().toList();
        final episodes = results.whereType<EpisodeDetailed>().toList();
        final profiles = results.whereType<ProfileDetailed>().toList();

        return ListView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).padding.bottom + 24,
          ),
          children: [
            ?library,
            if (topResult != null) ...[
              _buildSectionHeader(
                context,
                title: AppLocalizations.of(context)!.topResult,
              ),
              _buildTopResultCard(context, ref, topResult),
            ],

            if (songs.isNotEmpty) ...[
              _buildSectionHeader(
                context,
                title: AppLocalizations.of(context)!.songs,
                onSeeAll: () =>
                    ref.read(searchFilterProvider.notifier).update(1),
              ),
              ...songs.take(4).map((s) => _buildResultItem(context, ref, s)),
            ],

            if (videos.isNotEmpty) ...[
              _buildSectionHeader(
                context,
                title: AppLocalizations.of(context)!.videos,
              ),
              ...videos.take(3).map((v) => _buildResultItem(context, ref, v)),
            ],

            if (artists.isNotEmpty) ...[
              _buildSectionHeader(
                context,
                title: AppLocalizations.of(context)!.searchArtists,
                onSeeAll: () =>
                    ref.read(searchFilterProvider.notifier).update(2),
              ),
              _buildArtistsShelf(context, artists, dense: denseAllSections),
            ],

            if (albums.isNotEmpty) ...[
              _buildSectionHeader(
                context,
                title: AppLocalizations.of(context)!.searchAlbums,
                onSeeAll: () =>
                    ref.read(searchFilterProvider.notifier).update(3),
              ),
              _buildAlbumsShelf(context, albums, dense: denseAllSections),
            ],

            if (playlists.isNotEmpty) ...[
              _buildSectionHeader(
                context,
                title: AppLocalizations.of(context)!.searchPlaylists,
                onSeeAll: () =>
                    ref.read(searchFilterProvider.notifier).update(4),
              ),
              _buildPlaylistsShelf(context, playlists, dense: denseAllSections),
            ],

            if (podcasts.isNotEmpty) ...[
              _buildSectionHeader(
                context,
                title: AppLocalizations.of(context)!.podcasts,
                onSeeAll: () =>
                    ref.read(searchFilterProvider.notifier).update(5),
              ),
              ...podcasts.take(4).map((p) => _buildResultItem(context, ref, p)),
            ],

            if (episodes.isNotEmpty) ...[
              _buildSectionHeader(
                context,
                title: AppLocalizations.of(context)!.episodes,
                onSeeAll: () =>
                    ref.read(searchFilterProvider.notifier).update(6),
              ),
              ...episodes.take(4).map((e) => _buildResultItem(context, ref, e)),
            ],

            if (profiles.isNotEmpty) ...[
              _buildSectionHeader(
                context,
                title: AppLocalizations.of(context)!.profiles,
                onSeeAll: () =>
                    ref.read(searchFilterProvider.notifier).update(7),
              ),
              ...profiles.take(4).map((p) => _buildResultItem(context, ref, p)),
            ],
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(searchFilterProvider);
    final resultsAsync = ref.watch(searchResultsProvider);
    final l10n = AppLocalizations.of(context)!;
    final resultsContent = _buildResultsContent(
      context,
      ref,
      filter: filter,
      resultsAsync: resultsAsync,
      denseAllSections: inFacet,
    );

    if (inFacet) {
      return resultsContent;
    }

    return Column(
      children: [
        FilterChipBar(
          options: searchFilterLabels(l10n),
          selectedIndex: filter,
          onSelected: (index) =>
              ref.read(searchFilterProvider.notifier).update(index),
        ),
        Expanded(child: resultsContent),
      ],
    );
  }

  Widget _buildResultItem(
    BuildContext context,
    WidgetRef ref,
    SearchResult result,
  ) => buildSearchResultTile(context, ref, result);
}

import 'dart:async';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/artists_utils.dart';
import '../../../core/utils/layout_breakpoints.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/connectivity_provider.dart';
import '../../providers/player_provider.dart';
import '../../shared/utils/history_actions.dart';
import '../../shared/widgets/album_tile.dart';
import '../../shared/widgets/artist_tile.dart';
import '../../shared/widgets/context_menu_sheet.dart';
import '../../shared/widgets/episode_tile.dart';
import '../../shared/widgets/playlist_tile.dart';
import '../../shared/widgets/podcast_tile.dart';
import '../../shared/widgets/search_suggestion_tile.dart';
import '../../shared/widgets/song_tile.dart';
import '../../shared/widgets/thumbnail_widget.dart';
import '../library/providers/library_provider.dart';
import '../library/widgets/playlist_detail_view.dart';
import 'library_match_section.dart';
import 'library_matches.dart';
import 'providers/library_matches_provider.dart';
import 'providers/search_provider.dart';

/// Shared tile builder for catalog [SearchResult] rows in both typeahead
/// quick matches and submitted search results.
Widget buildSearchResultTile(
  BuildContext context,
  WidgetRef ref,
  SearchResult result, {
  VoidCallback? onBeforeSelect,
}) {
  if (result is SongDetailed) {
    return SongTile(
      videoId: result.videoId,
      title: result.name,
      artist: displayArtists(result.artists),
      artists: result.artists,
      thumbnailUrl: result.thumbnails.isNotEmpty
          ? result.thumbnails.last.url
          : null,
      duration: result.duration,
      albumName: result.album?.name,
      albumId: result.album?.albumId,
      artistId: primaryArtistId(result.artists),
      playCount: result.playCount,
      isVideo: result.type == 'VIDEO',
      isExplicit: result.isExplicit,
      isPlayable: result.isPlayable,
      onTap: onBeforeSelect == null
          ? null
          : () {
              onBeforeSelect();
              ref
                  .read(playerStateProvider.notifier)
                  .playVideoId(
                    result.videoId,
                    isVideo: result.type == 'VIDEO',
                    isExplicit: result.isExplicit,
                  );
            },
    );
  }
  if (result is VideoDetailed) {
    return SongTile(
      videoId: result.videoId,
      title: result.name,
      artist: displayArtists(result.artists),
      artists: result.artists,
      thumbnailUrl: result.thumbnails.isNotEmpty
          ? result.thumbnails.last.url
          : null,
      duration: result.duration,
      isVideo: result.type == 'VIDEO',
      playCount: result.viewCount,
      artistId: primaryArtistId(result.artists),
      isExplicit: result.isExplicit,
      isPlayable: result.isPlayable,
      onTap: onBeforeSelect == null
          ? null
          : () {
              onBeforeSelect();
              ref
                  .read(playerStateProvider.notifier)
                  .playVideoId(
                    result.videoId,
                    isVideo: result.type == 'VIDEO',
                    isExplicit: result.isExplicit,
                  );
            },
    );
  }
  if (result is ArtistDetailed) {
    return ArtistTile(
      artistId: result.artistId,
      name: result.name,
      thumbnailUrl: result.thumbnails.isNotEmpty
          ? result.thumbnails.last.url
          : null,
      monthlyListeners: result.monthlyListeners,
      onTap: onBeforeSelect == null
          ? null
          : () {
              onBeforeSelect();
              context.push('/artist/${result.artistId}');
            },
    );
  }
  if (result is AlbumDetailed) {
    return AlbumTile(
      albumId: result.albumId,
      name: result.name,
      artist: displayArtists(result.artists),
      artistId: primaryArtistId(result.artists),
      thumbnailUrl: result.thumbnails.isNotEmpty
          ? result.thumbnails.last.url
          : null,
      year: result.year,
      onTap: onBeforeSelect == null
          ? null
          : () {
              onBeforeSelect();
              context.push('/album/${result.albumId}');
            },
    );
  }
  if (result is PlaylistDetailed) {
    return PlaylistTile(
      playlistId: result.playlistId,
      name: result.name,
      artist: displayArtists(result.artists),
      isExplicit: result.isExplicit,
      thumbnailUrl: result.thumbnails.isNotEmpty
          ? result.thumbnails.last.url
          : null,
      onTap: onBeforeSelect == null
          ? null
          : () {
              onBeforeSelect();
              context.push('/playlist/${result.playlistId}');
            },
    );
  }
  if (result is PodcastDetailed) {
    return PodcastTile(
      browseId: result.browseId,
      name: result.name,
      author: result.author,
      thumbnailUrl: result.thumbnails.isNotEmpty
          ? result.thumbnails.last.url
          : null,
      onTap: onBeforeSelect == null
          ? null
          : () {
              onBeforeSelect();
              context.push('/podcast/${result.browseId}');
            },
    );
  }
  if (result is EpisodeDetailed) {
    return EpisodeTile(
      videoId: result.videoId,
      name: result.name,
      podcastName: result.podcastName,
      podcastBrowseId: result.podcastId,
      thumbnailUrl: result.thumbnails.isNotEmpty
          ? result.thumbnails.last.url
          : null,
      date: result.date,
      onTap: onBeforeSelect == null
          ? null
          : () {
              onBeforeSelect();
              context.push('/episode/${result.videoId}');
            },
    );
  }
  if (result is ProfileDetailed) {
    return ListTile(
      leading: ThumbnailWidget(
        imageUrl: result.thumbnails.isNotEmpty
            ? result.thumbnails.last.url
            : null,
        size: 48,
        shape: ThumbnailShape.circle,
      ),
      title: Text(result.name, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        result.handle ?? AppLocalizations.of(context)!.profiles,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(LucideIcons.chevronRight),
      onTap: () {
        onBeforeSelect?.call();
        context.push('/user/${result.browseId}');
      },
    );
  }
  return const SizedBox.shrink();
}

/// Adaptive typeahead view (Option A):
/// - Mobile/Tablet: compact text queries → Quick matches → flat deduplicated Library.
/// - Wide facet: 2 columns (Suggestions on the left; Quick matches + Library on the right).
/// - Offline: full [LibraryMatchSection] promoted to the top.
class SearchSuggestionsView extends ConsumerWidget {
  final String query;
  final ValueChanged<String> onTapSuggestion;
  final ValueChanged<String> onInsertSuggestion;
  final VoidCallback? onSelectItem;

  const SearchSuggestionsView({
    super.key,
    required this.query,
    required this.onTapSuggestion,
    required this.onInsertSuggestion,
    this.onSelectItem,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOffline = ref.watch(isOfflineProvider);
    final suggestionsAsync = ref.watch(richSearchSuggestionsProvider);
    final matches = ref.watch(libraryMatchesProvider(query));
    final l10n = AppLocalizations.of(context)!;
    final size = MediaQuery.sizeOf(context);
    final isCompact = isCompactShell(size);
    final inFacet = !isCompact && size.width >= kExpandedBreakpoint;
    final inset = inFacet
        ? 0.0
        : isCompact
        ? kCompactContentPadding
        : kTabletContentPadding;
    final bottomPadding = MediaQuery.of(context).padding.bottom + 16;

    if (isOffline) {
      if (matches.isEmpty) return const SizedBox.shrink();
      return ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.only(bottom: bottomPadding),
        children: [
          LibraryMatchSection(
            matches: matches,
            filter: 0,
            cap: kLibraryMatchPreviewLimit,
            inset: inset,
          ),
        ],
      );
    }

    final showRemote = query.trim().length >= 2;
    final result =
        showRemote && suggestionsAsync.hasValue && !suggestionsAsync.hasError
        ? suggestionsAsync.value!
        : const SearchSuggestionsResult();

    final maxLibraryItems = inFacet ? 5 : 4;
    final compactLibrary = selectCompactLibraryMatches(
      matches,
      excludeRemote: result.items,
      maxItems: maxLibraryItems,
    );

    if (result.queries.isEmpty &&
        result.items.isEmpty &&
        compactLibrary.isEmpty) {
      return const SizedBox.shrink();
    }

    final colorScheme = Theme.of(context).colorScheme;
    final dividerColor = colorScheme.outlineVariant.withValues(alpha: 0.35);
    final showLibrarySeeAll = matches.totalCount > compactLibrary.length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final useTwoColumns =
            inFacet &&
            constraints.maxWidth >= 640 &&
            result.queries.isNotEmpty &&
            (result.items.isNotEmpty || compactLibrary.isNotEmpty);

        if (useTwoColumns) {
          final visibleQueries = result.queries.take(7).toList();
          return SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.only(bottom: bottomPadding),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _TypeaheadSectionHeader(
                        title: l10n.searchSuggestions,
                        inset: 0,
                      ),
                      for (final suggestion in visibleQueries)
                        SearchSuggestionTile(
                          query: suggestion,
                          isHistory: false,
                          compact: true,
                          onTap: () => onTapSuggestion(suggestion),
                          onInsert: () => onInsertSuggestion(suggestion),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 6,
                  child: Container(
                    margin: const EdgeInsets.only(left: 16),
                    padding: const EdgeInsets.only(left: 20),
                    decoration: BoxDecoration(
                      border: Border(left: BorderSide(color: dividerColor)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (result.items.isNotEmpty) ...[
                          _TypeaheadSectionHeader(
                            title: l10n.searchQuickMatches,
                            inset: 0,
                          ),
                          for (final item in result.items)
                            buildSearchResultTile(
                              context,
                              ref,
                              item,
                              onBeforeSelect: onSelectItem,
                            ),
                        ],
                        if (result.items.isNotEmpty &&
                            compactLibrary.isNotEmpty)
                          Divider(
                            height: 16,
                            thickness: 1,
                            color: dividerColor,
                          ),
                        if (compactLibrary.isNotEmpty) ...[
                          _TypeaheadSectionHeader(
                            title: l10n.yourLibrary,
                            inset: 0,
                            onSeeAll: showLibrarySeeAll
                                ? () => onTapSuggestion(query)
                                : null,
                          ),
                          for (final item in compactLibrary)
                            _buildCompactLibraryTile(
                              context,
                              ref,
                              l10n,
                              item,
                              onBeforeSelect: onSelectItem,
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        final hasEntities =
            result.items.isNotEmpty || compactLibrary.isNotEmpty;
        final queryLimit = hasEntities
            ? (isCompact ? 4 : 5)
            : result.queries.length;
        final visibleQueries = result.queries.take(queryLimit).toList();

        return ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.only(bottom: bottomPadding),
          children: [
            for (final suggestion in visibleQueries)
              SearchSuggestionTile(
                query: suggestion,
                isHistory: false,
                compact: true,
                onTap: () => onTapSuggestion(suggestion),
                onInsert: () => onInsertSuggestion(suggestion),
              ),
            if (result.items.isNotEmpty) ...[
              if (visibleQueries.isNotEmpty)
                Divider(
                  height: 16,
                  thickness: 1,
                  indent: inset,
                  endIndent: inset,
                  color: dividerColor,
                ),
              _TypeaheadSectionHeader(
                title: l10n.searchQuickMatches,
                inset: inset,
              ),
              for (final item in result.items)
                buildSearchResultTile(
                  context,
                  ref,
                  item,
                  onBeforeSelect: onSelectItem,
                ),
            ],
            if (compactLibrary.isNotEmpty) ...[
              if (visibleQueries.isNotEmpty || result.items.isNotEmpty)
                Divider(
                  height: 16,
                  thickness: 1,
                  indent: inset,
                  endIndent: inset,
                  color: dividerColor,
                ),
              _TypeaheadSectionHeader(
                title: l10n.yourLibrary,
                inset: inset,
                onSeeAll: showLibrarySeeAll
                    ? () => onTapSuggestion(query)
                    : null,
              ),
              for (final item in compactLibrary)
                _buildCompactLibraryTile(
                  context,
                  ref,
                  l10n,
                  item,
                  onBeforeSelect: onSelectItem,
                ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildCompactLibraryTile(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    CompactLibraryMatch match, {
    VoidCallback? onBeforeSelect,
  }) {
    return switch (match) {
      CompactLibrarySong(:final song) => SongTile(
        videoId: song.videoId,
        title: song.title,
        artist: song.artist,
        artistsJson: song.artistsJson,
        thumbnailUrl: song.thumbnailUrl,
        duration: song.duration,
        artistId: song.artistId,
        albumId: song.albumId,
        isExplicit: song.isExplicit,
        isVideo: song.isVideo,
        onTap: onBeforeSelect == null
            ? null
            : () {
                onBeforeSelect();
                ref
                    .read(playerStateProvider.notifier)
                    .playVideoId(
                      song.videoId,
                      isVideo: song.isVideo,
                      isExplicit: song.isExplicit,
                    );
              },
      ),
      CompactLibraryArtist(:final artist) => ArtistTile(
        artistId: artist.artistId,
        name: artist.name,
        thumbnailUrl: artist.thumbnailUrl,
        onTap: onBeforeSelect == null
            ? null
            : () {
                onBeforeSelect();
                context.push('/artist/${artist.artistId}');
              },
      ),
      CompactLibraryAlbum(:final album) => ListTile(
        leading: ThumbnailWidget(
          imageUrl: album.thumbnailUrl,
          size: 48,
          shape: ThumbnailShape.rounded,
        ),
        title: Text(album.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          album.year != null
              ? l10n.albumInfo(album.artistName, '${album.year}')
              : album.artistName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(LucideIcons.chevronRight),
        onTap: () {
          onBeforeSelect?.call();
          context.push('/album/${album.albumId}');
        },
        onLongPress: () => ContextMenuSheet.showForAlbum(
          context,
          albumId: album.albumId,
          name: album.name,
          artist: album.artistName,
          artistId: album.artistId,
          thumbnailUrl: album.thumbnailUrl,
          year: album.year,
        ),
      ),
      CompactLibraryLocalPlaylist(:final playlist) => ListTile(
        leading: const Icon(LucideIcons.listVideo),
        title: Text(
          playlist.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          playlist.description != null && playlist.description!.isNotEmpty
              ? '${l10n.myPlaylists} · ${playlist.description!}'
              : l10n.myPlaylists,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(LucideIcons.chevronRight),
        onTap: () {
          onBeforeSelect?.call();
          Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => PlaylistDetailView(
                playlist: playlist,
                onUpdated: () => ref.invalidate(playlistsProvider),
              ),
            ),
          );
        },
        onLongPress: () => ContextMenuSheet.showForCustomPlaylist(
          context,
          playlist: playlist,
          onUpdated: () => ref.invalidate(playlistsProvider),
        ),
      ),
      CompactLibraryLikedPlaylist(:final playlist) => ListTile(
        leading: ThumbnailWidget(
          imageUrl: playlist.thumbnailUrl,
          size: 48,
          shape: ThumbnailShape.rounded,
        ),
        title: Text(
          playlist.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          playlist.videoCount != null
              ? '${l10n.searchPlaylists} · ${l10n.videoCount(playlist.videoCount!)}'
              : l10n.searchPlaylists,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(LucideIcons.chevronRight),
        onTap: () {
          onBeforeSelect?.call();
          context.push('/playlist/${playlist.playlistId}');
        },
        onLongPress: () => ContextMenuSheet.showForPlaylist(
          context,
          playlistId: playlist.playlistId,
          name: playlist.name,
          thumbnailUrl: playlist.thumbnailUrl,
        ),
      ),
      CompactLibraryPodcast(:final podcast) => ListTile(
        leading: ThumbnailWidget(
          imageUrl: podcast.thumbnailUrl,
          size: 48,
          shape: ThumbnailShape.rounded,
        ),
        title: Text(podcast.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          podcast.authorName != null && podcast.authorName!.isNotEmpty
              ? '${podcast.authorName!} · ${l10n.podcasts}'
              : l10n.podcasts,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(LucideIcons.chevronRight),
        onTap: () {
          onBeforeSelect?.call();
          context.push('/podcast/${podcast.browseId}');
        },
        onLongPress: () => ContextMenuSheet.showForPodcast(
          context,
          browseId: podcast.browseId,
          name: podcast.name,
          author: podcast.authorName,
          thumbnailUrl: podcast.thumbnailUrl,
        ),
      ),
      CompactLibraryHistory(:final entry) => Builder(
        builder: (context) {
          final isEpisode = entry.contentType == 'episode';
          void removeSingle() {
            unawaited(removeHistoryEntriesWithFeedback(ref, l10n, [entry]));
          }

          return SongTile(
            videoId: entry.videoId,
            title: entry.title,
            artist: isEpisode
                ? '${l10n.history} · ${l10n.episode} · ${entry.artist}'
                : '${l10n.history} · ${entry.artist}',
            thumbnailUrl: entry.thumbnailUrl,
            duration: entry.duration,
            isVideo: entry.isVideo,
            isExplicit: entry.isExplicit,
            onRemoveFromHistory: removeSingle,
            onTap: () {
              onBeforeSelect?.call();
              if (isEpisode) {
                context.push('/episode/${entry.videoId}');
              } else {
                ref
                    .read(playerStateProvider.notifier)
                    .playVideoId(
                      entry.videoId,
                      isVideo: entry.isVideo,
                      isExplicit: entry.isExplicit,
                    );
              }
            },
            onLongPress: isEpisode
                ? () => ContextMenuSheet.showForEpisode(
                    context,
                    videoId: entry.videoId,
                    name: entry.title,
                    podcastName: entry.artist,
                    podcastBrowseId: entry.podcastBrowseId,
                    thumbnailUrl: entry.thumbnailUrl,
                    onRemoveFromHistory: removeSingle,
                  )
                : null,
          );
        },
      ),
    };
  }
}

class _TypeaheadSectionHeader extends StatelessWidget {
  final String title;
  final double inset;
  final VoidCallback? onSeeAll;

  const _TypeaheadSectionHeader({
    required this.title,
    required this.inset,
    this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(inset, 8, inset, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.labelLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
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
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

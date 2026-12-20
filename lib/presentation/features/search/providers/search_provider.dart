import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/connectivity_provider.dart';
import '../../../providers/library_notifier.dart';
import '../../../providers/library_repository_provider.dart';
import '../../../providers/music_repository_provider.dart';

/// Default page size for typed search (uses Innertube continuations).
const kSearchResultLimit = 40;

class _SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';
  void update(String value) => state = value;
}

class _SearchFilterNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void update(int value) => state = value;
}

/// Notifier for the active (submitted) search query.
/// Persists the query to search history as a side-effect of [submit].
class _ActiveSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void update(String value) => state = value;

  Future<void> submit(String query) async {
    await activate(query, persistHistory: true);
  }

  /// Sets the active query used by [searchResultsProvider].
  ///
  /// When [persistHistory] is true (default), also writes [historyQuery] (or
  /// [query] if null) to recent searches.
  Future<void> activate(
    String query, {
    bool persistHistory = true,
    String? historyQuery,
  }) async {
    state = query;
    if (persistHistory && query.isNotEmpty) {
      final entry = (historyQuery ?? query).trim();
      if (entry.isNotEmpty) {
        await ref
            .read(libraryNotifierProvider.notifier)
            .insertSearchEntry(entry);
      }
    }
  }
}

final searchQueryProvider = NotifierProvider<_SearchQueryNotifier, String>(
  _SearchQueryNotifier.new,
);

final activeSearchQueryProvider =
    NotifierProvider<_ActiveSearchQueryNotifier, String>(
      _ActiveSearchQueryNotifier.new,
    );

final searchFilterProvider = NotifierProvider<_SearchFilterNotifier, int>(
  _SearchFilterNotifier.new,
);

final recentSearchesProvider = FutureProvider((ref) {
  final repo = ref.watch(libraryRepositoryProvider);
  return repo.getRecentSearches();
});

final searchSuggestionsProvider = FutureProvider<List<String>>((ref) {
  final query = ref.watch(searchQueryProvider);
  if (query.length < 2 || ref.watch(isOfflineProvider)) return [];
  final repo = ref.watch(musicRepositoryProvider);
  return repo.getSearchSuggestions(query);
});

final richSearchSuggestionsProvider = FutureProvider<SearchSuggestionsResult>((
  ref,
) async {
  final query = ref.watch(searchQueryProvider).trim();
  if (query.length < 2 || ref.watch(isOfflineProvider)) {
    return const SearchSuggestionsResult();
  }
  final repo = ref.watch(musicRepositoryProvider);
  return repo.getRichSearchSuggestions(query);
});

/// Filter indices:
/// 0 All, 1 Songs, 2 Artists, 3 Albums, 4 Playlists,
/// 5 Podcasts, 6 Episodes, 7 Profiles,
/// 8 Community playlists, 9 Featured playlists
final searchResultsProvider = FutureProvider<SearchResults>((ref) async {
  final query = ref.watch(activeSearchQueryProvider);
  final filter = ref.watch(searchFilterProvider);
  if (query.isEmpty || ref.watch(isOfflineProvider)) {
    return const SearchResults();
  }
  final repo = ref.watch(musicRepositoryProvider);

  switch (filter) {
    case 1:
      return SearchResults(
        results: await repo.searchSongs(query, limit: kSearchResultLimit),
      );
    case 2:
      return SearchResults(
        results: await repo.searchArtists(query, limit: kSearchResultLimit),
      );
    case 3:
      return SearchResults(
        results: await repo.searchAlbums(query, limit: kSearchResultLimit),
      );
    case 4:
      return SearchResults(
        results: await repo.searchPlaylists(query, limit: kSearchResultLimit),
      );
    case 5:
      return SearchResults(
        results: await repo.searchPodcasts(query, limit: kSearchResultLimit),
      );
    case 6:
      return SearchResults(
        results: await repo.searchEpisodes(query, limit: kSearchResultLimit),
      );
    case 7:
      return SearchResults(
        results: await repo.searchProfiles(query, limit: kSearchResultLimit),
      );
    case 8:
      return SearchResults(
        results: await repo.searchCommunityPlaylists(
          query,
          limit: kSearchResultLimit,
        ),
      );
    case 9:
      return SearchResults(
        results: await repo.searchFeaturedPlaylists(
          query,
          limit: kSearchResultLimit,
        ),
      );
    default:
      return repo.searchWithTopResult(query, limit: kSearchResultLimit);
  }
});

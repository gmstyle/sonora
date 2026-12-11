import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../domain/models/library_models.dart';
import '../../../providers/library_repository_provider.dart';
import '../../library/providers/library_provider.dart';
import '../library_matches.dart';

/// Full-table SQLite search over deduplicated listening history.
final historySearchProvider = StreamProvider.family<List<HistoryModel>, String>(
  (ref, query) {
    final repo = ref.watch(libraryRepositoryProvider);
    return repo.watchHistorySearch(query, limit: 20);
  },
);

/// Library rows matching [query]. Empty when [query] is blank.
/// Streams that are still loading contribute an empty list until they emit.
final libraryMatchesProvider = Provider.family<LibraryMatches, String>((
  ref,
  query,
) {
  List<T> ready<T>(AsyncValue<List<T>> value) => value.asData?.value ?? [];

  return filterLibraryCollections(
    query: query,
    songs: ready(ref.watch(likedSongsProvider)),
    artists: ready(ref.watch(followedArtistsProvider)),
    playlists: ready(ref.watch(playlistsProvider)),
    likedPlaylists: ready(ref.watch(likedPlaylistsProvider)),
    albums: ready(ref.watch(likedAlbumsProvider)),
    podcasts: ready(ref.watch(likedPodcastsProvider)),
    history: ready(ref.watch(historySearchProvider(query))),
  );
});

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';

import '../../../domain/models/library_models.dart';

/// How many rows each library group shows before "Show more".
const kLibraryMatchPreviewLimit = 4;

/// Local library rows that match a search query.
class LibraryMatches {
  final List<LikedSongModel> songs;
  final List<FollowedArtistModel> artists;
  final List<LocalPlaylistModel> playlists;
  final List<LikedPlaylistModel> likedPlaylists;
  final List<LikedAlbumModel> albums;
  final List<LikedPodcastModel> podcasts;
  final List<HistoryModel> history;

  const LibraryMatches({
    this.songs = const [],
    this.artists = const [],
    this.playlists = const [],
    this.likedPlaylists = const [],
    this.albums = const [],
    this.podcasts = const [],
    this.history = const [],
  });

  static const empty = LibraryMatches();

  bool get isEmpty =>
      songs.isEmpty &&
      artists.isEmpty &&
      playlists.isEmpty &&
      likedPlaylists.isEmpty &&
      albums.isEmpty &&
      podcasts.isEmpty &&
      history.isEmpty;

  int get totalCount =>
      songs.length +
      artists.length +
      playlists.length +
      likedPlaylists.length +
      albums.length +
      podcasts.length +
      history.length;

  /// Search filter index: 0 all, 1 songs, 2 artists, 3 albums, 4 playlists,
  /// 5 podcasts. Episodes, profiles, and the YouTube playlist filters have no
  /// library collection.
  bool isEmptyFor(int filter) {
    return switch (filter) {
      1 => songs.isEmpty,
      2 => artists.isEmpty,
      3 => albums.isEmpty,
      4 => playlists.isEmpty && likedPlaylists.isEmpty,
      5 => podcasts.isEmpty,
      6 || 7 || 8 || 9 => true,
      _ => isEmpty,
    };
  }
}

bool _contains(String? value, String query) =>
    value != null && value.toLowerCase().contains(query);

/// Case-insensitive substring match across the same fields the library
/// search used: title and artist, plus playlist description and podcast author.
LibraryMatches filterLibraryCollections({
  required String query,
  required List<LikedSongModel> songs,
  required List<FollowedArtistModel> artists,
  required List<LocalPlaylistModel> playlists,
  required List<LikedPlaylistModel> likedPlaylists,
  required List<LikedAlbumModel> albums,
  required List<LikedPodcastModel> podcasts,
  required List<HistoryModel> history,
}) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return LibraryMatches.empty;

  final historyByKey = <(String, String, String), HistoryModel>{};
  for (final entry in history) {
    if (!_contains(entry.title, needle) && !_contains(entry.artist, needle)) {
      continue;
    }
    final key = (
      entry.title.trim().toLowerCase(),
      entry.artist.trim().toLowerCase(),
      entry.contentType,
    );
    final existing = historyByKey[key];
    if (existing == null || entry.playedAt.isAfter(existing.playedAt)) {
      historyByKey[key] = entry;
    }
  }

  return LibraryMatches(
    songs: [
      for (final song in songs)
        if (_contains(song.title, needle) || _contains(song.artist, needle))
          song,
    ],
    artists: [
      for (final artist in artists)
        if (_contains(artist.name, needle)) artist,
    ],
    playlists: [
      for (final playlist in playlists)
        if (_contains(playlist.name, needle) ||
            _contains(playlist.description, needle))
          playlist,
    ],
    likedPlaylists: [
      for (final playlist in likedPlaylists)
        if (_contains(playlist.name, needle)) playlist,
    ],
    albums: [
      for (final album in albums)
        if (_contains(album.name, needle) ||
            _contains(album.artistName, needle))
          album,
    ],
    podcasts: [
      for (final podcast in podcasts)
        if (_contains(podcast.name, needle) ||
            _contains(podcast.authorName, needle))
          podcast,
    ],
    history: historyByKey.values.toList(),
  );
}

/// Flattened local library match used by compact typeahead surfaces.
sealed class CompactLibraryMatch {
  const CompactLibraryMatch();
}

final class CompactLibrarySong extends CompactLibraryMatch {
  final LikedSongModel song;
  const CompactLibrarySong(this.song);
}

final class CompactLibraryArtist extends CompactLibraryMatch {
  final FollowedArtistModel artist;
  const CompactLibraryArtist(this.artist);
}

final class CompactLibraryAlbum extends CompactLibraryMatch {
  final LikedAlbumModel album;
  const CompactLibraryAlbum(this.album);
}

final class CompactLibraryLocalPlaylist extends CompactLibraryMatch {
  final LocalPlaylistModel playlist;
  const CompactLibraryLocalPlaylist(this.playlist);
}

final class CompactLibraryLikedPlaylist extends CompactLibraryMatch {
  final LikedPlaylistModel playlist;
  const CompactLibraryLikedPlaylist(this.playlist);
}

final class CompactLibraryPodcast extends CompactLibraryMatch {
  final LikedPodcastModel podcast;
  const CompactLibraryPodcast(this.podcast);
}

final class CompactLibraryHistory extends CompactLibraryMatch {
  final HistoryModel entry;
  const CompactLibraryHistory(this.entry);
}

/// Entity keys for deduplicating local matches against remote quick matches.
Set<String> remoteSuggestionEntityKeys(List<SearchResult> items) {
  final keys = <String>{};
  for (final item in items) {
    if (item is SongDetailed) {
      keys.add('video:${item.videoId}');
    } else if (item is VideoDetailed) {
      keys.add('video:${item.videoId}');
    } else if (item is EpisodeDetailed) {
      keys.add('video:${item.videoId}');
    } else if (item is ArtistDetailed) {
      keys.add('artist:${item.artistId}');
    } else if (item is AlbumDetailed) {
      keys.add('album:${item.albumId}');
    } else if (item is PlaylistDetailed) {
      keys.add('playlist:${item.playlistId}');
    } else if (item is PodcastDetailed) {
      keys.add('podcast:${item.browseId}');
    }
  }
  return keys;
}

/// Selects a balanced, deduplicated preview of local library matches for
/// search typeahead without letting a single large group crowd out others.
List<CompactLibraryMatch> selectCompactLibraryMatches(
  LibraryMatches matches, {
  List<SearchResult> excludeRemote = const [],
  int maxItems = 4,
}) {
  if (maxItems <= 0 || matches.isEmpty) return const [];

  final excludedKeys = remoteSuggestionEntityKeys(excludeRemote);
  final likedVideoIds = {for (final song in matches.songs) song.videoId};

  final songs = [
    for (final song in matches.songs)
      if (!excludedKeys.contains('video:${song.videoId}')) song,
  ];
  final artists = [
    for (final artist in matches.artists)
      if (!excludedKeys.contains('artist:${artist.artistId}')) artist,
  ];
  final playlists = matches.playlists;
  final likedPlaylists = [
    for (final playlist in matches.likedPlaylists)
      if (!excludedKeys.contains('playlist:${playlist.playlistId}')) playlist,
  ];
  final albums = [
    for (final album in matches.albums)
      if (!excludedKeys.contains('album:${album.albumId}')) album,
  ];
  final podcasts = [
    for (final podcast in matches.podcasts)
      if (!excludedKeys.contains('podcast:${podcast.browseId}')) podcast,
  ];
  final history = [
    for (final entry in matches.history)
      if (!excludedKeys.contains('video:${entry.videoId}') &&
          !likedVideoIds.contains(entry.videoId))
        entry,
  ];

  final result = <CompactLibraryMatch>[];

  // Pass 1 (variety): up to one item per core library type.
  void addFirst(CompactLibraryMatch? item) {
    if (item != null && result.length < maxItems) {
      result.add(item);
    }
  }

  addFirst(artists.isNotEmpty ? CompactLibraryArtist(artists.first) : null);
  addFirst(
    playlists.isNotEmpty ? CompactLibraryLocalPlaylist(playlists.first) : null,
  );
  addFirst(albums.isNotEmpty ? CompactLibraryAlbum(albums.first) : null);
  addFirst(
    likedPlaylists.isNotEmpty
        ? CompactLibraryLikedPlaylist(likedPlaylists.first)
        : null,
  );
  addFirst(podcasts.isNotEmpty ? CompactLibraryPodcast(podcasts.first) : null);
  addFirst(songs.isNotEmpty ? CompactLibrarySong(songs.first) : null);

  // Pass 2 (fill remaining slots): songs first, then other types, then history.
  void fillRest<T>(Iterable<T> items, CompactLibraryMatch Function(T) wrap) {
    for (final item in items) {
      if (result.length >= maxItems) return;
      result.add(wrap(item));
    }
  }

  fillRest(songs.skip(1), CompactLibrarySong.new);
  fillRest(artists.skip(1), CompactLibraryArtist.new);
  fillRest(playlists.skip(1), CompactLibraryLocalPlaylist.new);
  fillRest(albums.skip(1), CompactLibraryAlbum.new);
  fillRest(likedPlaylists.skip(1), CompactLibraryLikedPlaylist.new);
  fillRest(podcasts.skip(1), CompactLibraryPodcast.new);
  fillRest(history, CompactLibraryHistory.new);

  return result;
}

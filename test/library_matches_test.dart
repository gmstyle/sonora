import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonora/domain/models/library_models.dart';
import 'package:sonora/presentation/features/search/library_matches.dart';

void main() {
  final now = DateTime(2026, 1, 1);

  LibraryMatches filter(String query) {
    return filterLibraryCollections(
      query: query,
      songs: [
        LikedSongModel(
          videoId: 'song1',
          title: 'Wish I Didn\'t Miss You',
          artist: 'Angie Stone',
          addedAt: now,
        ),
        LikedSongModel(
          videoId: 'song2',
          title: 'Other',
          artist: 'Someone Else',
          addedAt: now,
        ),
      ],
      artists: [
        FollowedArtistModel(
          artistId: 'artist1',
          name: 'Angie Stone',
          addedAt: now,
        ),
      ],
      playlists: [
        LocalPlaylistModel(
          id: 1,
          name: 'Night drive',
          description: 'Angie Stone and friends',
          createdAt: now,
        ),
      ],
      likedPlaylists: [
        LikedPlaylistModel(playlistId: 'pl1', name: 'Soul', addedAt: now),
      ],
      albums: [
        LikedAlbumModel(
          albumId: 'al1',
          name: 'Mahogany Soul',
          artistName: 'Angie Stone',
          addedAt: now,
        ),
      ],
      podcasts: [
        LikedPodcastModel(
          browseId: 'pod1',
          name: 'Interview',
          authorName: 'Angie Stone',
          addedAt: now,
        ),
      ],
      history: [
        HistoryModel(
          id: 1,
          videoId: 'hist1',
          title: 'No More Rain',
          artist: 'Angie Stone',
          playedAt: now,
          playCount: 2,
        ),
      ],
    );
  }

  group('filterLibraryCollections', () {
    test('blank query matches nothing', () {
      expect(filter('   ').isEmpty, isTrue);
    });

    test('matches title, artist, description, and author', () {
      final matches = filter('angie stone');

      expect(matches.songs.map((s) => s.videoId), ['song1']);
      expect(matches.artists.map((a) => a.artistId), ['artist1']);
      expect(matches.playlists.map((p) => p.id), [1]);
      expect(matches.likedPlaylists, isEmpty);
      expect(matches.albums.map((a) => a.albumId), ['al1']);
      expect(matches.podcasts.map((p) => p.browseId), ['pod1']);
      expect(matches.history.map((h) => h.videoId), ['hist1']);
    });

    test('isEmptyFor follows the search filter index', () {
      final matches = filter('soul');

      expect(matches.isEmptyFor(0), isFalse);
      expect(matches.isEmptyFor(1), isTrue);
      expect(matches.isEmptyFor(4), isFalse);
      expect(matches.isEmptyFor(6), isTrue);
      expect(matches.isEmptyFor(8), isTrue);
      expect(matches.isEmptyFor(9), isTrue);
    });

    test(
      'deduplicates history entries with same title and artist across videoIds',
      () {
        final matches = filterLibraryCollections(
          query: 'folded',
          songs: const [],
          artists: const [],
          playlists: const [],
          likedPlaylists: const [],
          albums: const [],
          podcasts: const [],
          history: [
            HistoryModel(
              id: 1,
              videoId: 'v_old',
              title: 'Folded',
              artist: 'Kehlani',
              playedAt: DateTime(2025, 1, 1),
              playCount: 1,
            ),
            HistoryModel(
              id: 2,
              videoId: 'v_new',
              title: ' folded ',
              artist: 'KEHLANI',
              playedAt: DateTime(2025, 6, 1),
              playCount: 5,
            ),
            HistoryModel(
              id: 3,
              videoId: 'v_other_artist',
              title: 'Folded',
              artist: 'Other Artist',
              playedAt: DateTime(2025, 3, 1),
              playCount: 2,
            ),
          ],
        );

        expect(matches.history.length, 2);
        expect(matches.history.map((h) => h.videoId), [
          'v_new',
          'v_other_artist',
        ]);
      },
    );
  });

  group('selectCompactLibraryMatches', () {
    final baseMatches = LibraryMatches(
      songs: [
        LikedSongModel(
          videoId: 'song_dup',
          title: 'Dup Song',
          artist: 'Daft Punk',
          addedAt: DateTime(2025),
        ),
        LikedSongModel(
          videoId: 'song_1',
          title: 'Song 1',
          artist: 'Daft Punk',
          addedAt: DateTime(2025),
        ),
        LikedSongModel(
          videoId: 'song_2',
          title: 'Song 2',
          artist: 'Daft Punk',
          addedAt: DateTime(2025),
        ),
      ],
      artists: [
        FollowedArtistModel(
          artistId: 'artist_dup',
          name: 'Daft Punk',
          addedAt: DateTime(2025),
        ),
        FollowedArtistModel(
          artistId: 'artist_keep',
          name: 'Daft Tribute',
          addedAt: DateTime(2025),
        ),
      ],
      playlists: [
        LocalPlaylistModel(
          id: 10,
          name: 'My Daft Mix',
          createdAt: DateTime(2025),
        ),
      ],
      likedPlaylists: [
        LikedPlaylistModel(
          playlistId: 'pl_dup',
          name: 'Dup Playlist',
          addedAt: DateTime(2025),
        ),
      ],
      albums: [
        LikedAlbumModel(
          albumId: 'album_dup',
          name: 'Dup Album',
          artistName: 'Daft Punk',
          addedAt: DateTime(2025),
        ),
        LikedAlbumModel(
          albumId: 'album_keep',
          name: 'Homework',
          artistName: 'Daft Punk',
          addedAt: DateTime(2025),
        ),
      ],
      podcasts: [
        LikedPodcastModel(
          browseId: 'pod_dup',
          name: 'Dup Podcast',
          addedAt: DateTime(2025),
        ),
      ],
      history: [
        HistoryModel(
          id: 1,
          videoId: 'song_1',
          title: 'Song 1',
          artist: 'Daft Punk',
          playedAt: DateTime(2025),
          playCount: 2,
        ),
        HistoryModel(
          id: 2,
          videoId: 'song_dup',
          title: 'Dup Song',
          artist: 'Daft Punk',
          playedAt: DateTime(2025),
          playCount: 1,
        ),
        HistoryModel(
          id: 3,
          videoId: 'hist_keep',
          title: 'History Only',
          artist: 'Daft Punk',
          playedAt: DateTime(2025),
          playCount: 1,
        ),
      ],
    );

    test('computes totalCount across all collections', () {
      expect(baseMatches.totalCount, 13);
    });

    test('deduplicates against excludeRemote and balances variety', () {
      final selected = selectCompactLibraryMatches(
        baseMatches,
        excludeRemote: [
          ArtistDetailed(
            type: 'ARTIST',
            artistId: 'artist_dup',
            name: 'Daft Punk',
            thumbnails: const [],
          ),
          SongDetailed(
            type: 'SONG',
            videoId: 'song_dup',
            name: 'Dup Song',
            artists: const [],
            thumbnails: const [],
          ),
          AlbumDetailed(
            type: 'ALBUM',
            albumId: 'album_dup',
            playlistId: 'OLAK_dup',
            artists: const [],
            name: 'Dup Album',
            thumbnails: const [],
          ),
          PlaylistDetailed(
            type: 'PLAYLIST',
            playlistId: 'pl_dup',
            artists: const [],
            name: 'Dup Playlist',
            thumbnails: const [],
          ),
          PodcastDetailed(
            type: 'PODCAST',
            browseId: 'pod_dup',
            name: 'Dup Podcast',
            thumbnails: const [],
          ),
        ],
        maxItems: 4,
      );

      expect(selected, hasLength(4));
      expect(selected[0], isA<CompactLibraryArtist>());
      expect(
        (selected[0] as CompactLibraryArtist).artist.artistId,
        'artist_keep',
      );
      expect(selected[1], isA<CompactLibraryLocalPlaylist>());
      expect((selected[1] as CompactLibraryLocalPlaylist).playlist.id, 10);
      expect(selected[2], isA<CompactLibraryAlbum>());
      expect((selected[2] as CompactLibraryAlbum).album.albumId, 'album_keep');
      expect(selected[3], isA<CompactLibrarySong>());
      expect((selected[3] as CompactLibrarySong).song.videoId, 'song_1');
    });

    test('skips history entries duplicated in liked songs or remote items', () {
      final selected = selectCompactLibraryMatches(
        baseMatches,
        excludeRemote: [
          SongDetailed(
            type: 'SONG',
            videoId: 'song_dup',
            name: 'Dup Song',
            artists: const [],
            thumbnails: const [],
          ),
        ],
        maxItems: 12,
      );

      final historyIds = selected
          .whereType<CompactLibraryHistory>()
          .map((e) => e.entry.videoId)
          .toList();
      expect(historyIds, ['hist_keep']);
    });
  });
}

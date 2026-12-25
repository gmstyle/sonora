import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:sonora/data/datasources/local/database.dart';
import 'package:sonora/data/datasources/local/daos/library_dao.dart';
import 'package:sonora/data/datasources/local/daos/playlists_dao.dart';
import 'package:sonora/data/datasources/local/daos/downloads_dao.dart';
import 'package:sonora/data/datasources/local/daos/history_dao.dart';
import 'package:sonora/domain/models/library_models.dart';

void main() {
  late AppDatabase db;
  late LibraryDao libraryDao;
  late PlaylistsDao playlistsDao;
  late DownloadsDao downloadsDao;
  late HistoryDao historyDao;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    libraryDao = LibraryDao(db);
    playlistsDao = PlaylistsDao(db);
    downloadsDao = DownloadsDao(db);
    historyDao = HistoryDao(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('LibraryDao', () {
    test('insert and retrieve liked song', () async {
      await libraryDao.insertLikedSong(
        LikedSongsCompanion(
          videoId: Value('test_video'),
          title: Value('Test Song'),
          artist: Value('Test Artist'),
          thumbnailUrl: Value('https://example.com/thumb.jpg'),
          addedAt: Value(DateTime.now()),
        ),
      );

      final songs = await libraryDao.getAllLikedSongs();
      expect(songs.length, 1);
      expect(songs.first.videoId, 'test_video');
      expect(songs.first.title, 'Test Song');
    });

    test('getLikedSong returns null for non-existing videoId', () async {
      final song = await libraryDao.getLikedSong('nonexistent');
      expect(song, isNull);
    });

    test('getLikedSong returns the correct song', () async {
      await libraryDao.insertLikedSong(
        LikedSongsCompanion(
          videoId: Value('video_1'),
          title: Value('Song 1'),
          artist: Value('Artist 1'),
          addedAt: Value(DateTime.now()),
        ),
      );
      await libraryDao.insertLikedSong(
        LikedSongsCompanion(
          videoId: Value('video_2'),
          title: Value('Song 2'),
          artist: Value('Artist 2'),
          addedAt: Value(DateTime.now()),
        ),
      );

      final song = await libraryDao.getLikedSong('video_1');
      expect(song, isNotNull);
      expect(song!.videoId, 'video_1');
      expect(song.title, 'Song 1');

      final nullSong = await libraryDao.getLikedSong('video_3');
      expect(nullSong, isNull);
    });

    test('insert likesong upsert on conflict', () async {
      await libraryDao.insertLikedSong(
        LikedSongsCompanion(
          videoId: Value('video_1'),
          title: Value('Original'),
          artist: Value('Artist'),
          addedAt: Value(DateTime.now()),
        ),
      );
      await libraryDao.insertLikedSong(
        LikedSongsCompanion(
          videoId: Value('video_1'),
          title: Value('Updated'),
          artist: Value('Artist'),
          addedAt: Value(DateTime.now()),
        ),
      );

      final songs = await libraryDao.getAllLikedSongs();
      expect(songs.length, 1);
      expect(songs.first.title, 'Updated');
    });

    test('delete liked song', () async {
      await libraryDao.insertLikedSong(
        LikedSongsCompanion(
          videoId: Value('test_video'),
          title: Value('Test Song'),
          artist: Value('Test Artist'),
          addedAt: Value(DateTime.now()),
        ),
      );

      await libraryDao.deleteLikedSong('test_video');
      final songs = await libraryDao.getAllLikedSongs();
      expect(songs, isEmpty);
    });

    test('delete non-existing liked song does not error', () async {
      await libraryDao.deleteLikedSong('nonexistent');
      final songs = await libraryDao.getAllLikedSongs();
      expect(songs, isEmpty);
    });

    test('insert and retrieve followed artist', () async {
      await libraryDao.insertFollowedArtist(
        FollowedArtistsCompanion(
          artistId: Value('artist_1'),
          name: Value('Test Artist'),
          thumbnailUrl: Value('https://example.com/artist.jpg'),
        ),
      );

      final artists = await libraryDao.getAllFollowedArtists();
      expect(artists.length, 1);
      expect(artists.first.name, 'Test Artist');
    });

    test('getFollowedArtist returns null for non-existing artistId', () async {
      final artist = await libraryDao.getFollowedArtist('nonexistent');
      expect(artist, isNull);
    });

    test('getFollowedArtist returns the correct artist', () async {
      await libraryDao.insertFollowedArtist(
        FollowedArtistsCompanion(
          artistId: Value('artist_1'),
          name: Value('Artist 1'),
        ),
      );
      await libraryDao.insertFollowedArtist(
        FollowedArtistsCompanion(
          artistId: Value('artist_2'),
          name: Value('Artist 2'),
        ),
      );

      final artist = await libraryDao.getFollowedArtist('artist_1');
      expect(artist, isNotNull);
      expect(artist!.name, 'Artist 1');

      final nullArtist = await libraryDao.getFollowedArtist('artist_3');
      expect(nullArtist, isNull);
    });

    test('delete followed artist', () async {
      await libraryDao.insertFollowedArtist(
        FollowedArtistsCompanion(
          artistId: Value('artist_1'),
          name: Value('Test Artist'),
        ),
      );

      await libraryDao.deleteFollowedArtist('artist_1');
      final artists = await libraryDao.getAllFollowedArtists();
      expect(artists, isEmpty);
    });

    test('delete non-existing followed artist does not error', () async {
      await libraryDao.deleteFollowedArtist('nonexistent');
      final artists = await libraryDao.getAllFollowedArtists();
      expect(artists, isEmpty);
    });

    test('followed artist upsert on conflict', () async {
      await libraryDao.insertFollowedArtist(
        FollowedArtistsCompanion(
          artistId: Value('artist_1'),
          name: Value('Original'),
        ),
      );
      await libraryDao.insertFollowedArtist(
        FollowedArtistsCompanion(
          artistId: Value('artist_1'),
          name: Value('Updated'),
        ),
      );

      final artists = await libraryDao.getAllFollowedArtists();
      expect(artists.length, 1);
      expect(artists.first.name, 'Updated');
    });

    group('LikedAlbums', () {
      test('insert and retrieve liked album', () async {
        await libraryDao.insertLikedAlbum(
          LikedAlbumsCompanion(
            albumId: Value('album_1'),
            name: Value('Test Album'),
            artistName: Value('Test Artist'),
            thumbnailUrl: Value('https://example.com/album.jpg'),
            year: Value(2024),
            addedAt: Value(DateTime.now()),
          ),
        );

        final albums = await libraryDao.getAllLikedAlbums();
        expect(albums.length, 1);
        expect(albums.first.albumId, 'album_1');
        expect(albums.first.name, 'Test Album');
        expect(albums.first.year, 2024);
      });

      test('getLikedAlbum returns null for non-existing albumId', () async {
        final album = await libraryDao.getLikedAlbum('nonexistent');
        expect(album, isNull);
      });

      test('getLikedAlbum returns correct album', () async {
        await libraryDao.insertLikedAlbum(
          LikedAlbumsCompanion(
            albumId: Value('album_1'),
            name: Value('Album 1'),
            artistName: Value('Artist'),
            addedAt: Value(DateTime.now()),
          ),
        );

        final album = await libraryDao.getLikedAlbum('album_1');
        expect(album, isNotNull);
        expect(album!.name, 'Album 1');

        final nullAlbum = await libraryDao.getLikedAlbum('album_2');
        expect(nullAlbum, isNull);
      });

      test('delete liked album', () async {
        await libraryDao.insertLikedAlbum(
          LikedAlbumsCompanion(
            albumId: Value('album_1'),
            name: Value('Test Album'),
            artistName: Value('Artist'),
            addedAt: Value(DateTime.now()),
          ),
        );

        await libraryDao.deleteLikedAlbum('album_1');
        final albums = await libraryDao.getAllLikedAlbums();
        expect(albums, isEmpty);
      });

      test('liked album upsert on conflict', () async {
        await libraryDao.insertLikedAlbum(
          LikedAlbumsCompanion(
            albumId: Value('album_1'),
            name: Value('Original'),
            artistName: Value('Artist'),
            addedAt: Value(DateTime.now()),
          ),
        );
        await libraryDao.insertLikedAlbum(
          LikedAlbumsCompanion(
            albumId: Value('album_1'),
            name: Value('Updated'),
            artistName: Value('Artist'),
            addedAt: Value(DateTime.now()),
          ),
        );

        final albums = await libraryDao.getAllLikedAlbums();
        expect(albums.length, 1);
        expect(albums.first.name, 'Updated');
      });
    });

    group('LikedPlaylists', () {
      test('insert and retrieve liked playlist', () async {
        await libraryDao.insertLikedPlaylist(
          LikedPlaylistsCompanion(
            playlistId: Value('playlist_1'),
            name: Value('Test Playlist'),
            thumbnailUrl: Value('https://example.com/playlist.jpg'),
            videoCount: Value(10),
            addedAt: Value(DateTime.now()),
          ),
        );

        final playlists = await libraryDao.getAllLikedPlaylists();
        expect(playlists.length, 1);
        expect(playlists.first.playlistId, 'playlist_1');
        expect(playlists.first.name, 'Test Playlist');
        expect(playlists.first.videoCount, 10);
      });

      test(
        'getLikedPlaylist returns null for non-existing playlistId',
        () async {
          final playlist = await libraryDao.getLikedPlaylist('nonexistent');
          expect(playlist, isNull);
        },
      );

      test('getLikedPlaylist returns correct playlist', () async {
        await libraryDao.insertLikedPlaylist(
          LikedPlaylistsCompanion(
            playlistId: Value('p1'),
            name: Value('Playlist 1'),
            addedAt: Value(DateTime.now()),
          ),
        );

        final playlist = await libraryDao.getLikedPlaylist('p1');
        expect(playlist, isNotNull);
        expect(playlist!.name, 'Playlist 1');

        final nullPlaylist = await libraryDao.getLikedPlaylist('p2');
        expect(nullPlaylist, isNull);
      });

      test('delete liked playlist', () async {
        await libraryDao.insertLikedPlaylist(
          LikedPlaylistsCompanion(
            playlistId: Value('playlist_1'),
            name: Value('Test Playlist'),
            addedAt: Value(DateTime.now()),
          ),
        );

        await libraryDao.deleteLikedPlaylist('playlist_1');
        final playlists = await libraryDao.getAllLikedPlaylists();
        expect(playlists, isEmpty);
      });

      test('liked playlist upsert on conflict', () async {
        await libraryDao.insertLikedPlaylist(
          LikedPlaylistsCompanion(
            playlistId: Value('p1'),
            name: Value('Original'),
            addedAt: Value(DateTime.now()),
          ),
        );
        await libraryDao.insertLikedPlaylist(
          LikedPlaylistsCompanion(
            playlistId: Value('p1'),
            name: Value('Updated'),
            addedAt: Value(DateTime.now()),
          ),
        );

        final playlists = await libraryDao.getAllLikedPlaylists();
        expect(playlists.length, 1);
        expect(playlists.first.name, 'Updated');
      });
    });

    test('empty liked songs list', () async {
      final songs = await libraryDao.getAllLikedSongs();
      expect(songs, isEmpty);
    });

    test('empty followed artists list', () async {
      final artists = await libraryDao.getAllFollowedArtists();
      expect(artists, isEmpty);
    });

    test('empty liked albums list', () async {
      final albums = await libraryDao.getAllLikedAlbums();
      expect(albums, isEmpty);
    });

    test('empty liked playlists list', () async {
      final playlists = await libraryDao.getAllLikedPlaylists();
      expect(playlists, isEmpty);
    });

    test('getForgottenFavorites deduplicates duplicate history rows', () async {
      await libraryDao.insertLikedSong(
        LikedSongsCompanion(
          videoId: Value('video_1'),
          title: Value('Song 1'),
          artist: Value('Artist 1'),
          addedAt: Value(DateTime.now()),
        ),
      );
      final oldPlay = DateTime.now().subtract(const Duration(days: 60));
      await historyDao.insertHistoryRaw(
        'video_1',
        'Song 1',
        'Artist 1',
        playedAt: oldPlay,
      );
      await historyDao.insertHistoryRaw(
        'video_1',
        'Song 1',
        'Artist 1',
        playedAt: oldPlay.subtract(const Duration(days: 1)),
      );

      final forgotten = await libraryDao.getForgottenFavorites(daysLimit: 30);
      expect(forgotten.length, 1);
      expect(forgotten.first.videoId, 'video_1');
    });

    test('getForgottenFavorites uses latest play date per videoId', () async {
      await libraryDao.insertLikedSong(
        LikedSongsCompanion(
          videoId: Value('video_1'),
          title: Value('Song 1'),
          artist: Value('Artist 1'),
          addedAt: Value(DateTime.now()),
        ),
      );
      await historyDao.insertHistoryRaw(
        'video_1',
        'Song 1',
        'Artist 1',
        playedAt: DateTime.now().subtract(const Duration(days: 60)),
      );
      await historyDao.insertHistoryRaw(
        'video_1',
        'Song 1',
        'Artist 1',
        playedAt: DateTime.now().subtract(const Duration(days: 5)),
      );

      final forgotten = await libraryDao.getForgottenFavorites(daysLimit: 30);
      expect(forgotten, isEmpty);
    });
  });

  group('PlaylistsDao', () {
    test('create and retrieve playlist', () async {
      await playlistsDao.createPlaylist(
        'My Playlist',
        description: 'A test playlist',
      );
      final playlists = await playlistsDao.getAllPlaylists();
      expect(playlists.length, 1);
      expect(playlists.first.name, 'My Playlist');
      expect(playlists.first.description, 'A test playlist');
    });

    test('getPlaylist returns null for non-existing id', () async {
      final playlist = await playlistsDao.getPlaylist(999);
      expect(playlist, isNull);
    });

    test('getPlaylist returns correct playlist', () async {
      final id = await playlistsDao.createPlaylist('Test', description: 'desc');
      final playlist = await playlistsDao.getPlaylist(id);
      expect(playlist, isNotNull);
      expect(playlist!.name, 'Test');
      expect(playlist.description, 'desc');
    });

    test('updatePlaylist updates name only', () async {
      final id = await playlistsDao.createPlaylist('Original');
      await playlistsDao.updatePlaylist(id, name: 'Updated');
      final playlist = await playlistsDao.getPlaylist(id);
      expect(playlist!.name, 'Updated');
    });

    test('updatePlaylist updates description only', () async {
      final id = await playlistsDao.createPlaylist(
        'Test',
        description: 'Original',
      );
      await playlistsDao.updatePlaylist(id, description: 'Updated');
      final playlist = await playlistsDao.getPlaylist(id);
      expect(playlist!.description, 'Updated');
    });

    test('updatePlaylist updates both name and description', () async {
      final id = await playlistsDao.createPlaylist(
        'Original Name',
        description: 'Original Desc',
      );
      await playlistsDao.updatePlaylist(
        id,
        name: 'New Name',
        description: 'New Desc',
      );
      final playlist = await playlistsDao.getPlaylist(id);
      expect(playlist!.name, 'New Name');
      expect(playlist.description, 'New Desc');
    });

    test('delete playlist removes entries', () async {
      final id = await playlistsDao.createPlaylist('Test');
      await playlistsDao.addEntry(id, 'video_1', 0);
      await playlistsDao.addEntry(id, 'video_2', 1);

      await playlistsDao.deletePlaylist(id);
      final playlists = await playlistsDao.getAllPlaylists();
      expect(playlists, isEmpty);
    });

    test('add and retrieve playlist entries ordered', () async {
      final id = await playlistsDao.createPlaylist('Test');
      await playlistsDao.addEntry(id, 'video_2', 1);
      await playlistsDao.addEntry(id, 'video_1', 0);

      final entries = await playlistsDao.getPlaylistEntries(id);
      expect(entries.length, 2);
      expect(entries.first.videoId, 'video_1');
      expect(entries.last.videoId, 'video_2');
    });

    test('removeEntry removes only the specified entry', () async {
      final id = await playlistsDao.createPlaylist('Test');
      await playlistsDao.addEntry(id, 'video_1', 0);
      await playlistsDao.addEntry(id, 'video_2', 1);
      await playlistsDao.addEntry(id, 'video_3', 2);

      await playlistsDao.removeEntry(id, 'video_2');
      final entries = await playlistsDao.getPlaylistEntries(id);
      expect(entries.length, 2);
      expect(entries.map((e) => e.videoId), contains('video_1'));
      expect(entries.map((e) => e.videoId), contains('video_3'));
      expect(entries.map((e) => e.videoId), isNot(contains('video_2')));
    });

    test('reorderEntries updates positions', () async {
      final id = await playlistsDao.createPlaylist('Test');
      await playlistsDao.addEntry(id, 'video_a', 0);
      await playlistsDao.addEntry(id, 'video_b', 1);
      await playlistsDao.addEntry(id, 'video_c', 2);

      await playlistsDao.reorderEntries(id, ['video_c', 'video_a', 'video_b']);
      final entries = await playlistsDao.getPlaylistEntries(id);
      expect(entries.length, 3);
      expect(entries[0].videoId, 'video_c');
      expect(entries[1].videoId, 'video_a');
      expect(entries[2].videoId, 'video_b');
    });

    test('empty playlist entries', () async {
      final id = await playlistsDao.createPlaylist('Empty');
      final entries = await playlistsDao.getPlaylistEntries(id);
      expect(entries, isEmpty);
    });

    test('createPlaylist without description sets null', () async {
      final id = await playlistsDao.createPlaylist('No Desc');
      final playlist = await playlistsDao.getPlaylist(id);
      expect(playlist!.description, isNull);
    });

    test('getAllPlaylists returns empty when no playlists', () async {
      final playlists = await playlistsDao.getAllPlaylists();
      expect(playlists, isEmpty);
    });
  });

  group('DownloadsDao', () {
    test('insert and retrieve download', () async {
      await downloadsDao.insertDownload(
        DownloadsCompanion(
          videoId: Value('video_1'),
          title: Value('Test Song'),
          artist: Value('Test Artist'),
          status: Value('pending'),
          thumbnailUrl: Value('https://example.com/thumb.jpg'),
        ),
      );

      final downloads = await downloadsDao.getAllDownloads();
      expect(downloads.length, 1);
      expect(downloads.first.status, 'pending');
      expect(downloads.first.title, 'Test Song');
    });

    test('getDownload returns null for non-existing videoId', () async {
      final download = await downloadsDao.getDownload('nonexistent');
      expect(download, isNull);
    });

    test('getDownload returns correct download', () async {
      await downloadsDao.insertDownload(
        DownloadsCompanion(
          videoId: Value('video_1'),
          title: Value('Song 1'),
          artist: Value('Artist 1'),
          status: Value('downloading'),
        ),
      );
      await downloadsDao.insertDownload(
        DownloadsCompanion(
          videoId: Value('video_2'),
          title: Value('Song 2'),
          artist: Value('Artist 2'),
          status: Value('completed'),
        ),
      );

      final d1 = await downloadsDao.getDownload('video_1');
      expect(d1, isNotNull);
      expect(d1!.status, 'downloading');
      expect(d1.videoId, 'video_1');

      final dMissing = await downloadsDao.getDownload('video_3');
      expect(dMissing, isNull);
    });

    test('update download status', () async {
      await downloadsDao.insertDownload(
        DownloadsCompanion(
          videoId: Value('video_1'),
          title: Value('Test Song'),
          artist: Value('Test Artist'),
          status: Value('pending'),
        ),
      );

      await downloadsDao.updateStatus('video_1', 'completed');
      final download = await downloadsDao.getDownload('video_1');
      expect(download?.status, 'completed');
    });

    test('updateStatus for non-existing does not throw', () async {
      await downloadsDao.updateStatus('nonexistent', 'completed');
    });

    test('delete download removes the record', () async {
      await downloadsDao.insertDownload(
        DownloadsCompanion(
          videoId: Value('video_1'),
          title: Value('Song 1'),
          artist: Value('Artist 1'),
          status: Value('completed'),
        ),
      );
      await downloadsDao.insertDownload(
        DownloadsCompanion(
          videoId: Value('video_2'),
          title: Value('Song 2'),
          artist: Value('Artist 2'),
          status: Value('pending'),
        ),
      );

      await downloadsDao.deleteDownload('video_1');
      final downloads = await downloadsDao.getAllDownloads();
      expect(downloads.length, 1);
      expect(downloads.first.videoId, 'video_2');
    });

    test('deleteDownload for non-existing does not throw', () async {
      await downloadsDao.deleteDownload('nonexistent');
    });

    test('empty downloads list', () async {
      final downloads = await downloadsDao.getAllDownloads();
      expect(downloads, isEmpty);
    });

    test('upsert download replaces existing', () async {
      await downloadsDao.insertDownload(
        DownloadsCompanion(
          videoId: Value('video_1'),
          title: Value('Original'),
          artist: Value('Artist'),
          status: Value('pending'),
        ),
      );
      await downloadsDao.insertDownload(
        DownloadsCompanion(
          videoId: Value('video_1'),
          title: Value('Original'),
          artist: Value('Artist'),
          status: Value('completed'),
        ),
      );

      final download = await downloadsDao.getDownload('video_1');
      expect(download!.status, 'completed');
    });

    test(
      'watchCompletedDownloads emits only completed, newest first',
      () async {
        final older = DateTime.now().subtract(const Duration(hours: 2));
        final newer = DateTime.now();

        await downloadsDao.insertDownload(
          DownloadsCompanion(
            videoId: Value('video_1'),
            title: Value('Song 1'),
            artist: Value('Artist 1'),
            status: Value('completed'),
            downloadedAt: Value(older),
          ),
        );
        await downloadsDao.insertDownload(
          DownloadsCompanion(
            videoId: Value('video_2'),
            title: Value('Song 2'),
            artist: Value('Artist 2'),
            status: Value('completed'),
            downloadedAt: Value(newer),
          ),
        );
        await downloadsDao.insertDownload(
          DownloadsCompanion(
            videoId: Value('video_3'),
            title: Value('Song 3'),
            artist: Value('Artist 3'),
            status: Value('downloading'),
          ),
        );

        final rows = await downloadsDao.watchCompletedDownloads().first;
        expect(rows.length, 2);
        expect(rows.map((r) => r.videoId), ['video_2', 'video_1']);
      },
    );

    test('getIncompleteDownloads returns only non-completed rows', () async {
      await downloadsDao.insertDownload(
        DownloadsCompanion(
          videoId: Value('video_1'),
          title: Value('Song 1'),
          artist: Value('Artist 1'),
          status: Value('completed'),
        ),
      );
      await downloadsDao.insertDownload(
        DownloadsCompanion(
          videoId: Value('video_2'),
          title: Value('Song 2'),
          artist: Value('Artist 2'),
          status: Value('downloading'),
          localPath: Value('/tmp/partial.mp4'),
        ),
      );

      final incomplete = await downloadsDao.getIncompleteDownloads();
      expect(incomplete.length, 1);
      expect(incomplete.first.videoId, 'video_2');
      expect(incomplete.first.localPath, '/tmp/partial.mp4');
    });

    test('deleteIncompleteDownloads removes only non-completed rows', () async {
      await downloadsDao.insertDownload(
        DownloadsCompanion(
          videoId: Value('video_1'),
          title: Value('Song 1'),
          artist: Value('Artist 1'),
          status: Value('completed'),
        ),
      );
      await downloadsDao.insertDownload(
        DownloadsCompanion(
          videoId: Value('video_2'),
          title: Value('Song 2'),
          artist: Value('Artist 2'),
          status: Value('downloading'),
        ),
      );

      final deleted = await downloadsDao.deleteIncompleteDownloads();
      expect(deleted, 1);

      final remaining = await downloadsDao.getAllDownloads();
      expect(remaining.length, 1);
      expect(remaining.first.videoId, 'video_1');
    });
  });

  group('HistoryDao', () {
    test('record and retrieve play history', () async {
      await historyDao.recordPlay('video_1', 'Song 1', 'Artist 1');
      await historyDao.recordPlay('video_2', 'Song 2', 'Artist 2');

      final history = await historyDao.getRecentHistory();
      expect(history.length, 2);
      final titles = history.map((h) => h.title).toSet();
      expect(titles, contains('Song 1'));
      expect(titles, contains('Song 2'));
    });

    test('increment play count on replay', () async {
      await historyDao.recordPlay('video_1', 'Song 1', 'Artist 1');
      await historyDao.recordPlay('video_1', 'Song 1', 'Artist 1');

      final history = await historyDao.getRecentHistory();
      expect(history.length, 1);
      expect(history.first.playCount, 2);
    });

    test('increment play count many times', () async {
      for (var i = 0; i < 5; i++) {
        await historyDao.recordPlay('video_1', 'Song 1', 'Artist 1');
      }

      final history = await historyDao.getRecentHistory();
      expect(history.length, 1);
      expect(history.first.playCount, 5);
    });

    test('clear history', () async {
      await historyDao.recordPlay('video_1', 'Song 1', 'Artist 1');
      await historyDao.clearHistory();

      final history = await historyDao.getRecentHistory();
      expect(history, isEmpty);
    });

    test(
      'deleteHistoryEntry removes all rows for a videoId including duplicates',
      () async {
        await historyDao.insertHistoryRaw(
          'video_1',
          'Song 1',
          'Artist 1',
          playedAt: DateTime(2025, 1, 2),
          playCount: 3,
        );
        await historyDao.insertHistoryRaw(
          'video_1',
          'Song 1',
          'Artist 1',
          playedAt: DateTime(2025, 1, 1),
          playCount: 1,
        );
        await historyDao.insertHistoryRaw(
          'video_2',
          'Song 2',
          'Artist 2',
          playedAt: DateTime(2025, 1, 3),
          playCount: 2,
        );

        await historyDao.deleteHistoryEntry('video_1');

        final history = await historyDao.getRecentHistory();
        expect(history.length, 1);
        expect(history.single.videoId, 'video_2');
      },
    );

    test(
      'deleteHistoryEntries removes multiple videoIds and ignores empty list',
      () async {
        await historyDao.recordPlay('video_1', 'Song 1', 'Artist 1');
        await historyDao.recordPlay('video_2', 'Song 2', 'Artist 2');
        await historyDao.recordPlay('video_3', 'Song 3', 'Artist 3');

        await historyDao.deleteHistoryEntries(const []);
        expect((await historyDao.getRecentHistory()).length, 3);

        await historyDao.deleteHistoryEntries(['video_1', 'video_3']);

        final history = await historyDao.getRecentHistory();
        expect(history.length, 1);
        expect(history.single.videoId, 'video_2');
      },
    );

    test(
      'restoreHistoryCompanions restores metadata and avoids duplicates',
      () async {
        final playedAt = DateTime(2025, 5, 10, 14, 30);
        await historyDao.recordPlay('video_1', 'Song 1', 'Artist 1');

        await historyDao.restoreHistoryCompanions([
          HistoryCompanion(
            videoId: const Value('video_1'),
            title: const Value('Song 1'),
            artist: const Value('Artist 1'),
            thumbnailUrl: const Value('https://example.com/thumb.jpg'),
            playedAt: Value(playedAt),
            playCount: const Value(7),
            duration: const Value(240),
            isVideo: const Value(false),
            isExplicit: const Value(true),
            contentType: const Value('episode'),
            podcastBrowseId: const Value('MPSP123'),
          ),
        ]);

        final rows = await db.select(db.history).get();
        expect(rows.length, 1);
        expect(rows.single.videoId, 'video_1');
        expect(rows.single.playedAt, playedAt);
        expect(rows.single.playCount, 7);
        expect(rows.single.duration, 240);
        expect(rows.single.isExplicit, isTrue);
        expect(rows.single.contentType, 'episode');
        expect(rows.single.podcastBrowseId, 'MPSP123');
      },
    );

    test(
      'watchHistoryCount counts distinct videoIds across duplicates',
      () async {
        await historyDao.insertHistoryRaw(
          'video_1',
          'Song 1',
          'Artist 1',
          playedAt: DateTime(2025, 1, 2),
        );
        await historyDao.insertHistoryRaw(
          'video_1',
          'Song 1',
          'Artist 1',
          playedAt: DateTime(2025, 1, 1),
        );
        await historyDao.insertHistoryRaw(
          'video_2',
          'Song 2',
          'Artist 2',
          playedAt: DateTime(2025, 1, 3),
        );

        expect(await historyDao.watchHistoryCount().first, 2);
      },
    );

    test('watchHistory deduplicates and sorts across newest, oldest, titleAsc, titleDesc with limit', () async {
      await historyDao.insertHistoryRaw(
        'v1',
        'Bravo',
        'Artist B',
        playedAt: DateTime(2025, 1, 1),
      );
      await historyDao.insertHistoryRaw(
        'v1',
        'Bravo',
        'Artist B',
        playedAt: DateTime(2025, 1, 5),
      );
      await historyDao.insertHistoryRaw(
        'v2',
        'Alpha',
        'Artist A',
        playedAt: DateTime(2025, 1, 3),
      );
      await historyDao.insertHistoryRaw(
        'v3',
        'Charlie',
        'Artist C',
        playedAt: DateTime(2025, 1, 2),
      );

      final newest = await historyDao
          .watchHistory(limit: 2, sort: HistorySortOrder.newestFirst)
          .first;
      expect(newest.map((e) => e.videoId), ['v1', 'v2']);

      final oldest = await historyDao
          .watchHistory(limit: 2, sort: HistorySortOrder.oldestFirst)
          .first;
      expect(oldest.map((e) => e.videoId), ['v3', 'v2']);

      final asc = await historyDao
          .watchHistory(limit: 3, sort: HistorySortOrder.titleAsc)
          .first;
      expect(asc.map((e) => e.title), ['Alpha', 'Bravo', 'Charlie']);

      final desc = await historyDao
          .watchHistory(limit: 3, sort: HistorySortOrder.titleDesc)
          .first;
      expect(desc.map((e) => e.title), ['Charlie', 'Bravo', 'Alpha']);
    });

    test('watchHistorySearch finds matches beyond recent 50 and escapes LIKE wildcards', () async {
      await historyDao.insertHistoryRaw(
        'old_gem',
        '100% Pure_Love',
        'Vintage Artist',
        playedAt: DateTime(2020, 1, 1),
      );
      for (var i = 0; i < 55; i++) {
        await historyDao.insertHistoryRaw(
          'recent_$i',
          'Track $i',
          'Artist $i',
          playedAt: DateTime(2025, 1, 1).add(Duration(minutes: i)),
        );
      }

      final exactWildcard = await historyDao
          .watchHistorySearch('100% Pure_')
          .first;
      expect(exactWildcard.map((e) => e.videoId), ['old_gem']);

      final noFalseWildcard = await historyDao
          .watchHistorySearch('100X PureY')
          .first;
      expect(noFalseWildcard, isEmpty);
    });

    test('watchHistorySearch deduplicates same title and artist across different videoIds', () async {
      await historyDao.insertHistoryRaw(
        'vid_old',
        'Folded',
        'Kehlani',
        playedAt: DateTime(2025, 1, 1),
      );
      await historyDao.insertHistoryRaw(
        'vid_latest',
        ' folded ',
        'KEHLANI',
        playedAt: DateTime(2025, 6, 1),
      );
      await historyDao.insertHistoryRaw(
        'vid_mid',
        'Folded',
        'Kehlani',
        playedAt: DateTime(2025, 3, 1),
      );
      await historyDao.insertHistoryRaw(
        'ep_same_title',
        'Folded',
        'Kehlani',
        playedAt: DateTime(2025, 2, 1),
        contentType: 'episode',
      );

      final results = await historyDao.watchHistorySearch('folded').first;
      expect(results.length, 2);
      expect(results.map((e) => e.videoId), ['vid_latest', 'ep_same_title']);
    });

    test(
      'deleteHistorySince removes only rows played at or after cutoff',
      () async {
        final now = DateTime(2025, 6, 1, 12, 0);
        await historyDao.insertHistoryRaw(
          'recent',
          'Recent',
          'Artist',
          playedAt: now.subtract(const Duration(minutes: 20)),
        );
        await historyDao.insertHistoryRaw(
          'older',
          'Older',
          'Artist',
          playedAt: now.subtract(const Duration(hours: 3)),
        );

        await historyDao.deleteHistorySince(
          now.subtract(const Duration(hours: 1)),
        );

        final remaining = await historyDao.getRecentHistory();
        expect(remaining.map((e) => e.videoId), ['older']);
      },
    );

    test('recordPlay with thumbnail URL', () async {
      await historyDao.recordPlay(
        'video_1',
        'Song 1',
        'Artist 1',
        thumbnailUrl: 'https://example.com/thumb.jpg',
      );

      final history = await historyDao.getRecentHistory();
      expect(history.length, 1);
      expect(history.first.thumbnailUrl, 'https://example.com/thumb.jpg');
    });

    test('recordPlay thumbnail persists across replays', () async {
      await historyDao.recordPlay(
        'video_1',
        'Song 1',
        'Artist 1',
        thumbnailUrl: 'https://example.com/thumb.jpg',
      );
      await historyDao.recordPlay('video_1', 'Song 1', 'Artist 1');

      final history = await historyDao.getRecentHistory();
      expect(history.length, 1);
      expect(history.first.thumbnailUrl, 'https://example.com/thumb.jpg');
    });

    test('empty history list', () async {
      final history = await historyDao.getRecentHistory();
      expect(history, isEmpty);
    });

    test('getRecentHistory respects limit', () async {
      for (var i = 0; i < 10; i++) {
        await historyDao.recordPlay('video_$i', 'Song $i', 'Artist $i');
      }

      final limited = await historyDao.getRecentHistory(limit: 3);
      expect(limited.length, 3);
    });

    test('getMostPlayedSongs deduplicates by videoId', () async {
      await historyDao.insertHistoryRaw(
        'video_1',
        'Song 1',
        'Artist 1',
        playedAt: DateTime(2024, 1, 2),
        playCount: 10,
      );
      await historyDao.insertHistoryRaw(
        'video_1',
        'Song 1',
        'Artist 1',
        playedAt: DateTime(2024, 1, 1),
        playCount: 5,
      );
      await historyDao.insertHistoryRaw(
        'video_2',
        'Song 2',
        'Artist 2',
        playedAt: DateTime(2024, 1, 1),
        playCount: 8,
      );

      final mostPlayed = await historyDao.getMostPlayedSongs();
      expect(mostPlayed.length, 2);
      expect(mostPlayed.map((h) => h.videoId).toSet(), {'video_1', 'video_2'});
      expect(mostPlayed.first.videoId, 'video_1');
      expect(mostPlayed.first.playCount, 10);
    });

    test('insert and retrieve search history', () async {
      await historyDao.insertSearchEntry('test query');
      await historyDao.insertSearchEntry('another query');

      final searches = await historyDao.getRecentSearches();
      expect(searches.length, 2);
      final queries = searches.map((s) => s.query).toSet();
      expect(queries, contains('test query'));
      expect(queries, contains('another query'));
    });

    test('clear search history', () async {
      await historyDao.insertSearchEntry('test');
      await historyDao.clearSearchHistory();

      final searches = await historyDao.getRecentSearches();
      expect(searches, isEmpty);
    });

    test('empty search history', () async {
      final searches = await historyDao.getRecentSearches();
      expect(searches, isEmpty);
    });

    test('getRecentSearches respects limit', () async {
      for (var i = 0; i < 20; i++) {
        await historyDao.insertSearchEntry('query_$i');
      }

      final limited = await historyDao.getRecentSearches(limit: 5);
      expect(limited.length, 5);
    });

    test('insertSearchEntry upserts the same query once', () async {
      await historyDao.insertSearchEntry('Angie Stone');
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await historyDao.insertSearchEntry('angie stone');

      final searches = await historyDao.getRecentSearches();
      expect(searches, hasLength(1));
      expect(searches.single.query, 'angie stone');
      expect(searches.single.queryKey, 'angie stone');
    });

    test('deleteSearchEntry matches ignoring case', () async {
      await historyDao.insertSearchEntry('Angie Stone');
      await historyDao.deleteSearchEntry('angie stone');
      expect(await historyDao.getRecentSearches(), isEmpty);
    });

    test('insertSearchEntryRaw keeps the newer timestamp', () async {
      final older = DateTime(2024, 1, 1);
      final newer = DateTime(2025, 6, 1);
      await historyDao.insertSearchEntryRaw('Angie Stone', searchedAt: newer);
      await historyDao.insertSearchEntryRaw('angie stone', searchedAt: older);

      final searches = await historyDao.getRecentSearches();
      expect(searches, hasLength(1));
      expect(searches.single.query, 'Angie Stone');
      expect(searches.single.searchedAt, newer);
    });
  });

  group('PlayEvents & v28 migration', () {
    test('recordPlay inserts play_events with playCount = 1', () async {
      await historyDao.recordPlay(
        'vid_1',
        'Track 1',
        'Artist 1',
        duration: 200,
        thumbnailUrl: 'https://example.com/1.jpg',
      );
      await historyDao.recordPlay('vid_1', 'Track 1', 'Artist 1');

      final events = await historyDao.getPlayEvents();
      expect(events, hasLength(2));
      expect(events.every((e) => e.playCount == 1), isTrue);
      expect(
        events.every((e) => e.thumbnailUrl == 'https://example.com/1.jpg'),
        isTrue,
      );
      expect(events.every((e) => e.duration == 200), isTrue);
    });

    test(
      'history deletions and restore stay synced with play_events',
      () async {
        final now = DateTime(2026, 12, 20, 12);
        await historyDao.insertHistoryRaw(
          'keep',
          'Keep',
          'Artist',
          playedAt: now.subtract(const Duration(days: 3)),
          playCount: 2,
        );
        await historyDao.insertPlayEventRaw(
          'keep',
          'Keep',
          'Artist',
          playedAt: now.subtract(const Duration(days: 3)),
          playCount: 2,
        );
        await historyDao.insertHistoryRaw(
          'drop_one',
          'Drop One',
          'Artist',
          playedAt: now,
          playCount: 1,
        );
        await historyDao.insertPlayEventRaw(
          'drop_one',
          'Drop One',
          'Artist',
          playedAt: now,
        );

        await historyDao.deleteHistoryEntry('drop_one');
        expect((await historyDao.getPlayEvents()).map((e) => e.videoId), [
          'keep',
        ]);

        await historyDao.restoreHistoryCompanions([
          HistoryCompanion(
            videoId: const Value('drop_one'),
            title: const Value('Drop One'),
            artist: const Value('Artist'),
            playedAt: Value(now),
            playCount: const Value(3),
          ),
        ]);
        final restored = (await historyDao.getPlayEvents())
            .where((e) => e.videoId == 'drop_one')
            .toList();
        expect(restored, hasLength(1));
        expect(restored.single.playCount, 3);

        await historyDao.deleteHistorySince(
          now.subtract(const Duration(hours: 1)),
        );
        expect((await historyDao.getPlayEvents()).map((e) => e.videoId), [
          'keep',
        ]);

        await historyDao.deleteHistoryEntries(['keep']);
        expect(await historyDao.getPlayEvents(), isEmpty);

        await historyDao.recordPlay('clr', 'Clear', 'Artist');
        await historyDao.clearHistory();
        expect(await historyDao.getPlayEvents(), isEmpty);
      },
    );

    test('updateSongMetadata updates play_events rows', () async {
      await historyDao.recordPlay('meta_1', 'Song', 'Artist');
      await db.updateSongMetadata('meta_1', 245, true);

      final events = await historyDao.getPlayEvents();
      expect(events.single.duration, 245);
      expect(events.single.isExplicit, isTrue);
    });

    test('watchPlayEventsInRange filters half-open year bounds', () async {
      await historyDao.insertPlayEventRaw(
        'y2025',
        'Old',
        'Artist',
        playedAt: DateTime(2025, 12, 31, 23, 59, 59),
      );
      await historyDao.insertPlayEventRaw(
        'y2026_a',
        'Start',
        'Artist',
        playedAt: DateTime(2026, 1, 1, 0, 0, 0),
      );
      await historyDao.insertPlayEventRaw(
        'y2026_b',
        'End',
        'Artist',
        playedAt: DateTime(2026, 12, 31, 23, 59, 59),
      );
      await historyDao.insertPlayEventRaw(
        'y2027',
        'Next',
        'Artist',
        playedAt: DateTime(2027, 1, 1, 0, 0, 0),
      );

      final rows = await historyDao
          .watchPlayEventsInRange(DateTime(2026, 1, 1), DateTime(2027, 1, 1))
          .first;
      expect(rows.map((e) => e.videoId).toSet(), {'y2026_a', 'y2026_b'});
    });

    test('v27 -> v28 migration backfills deduplicated history rows', () async {
      final t2025 = DateTime(2025, 6, 15, 10).millisecondsSinceEpoch ~/ 1000;
      final t2026Old = DateTime(2026, 3, 1, 9).millisecondsSinceEpoch ~/ 1000;
      final t2026New =
          DateTime(2026, 11, 10, 20).millisecondsSinceEpoch ~/ 1000;

      final migratedDb = AppDatabase(
        NativeDatabase.memory(
          setup: (rawDb) {
            rawDb.execute('''
              CREATE TABLE history (
                id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
                video_id TEXT NOT NULL,
                title TEXT NOT NULL,
                artist TEXT NOT NULL,
                thumbnail_url TEXT NULL,
                played_at INTEGER NOT NULL,
                play_count INTEGER NOT NULL,
                is_video INTEGER NOT NULL DEFAULT 0,
                duration INTEGER NULL,
                is_explicit INTEGER NOT NULL DEFAULT 0,
                content_type TEXT NOT NULL DEFAULT 'song',
                podcast_browse_id TEXT NULL
              )
            ''');
            rawDb.execute('''
              INSERT INTO history (video_id, title, artist, played_at, play_count, duration)
              VALUES
                ('v_2025', 'Track 2025', 'Artist A', $t2025, 4, 210),
                ('v_dup', 'Track Dup Old', 'Artist B', $t2026Old, 2, 180),
                ('v_dup', 'Track Dup New', 'Artist B', $t2026New, 7, 180)
            ''');
            rawDb.execute('PRAGMA user_version = 27');
          },
        ),
      );
      addTearDown(migratedDb.close);

      final events = await HistoryDao(migratedDb).getPlayEvents();
      expect(events, hasLength(2));

      final byId = {for (final e in events) e.videoId: e};
      expect(byId['v_2025']!.playCount, 4);
      expect(byId['v_2025']!.playedAt.year, 2025);
      expect(byId['v_dup']!.title, 'Track Dup New');
      expect(byId['v_dup']!.playCount, 7);
      expect(byId['v_dup']!.playedAt.year, 2026);
    });

    test('watchAllPlayEvents, getPlayEventsInRange, watchPlayEventYears, and uncapped getPlayEvents', () async {
      await historyDao.insertPlayEventRaw(
        'y2024',
        'Old 2024',
        'Artist',
        playedAt: DateTime(2024, 3, 10, 12),
      );
      await historyDao.insertPlayEventRaw(
        'y2026_a',
        'A',
        'Artist',
        playedAt: DateTime(2026, 2, 1, 9),
      );
      await historyDao.insertPlayEventRaw(
        'y2026_b',
        'B',
        'Artist',
        playedAt: DateTime(2026, 11, 15, 20),
      );

      final all = await historyDao.watchAllPlayEvents().first;
      expect(all.map((e) => e.videoId), ['y2026_b', 'y2026_a', 'y2024']);

      final inRange = await historyDao.getPlayEventsInRange(
        DateTime(2026, 1, 1),
        DateTime(2027, 1, 1),
      );
      expect(inRange.map((e) => e.videoId), ['y2026_b', 'y2026_a']);

      final years = await historyDao.watchPlayEventYears().first;
      expect(years, [2026, 2024]);

      final uncapped = await historyDao.getPlayEvents();
      expect(uncapped, hasLength(3));
    });
  });
}

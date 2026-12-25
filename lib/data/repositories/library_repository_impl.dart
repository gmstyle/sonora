import 'package:drift/drift.dart';

import '../../domain/models/library_models.dart';
import '../../domain/repositories/library_repository.dart';
import '../datasources/local/database.dart';
import '../datasources/local/daos/library_dao.dart';
import '../datasources/local/daos/playlists_dao.dart';
import '../datasources/local/daos/downloads_dao.dart';
import '../datasources/local/daos/history_dao.dart';

class LibraryRepositoryImpl implements LibraryRepository {
  final LibraryDao _libraryDao;
  final PlaylistsDao _playlistsDao;
  final DownloadsDao _downloadsDao;
  final HistoryDao _historyDao;

  LibraryRepositoryImpl(
    this._libraryDao,
    this._playlistsDao,
    this._downloadsDao,
    this._historyDao,
  );

  // ── Liked Songs ──────────────────────────────────────────────

  @override
  Future<List<LikedSongModel>> getAllLikedSongs() async {
    final rows = await _libraryDao.getAllLikedSongs();
    return rows.map(_mapLikedSong).toList();
  }

  @override
  Stream<List<LikedSongModel>> watchAllLikedSongs() {
    return _libraryDao.watchAllLikedSongs().map(
      (rows) => rows.map(_mapLikedSong).toList(),
    );
  }

  @override
  Future<LikedSongModel?> getLikedSong(String videoId) async {
    final row = await _libraryDao.getLikedSong(videoId);
    return row != null ? _mapLikedSong(row) : null;
  }

  @override
  Stream<LikedSongModel?> watchLikedSong(String videoId) {
    return _libraryDao
        .watchLikedSong(videoId)
        .map((row) => row != null ? _mapLikedSong(row) : null);
  }

  @override
  Future<void> toggleLikedSong(LikedSongModel song) async {
    final existing = await _libraryDao.getLikedSong(song.videoId);
    if (existing != null) {
      await _libraryDao.deleteLikedSong(song.videoId);
    } else {
      await _libraryDao.insertLikedSong(
        LikedSongsCompanion.insert(
          videoId: song.videoId,
          title: song.title,
          artist: song.artist,
          thumbnailUrl: Value(song.thumbnailUrl),
          artistId: Value(song.artistId),
          albumId: Value(song.albumId),
          artistsJson: Value(song.artistsJson),
          addedAt: song.addedAt,
          isVideo: Value(song.isVideo),
          duration: Value(song.duration),
          isExplicit: Value(song.isExplicit),
        ),
      );
    }
  }

  @override
  Future<void> ensureLikedSong(LikedSongModel song) async {
    await _libraryDao.insertLikedSong(
      LikedSongsCompanion.insert(
        videoId: song.videoId,
        title: song.title,
        artist: song.artist,
        thumbnailUrl: Value(song.thumbnailUrl),
        artistId: Value(song.artistId),
        albumId: Value(song.albumId),
        artistsJson: Value(song.artistsJson),
        addedAt: song.addedAt,
        isVideo: Value(song.isVideo),
        duration: Value(song.duration),
        isExplicit: Value(song.isExplicit),
      ),
    );
  }

  @override
  Future<void> deleteLikedSong(String videoId) =>
      _libraryDao.deleteLikedSong(videoId);

  @override
  Future<void> updateLikedSongMetadata(
    String videoId, {
    String? artistId,
    String? albumId,
    String? artistsJson,
  }) => _libraryDao.updateLikedSongMetadata(
    videoId,
    artistId: artistId,
    albumId: albumId,
    artistsJson: artistsJson,
  );

  @override
  Future<List<LikedSongModel>> getForgottenFavorites({
    int daysLimit = 30,
  }) async {
    final rows = await _libraryDao.getForgottenFavorites(daysLimit: daysLimit);
    return rows.map(_mapLikedSong).toList();
  }

  @override
  Stream<List<LikedSongModel>> watchForgottenFavorites({int daysLimit = 30}) {
    return _libraryDao
        .watchForgottenFavorites(daysLimit: daysLimit)
        .map((rows) => rows.map(_mapLikedSong).toList());
  }

  // ── Followed Artists ─────────────────────────────────────────

  @override
  Future<List<FollowedArtistModel>> getAllFollowedArtists() async {
    final rows = await _libraryDao.getAllFollowedArtists();
    return rows.map(_mapFollowedArtist).toList();
  }

  @override
  Stream<List<FollowedArtistModel>> watchAllFollowedArtists() {
    return _libraryDao.watchAllFollowedArtists().map(
      (rows) => rows.map(_mapFollowedArtist).toList(),
    );
  }

  @override
  Future<FollowedArtistModel?> getFollowedArtist(String artistId) async {
    final row = await _libraryDao.getFollowedArtist(artistId);
    return row != null ? _mapFollowedArtist(row) : null;
  }

  @override
  Stream<FollowedArtistModel?> watchFollowedArtist(String artistId) {
    return _libraryDao
        .watchFollowedArtist(artistId)
        .map((row) => row != null ? _mapFollowedArtist(row) : null);
  }

  @override
  Future<void> toggleFollowedArtist(FollowedArtistModel artist) async {
    final existing = await _libraryDao.getFollowedArtist(artist.artistId);
    if (existing != null) {
      await _libraryDao.deleteFollowedArtist(artist.artistId);
    } else {
      await _libraryDao.insertFollowedArtist(
        FollowedArtistsCompanion.insert(
          artistId: artist.artistId,
          name: artist.name,
          thumbnailUrl: Value(artist.thumbnailUrl),
          addedAt: Value(artist.addedAt),
        ),
      );
    }
  }

  @override
  Future<void> ensureFollowedArtist(FollowedArtistModel artist) async {
    await _libraryDao.insertFollowedArtist(
      FollowedArtistsCompanion.insert(
        artistId: artist.artistId,
        name: artist.name,
        thumbnailUrl: Value(artist.thumbnailUrl),
        addedAt: Value(artist.addedAt),
      ),
    );
  }

  @override
  Future<void> deleteFollowedArtist(String artistId) =>
      _libraryDao.deleteFollowedArtist(artistId);

  // ── Liked Albums ─────────────────────────────────────────────

  @override
  Future<List<LikedAlbumModel>> getAllLikedAlbums() async {
    final rows = await _libraryDao.getAllLikedAlbums();
    return rows.map(_mapLikedAlbum).toList();
  }

  @override
  Stream<List<LikedAlbumModel>> watchAllLikedAlbums() {
    return _libraryDao.watchAllLikedAlbums().map(
      (rows) => rows.map(_mapLikedAlbum).toList(),
    );
  }

  @override
  Future<LikedAlbumModel?> getLikedAlbum(String albumId) async {
    final row = await _libraryDao.getLikedAlbum(albumId);
    return row != null ? _mapLikedAlbum(row) : null;
  }

  @override
  Stream<LikedAlbumModel?> watchLikedAlbum(String albumId) {
    return _libraryDao
        .watchLikedAlbum(albumId)
        .map((row) => row != null ? _mapLikedAlbum(row) : null);
  }

  @override
  Future<void> toggleLikedAlbum(LikedAlbumModel album) async {
    final existing = await _libraryDao.getLikedAlbum(album.albumId);
    if (existing != null) {
      await _libraryDao.deleteLikedAlbum(album.albumId);
    } else {
      await _libraryDao.insertLikedAlbum(
        LikedAlbumsCompanion.insert(
          albumId: album.albumId,
          name: album.name,
          artistName: album.artistName,
          artistId: Value(album.artistId),
          thumbnailUrl: Value(album.thumbnailUrl),
          year: Value(album.year),
          addedAt: album.addedAt,
        ),
      );
    }
  }

  @override
  Future<void> ensureLikedAlbum(LikedAlbumModel album) async {
    await _libraryDao.insertLikedAlbum(
      LikedAlbumsCompanion.insert(
        albumId: album.albumId,
        name: album.name,
        artistName: album.artistName,
        artistId: Value(album.artistId),
        thumbnailUrl: Value(album.thumbnailUrl),
        year: Value(album.year),
        addedAt: album.addedAt,
      ),
    );
  }

  @override
  Future<void> deleteLikedAlbum(String albumId) =>
      _libraryDao.deleteLikedAlbum(albumId);

  // ── Liked Playlists ──────────────────────────────────────────

  @override
  Future<List<LikedPlaylistModel>> getAllLikedPlaylists() async {
    final rows = await _libraryDao.getAllLikedPlaylists();
    return rows.map(_mapLikedPlaylist).toList();
  }

  @override
  Stream<List<LikedPlaylistModel>> watchAllLikedPlaylists() {
    return _libraryDao.watchAllLikedPlaylists().map(
      (rows) => rows.map(_mapLikedPlaylist).toList(),
    );
  }

  @override
  Future<LikedPlaylistModel?> getLikedPlaylist(String playlistId) async {
    final row = await _libraryDao.getLikedPlaylist(playlistId);
    return row != null ? _mapLikedPlaylist(row) : null;
  }

  @override
  Stream<LikedPlaylistModel?> watchLikedPlaylist(String playlistId) {
    return _libraryDao
        .watchLikedPlaylist(playlistId)
        .map((row) => row != null ? _mapLikedPlaylist(row) : null);
  }

  @override
  Future<void> toggleLikedPlaylist(LikedPlaylistModel playlist) async {
    final existing = await _libraryDao.getLikedPlaylist(playlist.playlistId);
    if (existing != null) {
      await _libraryDao.deleteLikedPlaylist(playlist.playlistId);
    } else {
      await _libraryDao.insertLikedPlaylist(
        LikedPlaylistsCompanion.insert(
          playlistId: playlist.playlistId,
          name: playlist.name,
          thumbnailUrl: Value(playlist.thumbnailUrl),
          videoCount: Value(playlist.videoCount),
          addedAt: playlist.addedAt,
        ),
      );
    }
  }

  @override
  Future<void> ensureLikedPlaylist(LikedPlaylistModel playlist) async {
    await _libraryDao.insertLikedPlaylist(
      LikedPlaylistsCompanion.insert(
        playlistId: playlist.playlistId,
        name: playlist.name,
        thumbnailUrl: Value(playlist.thumbnailUrl),
        videoCount: Value(playlist.videoCount),
        addedAt: playlist.addedAt,
      ),
    );
  }

  @override
  Future<void> deleteLikedPlaylist(String playlistId) =>
      _libraryDao.deleteLikedPlaylist(playlistId);

  @override
  Future<void> updateLikedPlaylistThumbnail(
    String playlistId,
    String thumbnailUrl,
  ) => _libraryDao.updateLikedPlaylistThumbnail(playlistId, thumbnailUrl);

  // ── Liked Podcasts ────────────────────────────────────────────

  @override
  Future<List<LikedPodcastModel>> getAllLikedPodcasts() async {
    final rows = await _libraryDao.getAllLikedPodcasts();
    return rows.map(_mapLikedPodcast).toList();
  }

  @override
  Stream<List<LikedPodcastModel>> watchAllLikedPodcasts() {
    return _libraryDao.watchAllLikedPodcasts().map(
      (rows) => rows.map(_mapLikedPodcast).toList(),
    );
  }

  @override
  Future<LikedPodcastModel?> getLikedPodcast(String browseId) async {
    final row = await _libraryDao.getLikedPodcast(browseId);
    return row != null ? _mapLikedPodcast(row) : null;
  }

  @override
  Stream<LikedPodcastModel?> watchLikedPodcast(String browseId) {
    return _libraryDao
        .watchLikedPodcast(browseId)
        .map((row) => row != null ? _mapLikedPodcast(row) : null);
  }

  @override
  Future<void> toggleLikedPodcast(LikedPodcastModel podcast) async {
    final existing = await _libraryDao.getLikedPodcast(podcast.browseId);
    if (existing != null) {
      await _libraryDao.deleteLikedPodcast(podcast.browseId);
    } else {
      await _libraryDao.insertLikedPodcast(
        LikedPodcastsCompanion.insert(
          browseId: podcast.browseId,
          name: podcast.name,
          authorName: Value(podcast.authorName),
          authorId: Value(podcast.authorId),
          thumbnailUrl: Value(podcast.thumbnailUrl),
          episodeCount: Value(podcast.episodeCount),
          addedAt: podcast.addedAt,
        ),
      );
    }
  }

  @override
  Future<void> ensureLikedPodcast(LikedPodcastModel podcast) async {
    await _libraryDao.insertLikedPodcast(
      LikedPodcastsCompanion.insert(
        browseId: podcast.browseId,
        name: podcast.name,
        authorName: Value(podcast.authorName),
        authorId: Value(podcast.authorId),
        thumbnailUrl: Value(podcast.thumbnailUrl),
        episodeCount: Value(podcast.episodeCount),
        addedAt: podcast.addedAt,
      ),
    );
  }

  @override
  Future<void> deleteLikedPodcast(String browseId) =>
      _libraryDao.deleteLikedPodcast(browseId);

  // ── Liked Episodes ────────────────────────────────────────────

  @override
  Future<List<LikedEpisodeModel>> getAllLikedEpisodes() async {
    final rows = await _libraryDao.getAllLikedEpisodes();
    return rows.map(_mapLikedEpisode).toList();
  }

  @override
  Stream<List<LikedEpisodeModel>> watchAllLikedEpisodes() {
    return _libraryDao.watchAllLikedEpisodes().map(
      (rows) => rows.map(_mapLikedEpisode).toList(),
    );
  }

  @override
  Future<LikedEpisodeModel?> getLikedEpisode(String videoId) async {
    final row = await _libraryDao.getLikedEpisode(videoId);
    return row != null ? _mapLikedEpisode(row) : null;
  }

  @override
  Stream<LikedEpisodeModel?> watchLikedEpisode(String videoId) {
    return _libraryDao
        .watchLikedEpisode(videoId)
        .map((row) => row != null ? _mapLikedEpisode(row) : null);
  }

  @override
  Future<void> toggleLikedEpisode(LikedEpisodeModel episode) async {
    final existing = await _libraryDao.getLikedEpisode(episode.videoId);
    if (existing != null) {
      await _libraryDao.deleteLikedEpisode(episode.videoId);
    } else {
      await _libraryDao.insertLikedEpisode(
        LikedEpisodesCompanion.insert(
          videoId: episode.videoId,
          name: episode.name,
          browseId: Value(episode.browseId),
          podcastName: Value(episode.podcastName),
          podcastBrowseId: Value(episode.podcastBrowseId),
          thumbnailUrl: Value(episode.thumbnailUrl),
          durationSec: Value(episode.durationSec),
          date: Value(episode.date),
          addedAt: episode.addedAt,
        ),
      );
    }
  }

  @override
  Future<void> ensureLikedEpisode(LikedEpisodeModel episode) async {
    await _libraryDao.insertLikedEpisode(
      LikedEpisodesCompanion.insert(
        videoId: episode.videoId,
        name: episode.name,
        browseId: Value(episode.browseId),
        podcastName: Value(episode.podcastName),
        podcastBrowseId: Value(episode.podcastBrowseId),
        thumbnailUrl: Value(episode.thumbnailUrl),
        durationSec: Value(episode.durationSec),
        date: Value(episode.date),
        addedAt: episode.addedAt,
      ),
    );
  }

  @override
  Future<void> deleteLikedEpisode(String videoId) =>
      _libraryDao.deleteLikedEpisode(videoId);

  // ── Playlists ─────────────────────────────────────────────────

  @override
  Future<List<LocalPlaylistModel>> getAllPlaylists() async {
    final rows = await _playlistsDao.getAllPlaylists();
    return rows.map(_mapPlaylist).toList();
  }

  @override
  Stream<List<LocalPlaylistModel>> watchAllPlaylists() {
    return _playlistsDao.watchAllPlaylists().map(
      (rows) => rows.map(_mapPlaylist).toList(),
    );
  }

  @override
  Future<LocalPlaylistModel?> getPlaylist(int id) async {
    final row = await _playlistsDao.getPlaylist(id);
    return row == null ? null : _mapPlaylist(row);
  }

  @override
  Future<LocalPlaylistModel?> findLinkedPlaylist(
    String sourceKind,
    String remoteId,
  ) async {
    final row = await _playlistsDao.findLinkedPlaylist(sourceKind, remoteId);
    return row == null ? null : _mapPlaylist(row);
  }

  @override
  Future<int> createPlaylist(
    String name, {
    String? description,
    String? sourceKind,
    String? remoteId,
    String? remoteName,
    String linkStatus = 'local',
    DateTime? lastSyncedAt,
  }) => _playlistsDao.createPlaylist(
    name,
    description: description,
    sourceKind: sourceKind,
    remoteId: remoteId,
    remoteName: remoteName,
    linkStatus: linkStatus,
    lastSyncedAt: lastSyncedAt,
  );

  @override
  Future<int> createPlaylistWithDate(
    String name, {
    String? description,
    required DateTime createdAt,
    String? sourceKind,
    String? remoteId,
    String? remoteName,
    String linkStatus = 'local',
    DateTime? lastSyncedAt,
  }) => _playlistsDao.createPlaylistWithDate(
    name,
    description: description,
    createdAt: createdAt,
    sourceKind: sourceKind,
    remoteId: remoteId,
    remoteName: remoteName,
    linkStatus: linkStatus,
    lastSyncedAt: lastSyncedAt,
  );

  @override
  Future<void> updatePlaylist(
    int id, {
    String? name,
    String? description,
    String? sourceKind,
    String? remoteId,
    String? remoteName,
    String? linkStatus,
    DateTime? lastSyncedAt,
  }) => _playlistsDao.updatePlaylist(
    id,
    name: name,
    description: description,
    sourceKind: sourceKind,
    remoteId: remoteId,
    remoteName: remoteName,
    linkStatus: linkStatus,
    lastSyncedAt: lastSyncedAt,
  );

  @override
  Future<void> unlinkPlaylist(int id) =>
      _playlistsDao.updatePlaylist(id, clearLink: true);

  @override
  Future<void> deletePlaylist(int id) => _playlistsDao.deletePlaylist(id);

  @override
  Future<List<PlaylistEntryModel>> getPlaylistEntries(int playlistId) async {
    final rows = await _playlistsDao.getPlaylistEntries(playlistId);
    return rows
        .map(
          (r) => PlaylistEntryModel(
            playlistId: r.playlistId,
            videoId: r.videoId,
            position: r.position,
            title: r.title,
            artist: r.artist,
            artistsJson: r.artistsJson,
            thumbnailUrl: r.thumbnailUrl,
            isVideo: r.isVideo,
            duration: r.duration,
            isExplicit: r.isExplicit,
          ),
        )
        .toList();
  }

  @override
  Stream<List<PlaylistEntryModel>> watchPlaylistEntries(int playlistId) {
    return _playlistsDao
        .watchPlaylistEntries(playlistId)
        .map(
          (rows) => rows
              .map(
                (r) => PlaylistEntryModel(
                  playlistId: r.playlistId,
                  videoId: r.videoId,
                  position: r.position,
                  title: r.title,
                  artist: r.artist,
                  artistsJson: r.artistsJson,
                  thumbnailUrl: r.thumbnailUrl,
                  isVideo: r.isVideo,
                  duration: r.duration,
                  isExplicit: r.isExplicit,
                ),
              )
              .toList(),
        );
  }

  @override
  Future<void> addEntry(
    int playlistId,
    String videoId,
    int position, {
    String? title,
    String? artist,
    String? artistsJson,
    String? thumbnailUrl,
    int? duration,
    bool isVideo = false,
    bool isExplicit = false,
  }) => _playlistsDao.addEntry(
    playlistId,
    videoId,
    position,
    title: title,
    artist: artist,
    artistsJson: artistsJson,
    thumbnailUrl: thumbnailUrl,
    duration: duration,
    isVideo: isVideo,
    isExplicit: isExplicit,
  );

  @override
  Future<void> replacePlaylistEntries(
    int playlistId,
    List<PlaylistEntryModel> entries,
  ) => _playlistsDao.replacePlaylistEntries(
    playlistId,
    entries
        .map(
          (e) => (
            videoId: e.videoId,
            title: e.title,
            artist: e.artist,
            artistsJson: e.artistsJson,
            thumbnailUrl: e.thumbnailUrl,
            duration: e.duration,
            isVideo: e.isVideo,
            isExplicit: e.isExplicit,
          ),
        )
        .toList(),
  );

  @override
  Future<void> removeEntry(int playlistId, String videoId) =>
      _playlistsDao.removeEntry(playlistId, videoId);

  @override
  Future<void> reorderEntries(int playlistId, List<String> videoIds) =>
      _playlistsDao.reorderEntries(playlistId, videoIds);

  @override
  Future<PlaylistEntryModel?> getCachedSpotifyMatch(
    String spotifyTrackUri,
  ) async {
    final row = await _playlistsDao.getCachedSpotifyMatch(spotifyTrackUri);
    if (row == null) return null;
    return PlaylistEntryModel(
      playlistId: 0,
      videoId: row.videoId,
      position: 0,
      title: row.title,
    );
  }

  @override
  Future<void> upsertSpotifyMatch({
    required String spotifyTrackUri,
    required String videoId,
    String? title,
    double? score,
  }) => _playlistsDao.upsertSpotifyMatch(
    spotifyTrackUri: spotifyTrackUri,
    videoId: videoId,
    title: title,
    score: score,
  );

  // ── Downloads ─────────────────────────────────────────────────

  DownloadModel _mapDownload(Download row) {
    return DownloadModel(
      videoId: row.videoId,
      title: row.title ?? '',
      artist: row.artist ?? '',
      artistsJson: row.artistsJson,
      thumbnailUrl: row.thumbnailUrl,
      localPath: row.localPath,
      format: row.format,
      fileSize: row.fileSize,
      downloadedAt: row.downloadedAt,
      status: row.status,
      isVideo: row.isVideo,
      isExplicit: row.isExplicit,
      collectionId: row.collectionId,
      collectionType: row.collectionType,
      collectionName: row.collectionName,
      collectionIndex: row.collectionIndex,
    );
  }

  @override
  Future<DownloadModel?> getDownload(String videoId) async {
    final row = await _downloadsDao.getDownload(videoId);
    if (row == null) return null;
    return _mapDownload(row);
  }

  @override
  Future<List<DownloadModel>> getAllDownloads() async {
    final rows = await _downloadsDao.getAllDownloads();
    return rows.map(_mapDownload).toList();
  }

  @override
  Stream<List<DownloadModel>> watchCompletedDownloads() {
    return _downloadsDao.watchCompletedDownloads().map(
      (rows) => rows.map(_mapDownload).toList(),
    );
  }

  @override
  Future<List<DownloadModel>> getIncompleteDownloads() async {
    final rows = await _downloadsDao.getIncompleteDownloads();
    return rows.map(_mapDownload).toList();
  }

  @override
  Future<int> deleteIncompleteDownloads() =>
      _downloadsDao.deleteIncompleteDownloads();

  @override
  Future<void> insertDownload({
    required String videoId,
    required String title,
    required String artist,
    required String status,
    String? artistsJson,
    String? thumbnailUrl,
    String? localPath,
    String? format,
    int? fileSize,
    DateTime? downloadedAt,
    bool isVideo = false,
    bool isExplicit = false,
    String? collectionId,
    String? collectionType,
    String? collectionName,
    int? collectionIndex,
  }) => _downloadsDao.insertDownload(
    DownloadsCompanion.insert(
      videoId: videoId,
      title: Value<String?>(title),
      artist: Value<String?>(artist),
      artistsJson: Value(artistsJson),
      thumbnailUrl: Value(thumbnailUrl),
      status: status,
      localPath: Value(localPath),
      format: Value(format),
      fileSize: Value(fileSize),
      downloadedAt: Value(downloadedAt),
      isVideo: Value(isVideo),
      isExplicit: Value(isExplicit),
      collectionId: Value(collectionId),
      collectionType: Value(collectionType),
      collectionName: Value(collectionName),
      collectionIndex: Value(collectionIndex),
    ),
  );

  @override
  Future<void> deleteDownload(String videoId) =>
      _downloadsDao.deleteDownload(videoId);

  // ── History ───────────────────────────────────────────────────

  HistoryModel _mapHistory(HistoryData r) => HistoryModel(
    id: r.id,
    videoId: r.videoId,
    title: r.title,
    artist: r.artist,
    thumbnailUrl: r.thumbnailUrl,
    playedAt: r.playedAt,
    playCount: r.playCount,
    isVideo: r.isVideo,
    duration: r.duration,
    isExplicit: r.isExplicit,
    contentType: r.contentType,
    podcastBrowseId: r.podcastBrowseId,
  );

  @override
  Future<List<HistoryModel>> getRecentHistory({int limit = 50}) async {
    final rows = await _historyDao.getRecentHistory(limit: limit);
    return rows.map(_mapHistory).toList();
  }

  @override
  Stream<List<HistoryModel>> watchRecentHistory({int limit = 50}) {
    return _historyDao
        .watchRecentHistory(limit: limit)
        .map((rows) => rows.map(_mapHistory).toList());
  }

  @override
  Stream<int> watchHistoryCount() => _historyDao.watchHistoryCount();

  @override
  Stream<List<HistoryModel>> watchHistory({
    int limit = 50,
    HistorySortOrder sort = HistorySortOrder.newestFirst,
  }) {
    return _historyDao
        .watchHistory(limit: limit, sort: sort)
        .map((rows) => rows.map(_mapHistory).toList());
  }

  @override
  Stream<List<HistoryModel>> watchHistorySearch(
    String query, {
    int limit = 20,
  }) {
    return _historyDao
        .watchHistorySearch(query, limit: limit)
        .map((rows) => rows.map(_mapHistory).toList());
  }

  @override
  Future<List<HistoryModel>> getMostPlayedSongs({int limit = 50}) async {
    final rows = await _historyDao.getMostPlayedSongs(limit: limit);
    return rows.map(_mapHistory).toList();
  }

  @override
  Stream<List<HistoryModel>> watchMostPlayedSongs({int limit = 50}) {
    return _historyDao
        .watchMostPlayedSongs(limit: limit)
        .map((rows) => rows.map(_mapHistory).toList());
  }

  @override
  Future<void> recordPlay(
    String videoId,
    String title,
    String artist, {
    String? thumbnailUrl,
    int? duration,
    bool isVideo = false,
    bool isExplicit = false,
    String contentType = 'song',
    String? podcastBrowseId,
  }) => _historyDao.recordPlay(
    videoId,
    title,
    artist,
    thumbnailUrl: thumbnailUrl,
    duration: duration,
    isVideo: isVideo,
    isExplicit: isExplicit,
    contentType: contentType,
    podcastBrowseId: podcastBrowseId,
  );

  @override
  Future<void> clearHistory() => _historyDao.clearHistory();

  @override
  Future<void> deleteHistorySince(DateTime since) =>
      _historyDao.deleteHistorySince(since);

  @override
  Future<void> deleteHistoryEntry(String videoId) =>
      _historyDao.deleteHistoryEntry(videoId);

  @override
  Future<void> deleteHistoryEntries(List<String> videoIds) =>
      _historyDao.deleteHistoryEntries(videoIds);

  @override
  Future<void> restoreHistoryEntries(List<HistoryModel> entries) =>
      _historyDao.restoreHistoryCompanions(
        entries
            .map(
              (e) => HistoryCompanion(
                videoId: Value(e.videoId),
                title: Value(e.title),
                artist: Value(e.artist),
                thumbnailUrl: Value(e.thumbnailUrl),
                playedAt: Value(e.playedAt),
                playCount: Value(e.playCount),
                duration: Value(e.duration),
                isVideo: Value(e.isVideo),
                isExplicit: Value(e.isExplicit),
                contentType: Value(e.contentType),
                podcastBrowseId: Value(e.podcastBrowseId),
              ),
            )
            .toList(),
      );

  @override
  Future<void> insertHistoryEntry(
    String videoId,
    String title,
    String artist, {
    String? thumbnailUrl,
    int? duration,
    required DateTime playedAt,
    int playCount = 1,
    bool isVideo = false,
    bool isExplicit = false,
    String contentType = 'song',
    String? podcastBrowseId,
  }) => _historyDao.insertHistoryRaw(
    videoId,
    title,
    artist,
    thumbnailUrl: thumbnailUrl,
    duration: duration,
    playedAt: playedAt,
    playCount: playCount,
    isVideo: isVideo,
    isExplicit: isExplicit,
    contentType: contentType,
    podcastBrowseId: podcastBrowseId,
  );

  // ── Play Events ───────────────────────────────────────────────

  PlayEventModel _mapPlayEvent(PlayEvent r) => PlayEventModel(
    id: r.id,
    videoId: r.videoId,
    title: r.title,
    artist: r.artist,
    thumbnailUrl: r.thumbnailUrl,
    playedAt: r.playedAt,
    playCount: r.playCount,
    isVideo: r.isVideo,
    duration: r.duration,
    isExplicit: r.isExplicit,
    contentType: r.contentType,
    podcastBrowseId: r.podcastBrowseId,
  );

  @override
  Future<List<PlayEventModel>> getPlayEvents({int? limit}) async {
    final rows = await _historyDao.getPlayEvents(limit: limit);
    return rows.map(_mapPlayEvent).toList();
  }

  @override
  Future<List<PlayEventModel>> getPlayEventsInRange(
    DateTime start,
    DateTime end,
  ) async {
    final rows = await _historyDao.getPlayEventsInRange(start, end);
    return rows.map(_mapPlayEvent).toList();
  }

  @override
  Stream<List<PlayEventModel>> watchAllPlayEvents() {
    return _historyDao.watchAllPlayEvents().map(
      (rows) => rows.map(_mapPlayEvent).toList(),
    );
  }

  @override
  Stream<List<PlayEventModel>> watchPlayEventsInRange(
    DateTime start,
    DateTime end,
  ) {
    return _historyDao
        .watchPlayEventsInRange(start, end)
        .map((rows) => rows.map(_mapPlayEvent).toList());
  }

  @override
  Stream<List<int>> watchPlayEventYears() => _historyDao.watchPlayEventYears();

  @override
  Future<void> insertPlayEvent(
    String videoId,
    String title,
    String artist, {
    String? thumbnailUrl,
    int? duration,
    required DateTime playedAt,
    int playCount = 1,
    bool isVideo = false,
    bool isExplicit = false,
    String contentType = 'song',
    String? podcastBrowseId,
  }) => _historyDao.insertPlayEventRaw(
    videoId,
    title,
    artist,
    thumbnailUrl: thumbnailUrl,
    duration: duration,
    playedAt: playedAt,
    playCount: playCount,
    isVideo: isVideo,
    isExplicit: isExplicit,
    contentType: contentType,
    podcastBrowseId: podcastBrowseId,
  );

  @override
  Future<void> clearPlayEvents() => _historyDao.clearPlayEvents();

  // ── Search History ────────────────────────────────────────────

  @override
  Future<void> insertSearchEntry(String query) =>
      _historyDao.insertSearchEntry(query);

  @override
  Future<void> insertSearchEntryWithDate(
    String query, {
    required DateTime searchedAt,
  }) => _historyDao.insertSearchEntryRaw(query, searchedAt: searchedAt);

  @override
  Future<List<SearchHistoryModel>> getRecentSearches({int limit = 10}) async {
    final rows = await _historyDao.getRecentSearches(limit: limit);
    return rows
        .map(
          (r) => SearchHistoryModel(
            id: r.id,
            query: r.query,
            searchedAt: r.searchedAt,
          ),
        )
        .toList();
  }

  @override
  Future<void> clearSearchHistory() => _historyDao.clearSearchHistory();

  @override
  Future<void> deleteSearchEntry(String query) =>
      _historyDao.deleteSearchEntry(query);

  // ── Mapping helpers ───────────────────────────────────────────

  LikedSongModel _mapLikedSong(LikedSong r) => LikedSongModel(
    videoId: r.videoId,
    title: r.title,
    artist: r.artist,
    thumbnailUrl: r.thumbnailUrl,
    artistId: r.artistId,
    albumId: r.albumId,
    artistsJson: r.artistsJson,
    addedAt: r.addedAt,
    isVideo: r.isVideo,
    duration: r.duration,
    isExplicit: r.isExplicit,
  );

  FollowedArtistModel _mapFollowedArtist(FollowedArtist r) =>
      FollowedArtistModel(
        artistId: r.artistId,
        name: r.name,
        thumbnailUrl: r.thumbnailUrl,
        addedAt: r.addedAt,
      );

  LocalPlaylistModel _mapPlaylist(LocalPlaylist r) => LocalPlaylistModel(
    id: r.id,
    name: r.name,
    description: r.description,
    createdAt: r.createdAt,
    sourceKind: r.sourceKind,
    remoteId: r.remoteId,
    remoteName: r.remoteName,
    lastSyncedAt: r.lastSyncedAt,
    linkStatus: r.linkStatus,
  );

  LikedAlbumModel _mapLikedAlbum(LikedAlbum r) => LikedAlbumModel(
    albumId: r.albumId,
    name: r.name,
    artistName: r.artistName,
    artistId: r.artistId,
    thumbnailUrl: r.thumbnailUrl,
    year: r.year,
    addedAt: r.addedAt,
  );

  LikedPlaylistModel _mapLikedPlaylist(LikedPlaylist r) => LikedPlaylistModel(
    playlistId: r.playlistId,
    name: r.name,
    thumbnailUrl: r.thumbnailUrl,
    videoCount: r.videoCount,
    addedAt: r.addedAt,
  );

  LikedPodcastModel _mapLikedPodcast(LikedPodcast r) => LikedPodcastModel(
    browseId: r.browseId,
    name: r.name,
    authorName: r.authorName,
    authorId: r.authorId,
    thumbnailUrl: r.thumbnailUrl,
    episodeCount: r.episodeCount,
    addedAt: r.addedAt,
  );

  LikedEpisodeModel _mapLikedEpisode(LikedEpisode r) => LikedEpisodeModel(
    videoId: r.videoId,
    browseId: r.browseId,
    name: r.name,
    podcastName: r.podcastName,
    podcastBrowseId: r.podcastBrowseId,
    thumbnailUrl: r.thumbnailUrl,
    durationSec: r.durationSec,
    date: r.date,
    addedAt: r.addedAt,
  );

  @override
  Future<void> updateSongMetadata(
    String videoId,
    int duration,
    bool isExplicit,
  ) => _libraryDao.db.updateSongMetadata(videoId, duration, isExplicit);

  @override
  Future<List<String>> getTrackIdsMissingMetadata({int limit = 15}) =>
      _libraryDao.db.getTrackIdsMissingMetadata(limit: limit);

  @override
  Future<int> getTrackCountMissingMetadata() =>
      _libraryDao.db.getTrackCountMissingMetadata();

  @override
  Future<List<String>> getAlbumIdsMissingArtistId({int limit = 10}) =>
      _libraryDao.db.getAlbumIdsMissingArtistId(limit: limit);

  @override
  Future<void> updateAlbumArtistId(String albumId, String artistId) =>
      _libraryDao.db.updateAlbumArtistId(albumId, artistId);

  @override
  Future<int> getAlbumCountMissingArtistId() =>
      _libraryDao.db.getAlbumCountMissingArtistId();
}

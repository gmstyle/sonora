import '../models/library_models.dart';

abstract class LibraryRepository {
  Future<List<LikedSongModel>> getAllLikedSongs();
  Stream<List<LikedSongModel>> watchAllLikedSongs();
  Future<LikedSongModel?> getLikedSong(String videoId);
  Stream<LikedSongModel?> watchLikedSong(String videoId);
  Future<void> toggleLikedSong(LikedSongModel song);
  Future<void> ensureLikedSong(LikedSongModel song);
  Future<void> deleteLikedSong(String videoId);
  Future<void> updateLikedSongMetadata(
    String videoId, {
    String? artistId,
    String? albumId,
    String? artistsJson,
  });
  Future<List<LikedSongModel>> getForgottenFavorites({int daysLimit = 30});
  Stream<List<LikedSongModel>> watchForgottenFavorites({int daysLimit = 30});

  Future<List<FollowedArtistModel>> getAllFollowedArtists();
  Stream<List<FollowedArtistModel>> watchAllFollowedArtists();
  Future<FollowedArtistModel?> getFollowedArtist(String artistId);
  Stream<FollowedArtistModel?> watchFollowedArtist(String artistId);
  Future<void> toggleFollowedArtist(FollowedArtistModel artist);
  Future<void> ensureFollowedArtist(FollowedArtistModel artist);
  Future<void> deleteFollowedArtist(String artistId);

  Future<List<LikedAlbumModel>> getAllLikedAlbums();
  Stream<List<LikedAlbumModel>> watchAllLikedAlbums();
  Future<LikedAlbumModel?> getLikedAlbum(String albumId);
  Stream<LikedAlbumModel?> watchLikedAlbum(String albumId);
  Future<void> toggleLikedAlbum(LikedAlbumModel album);
  Future<void> ensureLikedAlbum(LikedAlbumModel album);
  Future<void> deleteLikedAlbum(String albumId);

  Future<List<LikedPlaylistModel>> getAllLikedPlaylists();
  Stream<List<LikedPlaylistModel>> watchAllLikedPlaylists();
  Future<LikedPlaylistModel?> getLikedPlaylist(String playlistId);
  Stream<LikedPlaylistModel?> watchLikedPlaylist(String playlistId);
  Future<void> toggleLikedPlaylist(LikedPlaylistModel playlist);
  Future<void> ensureLikedPlaylist(LikedPlaylistModel playlist);
  Future<void> deleteLikedPlaylist(String playlistId);
  Future<void> updateLikedPlaylistThumbnail(
    String playlistId,
    String thumbnailUrl,
  );

  Future<List<LikedPodcastModel>> getAllLikedPodcasts();
  Stream<List<LikedPodcastModel>> watchAllLikedPodcasts();
  Future<LikedPodcastModel?> getLikedPodcast(String browseId);
  Stream<LikedPodcastModel?> watchLikedPodcast(String browseId);
  Future<void> toggleLikedPodcast(LikedPodcastModel podcast);
  Future<void> ensureLikedPodcast(LikedPodcastModel podcast);
  Future<void> deleteLikedPodcast(String browseId);

  Future<List<LikedEpisodeModel>> getAllLikedEpisodes();
  Stream<List<LikedEpisodeModel>> watchAllLikedEpisodes();
  Future<LikedEpisodeModel?> getLikedEpisode(String videoId);
  Stream<LikedEpisodeModel?> watchLikedEpisode(String videoId);
  Future<void> toggleLikedEpisode(LikedEpisodeModel episode);
  Future<void> ensureLikedEpisode(LikedEpisodeModel episode);
  Future<void> deleteLikedEpisode(String videoId);

  Future<List<LocalPlaylistModel>> getAllPlaylists();
  Stream<List<LocalPlaylistModel>> watchAllPlaylists();
  Future<LocalPlaylistModel?> getPlaylist(int id);
  Future<LocalPlaylistModel?> findLinkedPlaylist(
    String sourceKind,
    String remoteId,
  );
  Future<int> createPlaylist(
    String name, {
    String? description,
    String? sourceKind,
    String? remoteId,
    String? remoteName,
    String linkStatus = 'local',
    DateTime? lastSyncedAt,
  });
  Future<int> createPlaylistWithDate(
    String name, {
    String? description,
    required DateTime createdAt,
    String? sourceKind,
    String? remoteId,
    String? remoteName,
    String linkStatus = 'local',
    DateTime? lastSyncedAt,
  });
  Future<void> updatePlaylist(
    int id, {
    String? name,
    String? description,
    String? sourceKind,
    String? remoteId,
    String? remoteName,
    String? linkStatus,
    DateTime? lastSyncedAt,
  });
  Future<void> unlinkPlaylist(int id);
  Future<void> deletePlaylist(int id);
  Future<List<PlaylistEntryModel>> getPlaylistEntries(int playlistId);
  Stream<List<PlaylistEntryModel>> watchPlaylistEntries(int playlistId);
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
  });
  Future<void> replacePlaylistEntries(
    int playlistId,
    List<PlaylistEntryModel> entries,
  );
  Future<void> removeEntry(int playlistId, String videoId);
  Future<void> reorderEntries(int playlistId, List<String> videoIds);

  Future<PlaylistEntryModel?> getCachedSpotifyMatch(String spotifyTrackUri);
  Future<void> upsertSpotifyMatch({
    required String spotifyTrackUri,
    required String videoId,
    String? title,
    double? score,
  });

  Future<List<DownloadModel>> getAllDownloads();
  Stream<List<DownloadModel>> watchCompletedDownloads();
  Future<DownloadModel?> getDownload(String videoId);
  Future<List<DownloadModel>> getIncompleteDownloads();
  Future<int> deleteIncompleteDownloads();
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
  });
  Future<void> deleteDownload(String videoId);

  Future<List<HistoryModel>> getRecentHistory({int limit = 50});
  Stream<List<HistoryModel>> watchRecentHistory({int limit = 50});
  Stream<int> watchHistoryCount();
  Stream<List<HistoryModel>> watchHistory({
    int limit = 50,
    HistorySortOrder sort = HistorySortOrder.newestFirst,
  });
  Stream<List<HistoryModel>> watchHistorySearch(String query, {int limit = 20});
  Future<List<HistoryModel>> getMostPlayedSongs({int limit = 50});
  Stream<List<HistoryModel>> watchMostPlayedSongs({int limit = 50});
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
  });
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
  });
  Future<void> clearHistory();
  Future<void> deleteHistorySince(DateTime since);
  Future<void> deleteHistoryEntry(String videoId);
  Future<void> deleteHistoryEntries(List<String> videoIds);
  Future<void> restoreHistoryEntries(List<HistoryModel> entries);

  Future<List<PlayEventModel>> getPlayEvents({int? limit});
  Future<List<PlayEventModel>> getPlayEventsInRange(
    DateTime start,
    DateTime end,
  );
  Stream<List<PlayEventModel>> watchAllPlayEvents();
  Stream<List<PlayEventModel>> watchPlayEventsInRange(
    DateTime start,
    DateTime end,
  );
  Stream<List<int>> watchPlayEventYears();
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
  });
  Future<void> clearPlayEvents();

  Future<void> insertSearchEntry(String query);
  Future<void> insertSearchEntryWithDate(
    String query, {
    required DateTime searchedAt,
  });
  Future<List<SearchHistoryModel>> getRecentSearches({int limit = 10});
  Future<void> clearSearchHistory();
  Future<void> deleteSearchEntry(String query);

  Future<void> updateSongMetadata(
    String videoId,
    int duration,
    bool isExplicit,
  );
  Future<List<String>> getTrackIdsMissingMetadata({int limit = 15});
  Future<int> getTrackCountMissingMetadata();

  Future<List<String>> getAlbumIdsMissingArtistId({int limit = 10});
  Future<void> updateAlbumArtistId(String albumId, String artistId);
  Future<int> getAlbumCountMissingArtistId();
}

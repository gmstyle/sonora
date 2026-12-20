import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';

import '../models/media_quality.dart';

abstract class MusicRepository {
  Future<BrowseHomeResult> getHome({String? params, String? browseId});
  Future<List<SongDetailed>> searchSongs(String query, {int limit = 20});
  Future<List<ArtistDetailed>> searchArtists(String query, {int limit = 20});
  Future<List<AlbumDetailed>> searchAlbums(String query, {int limit = 20});
  Future<List<PlaylistDetailed>> searchPlaylists(
    String query, {
    int limit = 20,
  });
  Future<List<PlaylistDetailed>> searchCommunityPlaylists(
    String query, {
    int limit = 20,
  });
  Future<List<PlaylistDetailed>> searchFeaturedPlaylists(
    String query, {
    int limit = 20,
  });
  Future<List<VideoDetailed>> searchVideos(String query, {int limit = 20});
  Future<List<String>> getSearchSuggestions(String query);
  Future<SearchSuggestionsResult> getRichSearchSuggestions(String query);
  Future<SearchResults> searchWithTopResult(String query, {int limit = 20});
  Future<List<SearchResult>> search(String query, {int limit = 20});
  Future<SongFull> getSong(String videoId);
  Future<VideoFull> getVideo(String videoId);
  Future<String?> getLyrics(String videoId);
  Future<TimedLyricsRes?> getTimedLyrics(String videoId);
  Future<SongCredits?> getSongCredits(String videoId);
  Future<List<UpNextsDetails>> getUpNexts(String videoId);
  Future<ArtistFull> getArtist(String artistId);
  Future<List<SongDetailed>> getArtistSongs(String artistId);
  Future<List<AlbumDetailed>> getArtistAlbums(String artistId);
  Future<List<AlbumDetailed>> getArtistSingles(String artistId);
  Future<AlbumFull> getAlbum(String albumId);
  Future<PlaylistFull> getPlaylist(String playlistId, {int limit = 100});
  Future<List<VideoDetailed>> getPlaylistVideos(String playlistId);
  Future<PlaylistSuggestionsResult> getPlaylistSuggestions(
    String playlistId, {
    String? continuation,
  });
  Future<String> getStreamUrl(String videoId, {MediaQuality? quality});

  Future<WatchPlaylistResult> getWatchPlaylist({
    String? videoId,
    String? playlistId,
    bool radio = false,
    bool shuffle = false,
    String? params,
  });
  Future<List<RelatedSection>> getSongRelated(String browseId);
  Future<List<VideoDetailed>> getArtistVideos(String artistId);
  Future<ChartsResult> getCharts({String country = 'ZZ'});
  Future<MoodCategoriesResult> getMoodCategories();
  Future<List<PlaylistDetailed>> getMoodPlaylists(String params);
  Future<ExploreResult> getExplore();
  Future<NewReleasesResult> getNewReleases();
  Future<String?> getAlbumBrowseId(String audioPlaylistId);

  /// Resolves `OLAK5uy_…` audio playlist ids to `MPREb_…` browse ids.
  Future<String> resolveAlbumId(String albumId);
  Future<List<PodcastDetailed>> searchPodcasts(String query, {int limit = 20});
  Future<List<EpisodeDetailed>> searchEpisodes(String query, {int limit = 20});
  Future<List<ProfileDetailed>> searchProfiles(String query, {int limit = 20});
  Future<PodcastFull> getPodcast(String playlistId, {int limit = 100});
  Future<EpisodeFull> getEpisode(String videoId);
  Future<UserFull> getUser(String channelId);
  Future<List<PlaylistDetailed>> getUserPlaylists(
    String channelId,
    String params,
  );
  Future<List<VideoDetailed>> getUserVideos(String channelId, String params);
  Future<LibraryPageResult> getLibraryPage({
    String browseId = feMusicLibraryLanding,
    String? params,
    String? continuation,
  });
  Future<List<PlaylistAddTarget>> getAddToPlaylistTargets(String videoId);
  Future<void> rateSong(String videoId, LikeStatus status);
  Future<void> ratePlaylist(String playlistId, LikeStatus status);
  Future<void> setArtistSubscription(
    String channelId, {
    required bool subscribed,
  });
  Future<String> createYtmPlaylist(
    String title, {
    PlaylistPrivacy privacy = PlaylistPrivacy.private,
    List<String> videoIds = const [],
    String? description,
  });
  Future<void> addVideosToYtmPlaylist(String playlistId, List<String> videoIds);
  Future<void> removeVideoFromYtmPlaylist(
    String playlistId, {
    required String setVideoId,
    String? videoId,
  });
  Future<void> editYtmPlaylist(
    String playlistId, {
    String? title,
    String? description,
    PlaylistPrivacy? privacy,
  });
  Future<void> moveYtmPlaylistVideo(
    String playlistId, {
    required String setVideoId,
    String? beforeSetVideoId,
  });
  Future<void> renameYtmPlaylist(String playlistId, String title);
  Future<void> deleteYtmPlaylist(String playlistId);
  Future<void> removeYtmHistoryItem(String feedbackToken);
}

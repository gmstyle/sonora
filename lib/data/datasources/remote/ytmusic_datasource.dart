import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';

class YtmusicDatasource {
  YTMusic get client => YTMusic();
  String _gl = 'US';
  String _hl = 'en';

  Future<void> initialize({String? gl, String? hl}) async {
    _gl = gl ?? _gl;
    _hl = hl ?? _hl;
    await client.initialize(gl: _gl, hl: _hl);
  }

  bool get isInitialized => client.hasInitialized;

  Future<void> reinitialize({required String gl, required String hl}) async {
    _gl = gl;
    _hl = hl;
    client.hasInitialized = false;
    await client.initialize(gl: _gl, hl: _hl);
  }

  Future<BrowseHomeResult> getHome({String? params, String? browseId}) =>
      client.getHome(params: params, browseId: browseId);

  Future<List<SongDetailed>> searchSongs(String query, {int limit = 20}) =>
      client.searchSongs(query, limit: limit);

  Future<List<ArtistDetailed>> searchArtists(String query, {int limit = 20}) =>
      client.searchArtists(query, limit: limit);

  Future<List<AlbumDetailed>> searchAlbums(String query, {int limit = 20}) =>
      client.searchAlbums(query, limit: limit);

  Future<List<PlaylistDetailed>> searchPlaylists(
    String query, {
    int limit = 20,
  }) => client.searchPlaylists(query, limit: limit);

  Future<List<PlaylistDetailed>> searchCommunityPlaylists(
    String query, {
    int limit = 20,
  }) => client.searchCommunityPlaylists(query, limit: limit);

  Future<List<PlaylistDetailed>> searchFeaturedPlaylists(
    String query, {
    int limit = 20,
  }) => client.searchFeaturedPlaylists(query, limit: limit);

  Future<List<VideoDetailed>> searchVideos(String query, {int limit = 20}) =>
      client.searchVideos(query, limit: limit);

  Future<List<String>> getSearchSuggestions(String query) =>
      client.getSearchSuggestions(query);

  Future<SearchSuggestionsResult> getRichSearchSuggestions(String query) =>
      client.getRichSearchSuggestions(query);

  Future<SearchResults> searchWithTopResult(String query, {int limit = 20}) =>
      client.searchWithTopResult(query, limit: limit);

  Future<List<SearchResult>> search(String query, {int limit = 20}) =>
      client.search(query, limit: limit);

  Future<SongFull> getSong(String videoId) => client.getSong(videoId);

  Future<VideoFull> getVideo(String videoId) => client.getVideo(videoId);

  Future<String?> getLyrics(String videoId) => client.getLyrics(videoId);

  Future<TimedLyricsRes?> getTimedLyrics(String videoId) =>
      client.getTimedLyrics(videoId);

  Future<SongCredits?> getSongCredits(String videoId) =>
      client.getSongCredits(videoId);

  Future<List<UpNextsDetails>> getUpNexts(String videoId) =>
      client.getUpNexts(videoId);

  Future<ArtistFull> getArtist(String artistId) => client.getArtist(artistId);

  Future<List<SongDetailed>> getArtistSongs(String artistId) =>
      client.getArtistSongs(artistId);

  Future<List<AlbumDetailed>> getArtistAlbums(String artistId) =>
      client.getArtistAlbums(artistId);

  Future<List<AlbumDetailed>> getArtistSingles(String artistId) =>
      client.getArtistSingles(artistId);

  Future<AlbumFull> getAlbum(String albumId) => client.getAlbum(albumId);

  Future<PlaylistFull> getPlaylist(String playlistId, {int limit = 100}) =>
      client.getPlaylist(playlistId, limit: limit);

  Future<List<VideoDetailed>> getPlaylistVideos(String playlistId) =>
      client.getPlaylistVideos(playlistId);

  Future<PlaylistSuggestionsResult> getPlaylistSuggestions(
    String playlistId, {
    String? continuation,
  }) => client.getPlaylistSuggestions(playlistId, continuation: continuation);

  Future<WatchPlaylistResult> getWatchPlaylist({
    String? videoId,
    String? playlistId,
    bool radio = false,
    bool shuffle = false,
    String? params,
  }) => client.getWatchPlaylist(
    videoId: videoId,
    playlistId: playlistId,
    radio: radio,
    shuffle: shuffle,
    params: params,
  );

  Future<List<RelatedSection>> getSongRelated(String browseId) =>
      client.getSongRelated(browseId);

  Future<List<VideoDetailed>> getArtistVideos(String artistId) =>
      client.getArtistVideos(artistId);

  Future<ChartsResult> getCharts({String country = 'ZZ'}) =>
      client.getCharts(country: country);

  Future<MoodCategoriesResult> getMoodCategories() =>
      client.getMoodCategories();

  Future<List<PlaylistDetailed>> getMoodPlaylists(String params) =>
      client.getMoodPlaylists(params);

  Future<ExploreResult> getExplore() => client.getExplore();

  Future<NewReleasesResult> getNewReleases() => client.getNewReleases();

  Future<String?> getAlbumBrowseId(String audioPlaylistId) =>
      client.getAlbumBrowseId(audioPlaylistId);

  Future<List<PodcastDetailed>> searchPodcasts(
    String query, {
    int limit = 20,
  }) => client.searchPodcasts(query, limit: limit);

  Future<List<EpisodeDetailed>> searchEpisodes(
    String query, {
    int limit = 20,
  }) => client.searchEpisodes(query, limit: limit);

  Future<List<ProfileDetailed>> searchProfiles(
    String query, {
    int limit = 20,
  }) => client.searchProfiles(query, limit: limit);

  Future<PodcastFull> getPodcast(String playlistId, {int limit = 100}) =>
      client.getPodcast(playlistId, limit: limit);

  Future<EpisodeFull> getEpisode(String videoId) => client.getEpisode(videoId);

  Future<UserFull> getUser(String channelId) => client.getUser(channelId);

  Future<AccountInfo?> getAccountInfo() => client.getAccountInfo();

  Future<List<PlaylistDetailed>> getUserPlaylists(
    String channelId,
    String params,
  ) => client.getUserPlaylists(channelId, params);

  Future<List<VideoDetailed>> getUserVideos(String channelId, String params) =>
      client.getUserVideos(channelId, params);

  Future<LibraryPageResult> getLibraryPage({
    String browseId = feMusicLibraryLanding,
    String? params,
    String? continuation,
  }) => client.getLibraryPage(
    browseId: browseId,
    params: params,
    continuation: continuation,
  );

  Future<List<PlaylistAddTarget>> getAddToPlaylistTargets(String videoId) =>
      client.getAddToPlaylistTargets(videoId);

  Future<void> rateSong(String videoId, LikeStatus status) =>
      client.rateSong(videoId, status);

  Future<void> ratePlaylist(String playlistId, LikeStatus status) =>
      client.ratePlaylist(playlistId, status);

  Future<void> setArtistSubscription(
    String channelId, {
    required bool subscribed,
  }) => client.setArtistSubscription(channelId, subscribed: subscribed);

  Future<String> createYtmPlaylist(
    String title, {
    PlaylistPrivacy privacy = PlaylistPrivacy.private,
    List<String> videoIds = const [],
    String? description,
  }) => client.createPlaylist(
    title,
    privacy: privacy,
    videoIds: videoIds,
    description: description,
  );

  Future<void> addVideosToYtmPlaylist(
    String playlistId,
    List<String> videoIds,
  ) => client.addVideosToPlaylist(playlistId, videoIds);

  Future<void> removeVideoFromYtmPlaylist(
    String playlistId, {
    required String setVideoId,
    String? videoId,
  }) => client.removeVideoFromPlaylist(
    playlistId,
    setVideoId: setVideoId,
    videoId: videoId,
  );

  Future<void> editYtmPlaylist(
    String playlistId, {
    String? title,
    String? description,
    PlaylistPrivacy? privacy,
  }) => client.editPlaylist(
    playlistId,
    title: title,
    description: description,
    privacy: privacy,
  );

  Future<void> moveYtmPlaylistVideo(
    String playlistId, {
    required String setVideoId,
    String? beforeSetVideoId,
  }) => client.movePlaylistVideo(
    playlistId,
    setVideoId: setVideoId,
    beforeSetVideoId: beforeSetVideoId,
  );

  Future<void> renameYtmPlaylist(String playlistId, String title) =>
      client.renamePlaylist(playlistId, title);

  Future<void> deleteYtmPlaylist(String playlistId) =>
      client.deletePlaylist(playlistId);

  Future<void> removeYtmHistoryItem(String feedbackToken) =>
      client.removeHistoryItem(feedbackToken);
}

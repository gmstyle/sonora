import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';

import '../../domain/models/media_quality.dart';
import '../../domain/repositories/music_repository.dart';
import '../datasources/remote/ytmusic_datasource.dart';
import '../datasources/remote/stream_datasource.dart';

class MusicRepositoryImpl implements MusicRepository {
  final YtmusicDatasource _ytmusic;
  final StreamDatasource _stream;

  MusicRepositoryImpl(this._ytmusic, this._stream);

  @override
  Future<BrowseHomeResult> getHome({String? params, String? browseId}) =>
      _ytmusic.getHome(params: params, browseId: browseId);

  @override
  Future<List<SongDetailed>> searchSongs(String query, {int limit = 20}) =>
      _ytmusic.searchSongs(query, limit: limit);

  @override
  Future<List<ArtistDetailed>> searchArtists(String query, {int limit = 20}) =>
      _ytmusic.searchArtists(query, limit: limit);

  @override
  Future<List<AlbumDetailed>> searchAlbums(String query, {int limit = 20}) =>
      _ytmusic.searchAlbums(query, limit: limit);

  @override
  Future<List<PlaylistDetailed>> searchPlaylists(
    String query, {
    int limit = 20,
  }) => _ytmusic.searchPlaylists(query, limit: limit);

  @override
  Future<List<PlaylistDetailed>> searchCommunityPlaylists(
    String query, {
    int limit = 20,
  }) => _ytmusic.searchCommunityPlaylists(query, limit: limit);

  @override
  Future<List<PlaylistDetailed>> searchFeaturedPlaylists(
    String query, {
    int limit = 20,
  }) => _ytmusic.searchFeaturedPlaylists(query, limit: limit);

  @override
  Future<List<VideoDetailed>> searchVideos(String query, {int limit = 20}) =>
      _ytmusic.searchVideos(query, limit: limit);

  @override
  Future<List<String>> getSearchSuggestions(String query) =>
      _ytmusic.getSearchSuggestions(query);

  @override
  Future<SearchSuggestionsResult> getRichSearchSuggestions(String query) =>
      _ytmusic.getRichSearchSuggestions(query);

  @override
  Future<SearchResults> searchWithTopResult(String query, {int limit = 20}) =>
      _ytmusic.searchWithTopResult(query, limit: limit);

  @override
  Future<List<SearchResult>> search(String query, {int limit = 20}) =>
      _ytmusic.search(query, limit: limit);

  @override
  Future<SongFull> getSong(String videoId) => _ytmusic.getSong(videoId);

  @override
  Future<VideoFull> getVideo(String videoId) => _ytmusic.getVideo(videoId);

  @override
  Future<String?> getLyrics(String videoId) => _ytmusic.getLyrics(videoId);

  @override
  Future<TimedLyricsRes?> getTimedLyrics(String videoId) =>
      _ytmusic.getTimedLyrics(videoId);

  @override
  Future<SongCredits?> getSongCredits(String videoId) =>
      _ytmusic.getSongCredits(videoId);

  @override
  Future<List<UpNextsDetails>> getUpNexts(String videoId) =>
      _ytmusic.getUpNexts(videoId);

  @override
  Future<ArtistFull> getArtist(String artistId) => _ytmusic.getArtist(artistId);

  @override
  Future<List<SongDetailed>> getArtistSongs(String artistId) =>
      _ytmusic.getArtistSongs(artistId);

  @override
  Future<List<AlbumDetailed>> getArtistAlbums(String artistId) =>
      _ytmusic.getArtistAlbums(artistId);

  @override
  Future<List<AlbumDetailed>> getArtistSingles(String artistId) =>
      _ytmusic.getArtistSingles(artistId);

  @override
  Future<AlbumFull> getAlbum(String albumId) => _ytmusic.getAlbum(albumId);

  @override
  Future<PlaylistFull> getPlaylist(String playlistId, {int limit = 100}) =>
      _ytmusic.getPlaylist(playlistId, limit: limit);

  @override
  Future<List<VideoDetailed>> getPlaylistVideos(String playlistId) =>
      _ytmusic.getPlaylistVideos(playlistId);

  @override
  Future<PlaylistSuggestionsResult> getPlaylistSuggestions(
    String playlistId, {
    String? continuation,
  }) => _ytmusic.getPlaylistSuggestions(playlistId, continuation: continuation);

  @override
  Future<String> getStreamUrl(String videoId, {MediaQuality? quality}) =>
      _stream.getStreamUrl(videoId, audioQuality: quality);

  @override
  Future<WatchPlaylistResult> getWatchPlaylist({
    String? videoId,
    String? playlistId,
    bool radio = false,
    bool shuffle = false,
    String? params,
  }) => _ytmusic.getWatchPlaylist(
    videoId: videoId,
    playlistId: playlistId,
    radio: radio,
    shuffle: shuffle,
    params: params,
  );

  @override
  Future<List<RelatedSection>> getSongRelated(String browseId) =>
      _ytmusic.getSongRelated(browseId);

  @override
  Future<List<VideoDetailed>> getArtistVideos(String artistId) =>
      _ytmusic.getArtistVideos(artistId);

  @override
  Future<ChartsResult> getCharts({String country = 'ZZ'}) =>
      _ytmusic.getCharts(country: country);

  @override
  Future<MoodCategoriesResult> getMoodCategories() =>
      _ytmusic.getMoodCategories();

  @override
  Future<List<PlaylistDetailed>> getMoodPlaylists(String params) =>
      _ytmusic.getMoodPlaylists(params);

  @override
  Future<ExploreResult> getExplore() => _ytmusic.getExplore();

  @override
  Future<NewReleasesResult> getNewReleases() => _ytmusic.getNewReleases();

  @override
  Future<String?> getAlbumBrowseId(String audioPlaylistId) =>
      _ytmusic.getAlbumBrowseId(audioPlaylistId);

  @override
  Future<String> resolveAlbumId(String albumId) async {
    if (albumId.startsWith('MPREb_')) return albumId;
    if (albumId.startsWith('OLAK5uy_')) {
      return await _ytmusic.getAlbumBrowseId(albumId) ?? albumId;
    }
    return albumId;
  }

  @override
  Future<List<PodcastDetailed>> searchPodcasts(
    String query, {
    int limit = 20,
  }) => _ytmusic.searchPodcasts(query, limit: limit);

  @override
  Future<List<EpisodeDetailed>> searchEpisodes(
    String query, {
    int limit = 20,
  }) => _ytmusic.searchEpisodes(query, limit: limit);

  @override
  Future<List<ProfileDetailed>> searchProfiles(
    String query, {
    int limit = 20,
  }) => _ytmusic.searchProfiles(query, limit: limit);

  @override
  Future<PodcastFull> getPodcast(String playlistId, {int limit = 100}) =>
      _ytmusic.getPodcast(playlistId, limit: limit);

  @override
  Future<EpisodeFull> getEpisode(String videoId) =>
      _ytmusic.getEpisode(videoId);

  @override
  Future<UserFull> getUser(String channelId) => _ytmusic.getUser(channelId);

  @override
  Future<List<PlaylistDetailed>> getUserPlaylists(
    String channelId,
    String params,
  ) => _ytmusic.getUserPlaylists(channelId, params);

  @override
  Future<List<VideoDetailed>> getUserVideos(String channelId, String params) =>
      _ytmusic.getUserVideos(channelId, params);

  @override
  Future<LibraryPageResult> getLibraryPage({
    String browseId = feMusicLibraryLanding,
    String? params,
    String? continuation,
  }) => _ytmusic.getLibraryPage(
    browseId: browseId,
    params: params,
    continuation: continuation,
  );

  @override
  Future<List<PlaylistAddTarget>> getAddToPlaylistTargets(String videoId) =>
      _ytmusic.getAddToPlaylistTargets(videoId);

  @override
  Future<void> rateSong(String videoId, LikeStatus status) =>
      _ytmusic.rateSong(videoId, status);

  @override
  Future<void> ratePlaylist(String playlistId, LikeStatus status) =>
      _ytmusic.ratePlaylist(playlistId, status);

  @override
  Future<void> setArtistSubscription(
    String channelId, {
    required bool subscribed,
  }) => _ytmusic.setArtistSubscription(channelId, subscribed: subscribed);

  @override
  Future<String> createYtmPlaylist(
    String title, {
    PlaylistPrivacy privacy = PlaylistPrivacy.private,
    List<String> videoIds = const [],
    String? description,
  }) => _ytmusic.createYtmPlaylist(
    title,
    privacy: privacy,
    videoIds: videoIds,
    description: description,
  );

  @override
  Future<void> addVideosToYtmPlaylist(
    String playlistId,
    List<String> videoIds,
  ) => _ytmusic.addVideosToYtmPlaylist(playlistId, videoIds);

  @override
  Future<void> removeVideoFromYtmPlaylist(
    String playlistId, {
    required String setVideoId,
    String? videoId,
  }) => _ytmusic.removeVideoFromYtmPlaylist(
    playlistId,
    setVideoId: setVideoId,
    videoId: videoId,
  );

  @override
  Future<void> editYtmPlaylist(
    String playlistId, {
    String? title,
    String? description,
    PlaylistPrivacy? privacy,
  }) => _ytmusic.editYtmPlaylist(
    playlistId,
    title: title,
    description: description,
    privacy: privacy,
  );

  @override
  Future<void> moveYtmPlaylistVideo(
    String playlistId, {
    required String setVideoId,
    String? beforeSetVideoId,
  }) => _ytmusic.moveYtmPlaylistVideo(
    playlistId,
    setVideoId: setVideoId,
    beforeSetVideoId: beforeSetVideoId,
  );

  @override
  Future<void> renameYtmPlaylist(String playlistId, String title) =>
      _ytmusic.renameYtmPlaylist(playlistId, title);

  @override
  Future<void> deleteYtmPlaylist(String playlistId) =>
      _ytmusic.deleteYtmPlaylist(playlistId);

  @override
  Future<void> removeYtmHistoryItem(String feedbackToken) =>
      _ytmusic.removeYtmHistoryItem(feedbackToken);
}

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';

/// Videos from the dedicated `Videos` carousel, excluding `Live performances`.
///
/// Older payloads without a separate live carousel keep the legacy merged
/// `topVideos` list.
List<VideoDetailed> artistVideosOnly(ArtistFull artist) {
  if (artist.livePerformances.isEmpty) return artist.topVideos;
  final liveIds = {for (final video in artist.livePerformances) video.videoId};
  return artist.topVideos
      .where((video) => !liveIds.contains(video.videoId))
      .toList();
}

/// `Featured On` playlists without the dedicated `Playlists by <artist>` rows.
///
/// Older payloads without dedicated playlists keep the legacy merged list.
List<PlaylistDetailed> artistFeaturedOnOnly(ArtistFull artist) {
  if (artist.playlistsByArtist.isEmpty) return artist.featuredOn;
  final byArtistIds = {
    for (final playlist in artist.playlistsByArtist) playlist.playlistId,
  };
  return artist.featuredOn
      .where((playlist) => !byArtistIds.contains(playlist.playlistId))
      .toList();
}

/// Navigation location for a carousel `More` browse target.
String? artistBrowseMoreLocation(ArtistBrowseMore? more) {
  if (more == null || more.browseId.isEmpty) return null;
  final query = <String, String>{
    if (more.title.isNotEmpty) 'title': more.title,
    if (more.params != null && more.params!.isNotEmpty) 'params': more.params!,
  };
  return Uri(
    path: '/browse-section/${more.browseId}',
    queryParameters: query.isEmpty ? null : query,
  ).toString();
}

/// Extracts video rows from a generic browse page (e.g. an artist `Videos`
/// carousel `More` target), preserving order and dropping duplicates.
List<VideoDetailed> videosFromBrowseHome(BrowseHomeResult result) {
  final videos = <VideoDetailed>[];
  final seenIds = <String>{};
  for (final section in result.sections) {
    for (final item in section.contents) {
      final VideoDetailed? video = switch (item) {
        VideoDetailed() => item,
        SongDetailed() => _videoFromSong(item),
        _ => null,
      };
      if (video == null || video.videoId.isEmpty) continue;
      if (seenIds.add(video.videoId)) videos.add(video);
    }
  }
  return videos;
}

VideoDetailed _videoFromSong(SongDetailed song) {
  return VideoDetailed(
    type: 'VIDEO',
    videoId: song.videoId,
    name: song.name,
    artists: song.artists,
    duration: song.duration,
    thumbnails: song.thumbnails,
    viewCount: song.playCount,
    isExplicit: song.isExplicit,
    isPlayable: song.isPlayable,
    musicVideoType: song.musicVideoType,
  );
}

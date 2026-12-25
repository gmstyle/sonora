// Domain-level data models for the library layer.
// These are plain Dart classes with no dependency on Drift or any other
// storage framework. [LibraryRepositoryImpl] is responsible for mapping
// between these models and the corresponding Drift-generated DataClass types.

class LikedSongModel {
  final String videoId;
  final String title;
  final String artist;
  final String? thumbnailUrl;
  final String? artistId;
  final String? albumId;

  /// JSON array of credited artists when length > 1; null for single-artist rows.
  final String? artistsJson;
  final DateTime addedAt;
  final bool isVideo;
  final int? duration;
  final bool isExplicit;

  const LikedSongModel({
    required this.videoId,
    required this.title,
    required this.artist,
    this.thumbnailUrl,
    this.artistId,
    this.albumId,
    this.artistsJson,
    required this.addedAt,
    this.isVideo = false,
    this.duration,
    this.isExplicit = false,
  });
}

class FollowedArtistModel {
  final String artistId;
  final String name;
  final String? thumbnailUrl;
  final DateTime addedAt;

  const FollowedArtistModel({
    required this.artistId,
    required this.name,
    this.thumbnailUrl,
    required this.addedAt,
  });
}

class LikedAlbumModel {
  final String albumId;
  final String name;
  final String artistName;
  final String? artistId;
  final String? thumbnailUrl;
  final int? year;
  final DateTime addedAt;

  const LikedAlbumModel({
    required this.albumId,
    required this.name,
    required this.artistName,
    this.artistId,
    this.thumbnailUrl,
    this.year,
    required this.addedAt,
  });
}

class LikedPlaylistModel {
  final String playlistId;
  final String name;
  final String? thumbnailUrl;
  final int? videoCount;
  final DateTime addedAt;

  const LikedPlaylistModel({
    required this.playlistId,
    required this.name,
    this.thumbnailUrl,
    this.videoCount,
    required this.addedAt,
  });
}

class LikedPodcastModel {
  final String browseId;
  final String name;
  final String? authorName;
  final String? authorId;
  final String? thumbnailUrl;
  final int? episodeCount;
  final DateTime addedAt;

  const LikedPodcastModel({
    required this.browseId,
    required this.name,
    this.authorName,
    this.authorId,
    this.thumbnailUrl,
    this.episodeCount,
    required this.addedAt,
  });
}

class LikedEpisodeModel {
  final String videoId;
  final String? browseId;
  final String name;
  final String? podcastName;
  final String? podcastBrowseId;
  final String? thumbnailUrl;
  final int? durationSec;
  final String? date;
  final DateTime addedAt;

  const LikedEpisodeModel({
    required this.videoId,
    this.browseId,
    required this.name,
    this.podcastName,
    this.podcastBrowseId,
    this.thumbnailUrl,
    this.durationSec,
    this.date,
    required this.addedAt,
  });
}

/// Link state for a local playlist relative to a remote Spotify/YouTube source.
class PlaylistLinkStatus {
  static const local = 'local';
  static const linked = 'linked';
  static const unlinked = 'unlinked';
}

class LocalPlaylistModel {
  final int id;
  final String name;
  final String? description;
  final DateTime createdAt;
  final String? sourceKind;
  final String? remoteId;
  final String? remoteName;
  final DateTime? lastSyncedAt;
  final String linkStatus;

  const LocalPlaylistModel({
    required this.id,
    required this.name,
    this.description,
    required this.createdAt,
    this.sourceKind,
    this.remoteId,
    this.remoteName,
    this.lastSyncedAt,
    this.linkStatus = PlaylistLinkStatus.local,
  });

  bool get isLinked =>
      linkStatus == PlaylistLinkStatus.linked &&
      remoteId != null &&
      remoteId!.isNotEmpty &&
      sourceKind != null;
}

class PlaylistEntryModel {
  final int playlistId;
  final String videoId;
  final int position;
  final String? title;
  final String? artist;

  /// JSON array of credited artists when length > 1; null for single-artist rows.
  final String? artistsJson;
  final String? thumbnailUrl;
  final bool isVideo;
  final int? duration;
  final bool isExplicit;

  const PlaylistEntryModel({
    required this.playlistId,
    required this.videoId,
    required this.position,
    this.title,
    this.artist,
    this.artistsJson,
    this.thumbnailUrl,
    this.isVideo = false,
    this.duration,
    this.isExplicit = false,
  });
}

class DownloadModel {
  final String videoId;
  final String title;
  final String artist;

  /// JSON array of credited artists when length > 1; null for single-artist rows.
  final String? artistsJson;
  final String? thumbnailUrl;
  final String? localPath;
  final String? format;
  final int? fileSize;
  final DateTime? downloadedAt;
  final String status;
  final bool isVideo;
  final bool isExplicit;

  /// Collection id without type prefix (e.g. album browse id).
  final String? collectionId;

  /// `album` | `playlist` | `podcast` | `localPlaylist`
  final String? collectionType;
  final String? collectionName;

  /// Position in the source collection list (0-based). Null for singles.
  final int? collectionIndex;

  const DownloadModel({
    required this.videoId,
    required this.title,
    required this.artist,
    this.artistsJson,
    this.thumbnailUrl,
    this.localPath,
    this.format,
    this.fileSize,
    this.downloadedAt,
    required this.status,
    this.isVideo = false,
    this.isExplicit = false,
    this.collectionId,
    this.collectionType,
    this.collectionName,
    this.collectionIndex,
  });
}

enum HistorySortOrder { newestFirst, oldestFirst, titleAsc, titleDesc }

class HistoryModel {
  final int id;
  final String videoId;
  final String title;
  final String artist;
  final String? thumbnailUrl;
  final DateTime playedAt;
  final int playCount;
  final bool isVideo;
  final int? duration;
  final bool isExplicit;

  /// `song` | `video` | `episode`
  final String contentType;
  final String? podcastBrowseId;

  const HistoryModel({
    required this.id,
    required this.videoId,
    required this.title,
    required this.artist,
    this.thumbnailUrl,
    required this.playedAt,
    required this.playCount,
    this.isVideo = false,
    this.duration,
    this.isExplicit = false,
    this.contentType = 'song',
    this.podcastBrowseId,
  });
}

class PlayEventModel {
  final int id;
  final String videoId;
  final String title;
  final String artist;
  final String? thumbnailUrl;
  final DateTime playedAt;
  final int playCount;
  final bool isVideo;
  final int? duration;
  final bool isExplicit;

  /// `song` | `video` | `episode`
  final String contentType;
  final String? podcastBrowseId;

  const PlayEventModel({
    required this.id,
    required this.videoId,
    required this.title,
    required this.artist,
    this.thumbnailUrl,
    required this.playedAt,
    this.playCount = 1,
    this.isVideo = false,
    this.duration,
    this.isExplicit = false,
    this.contentType = 'song',
    this.podcastBrowseId,
  });
}

class SearchHistoryModel {
  final int id;
  final String query;
  final DateTime searchedAt;

  const SearchHistoryModel({
    required this.id,
    required this.query,
    required this.searchedAt,
  });
}

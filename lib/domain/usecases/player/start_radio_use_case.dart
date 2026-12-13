import 'package:audio_service/audio_service.dart';
import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';

import '../../models/queue_track.dart';
import '../../repositories/music_repository.dart';
import '../../../core/utils/artists_utils.dart';
import 'play_video_id_use_case.dart';

class RadioResult {
  final MediaItem firstItem;
  final List<UpNextsDetails> remaining;

  const RadioResult(this.firstItem, this.remaining);
}

class StartRadioUseCase {
  final MusicRepository _musicRepository;
  final PlayVideoIdUseCase _playVideoId;

  StartRadioUseCase(this._musicRepository, this._playVideoId);

  /// Starts a radio / watch queue from a seed video and/or playlist id.
  ///
  /// Prefer [playlistId] when available (artist `radioId` / `shuffleId`, or
  /// playlist shuffle). Otherwise uses [seedVideoId] with [radio].
  Future<RadioResult> execute(
    String seedVideoId, {
    String? playlistId,
    bool radio = true,
    bool shuffle = false,
    bool resolveFirstUrl = true,
  }) async {
    final watch = await _musicRepository.getWatchPlaylist(
      videoId: playlistId == null && seedVideoId.isNotEmpty
          ? seedVideoId
          : null,
      playlistId: playlistId,
      radio: playlistId == null && radio,
      shuffle: shuffle,
    );
    if (watch.tracks.isEmpty) {
      throw StateError('No radio items available');
    }

    // Skip the seed track when YT returns it as the first entry (same as
    // getUpNexts behaviour) so autoplay and explicit radio both queue related
    // songs rather than replaying the seed.
    final tracks =
        playlistId == null &&
            seedVideoId.isNotEmpty &&
            watch.tracks.first.videoId == seedVideoId
        ? watch.tracks.skip(1).toList()
        : watch.tracks;
    if (tracks.isEmpty) throw StateError('No radio items available');

    final upNexts = tracks.map(_watchTrackToUpNext).toList();
    final first = upNexts.first;
    final MediaItem firstItem;
    if (resolveFirstUrl) {
      final firstUrl = await _playVideoId.resolveUrl(first.videoId);
      firstItem = _mapToMediaItem(first, firstUrl);
    } else {
      firstItem = _toPendingMediaItem(first);
    }

    return RadioResult(firstItem, upNexts.sublist(1));
  }

  /// Creates [MediaItem]s for [items] without resolving stream URLs.
  /// Items are tagged with [needsUrl] so the player can resolve them
  /// lazily when they are about to play.
  List<MediaItem> toPendingItems(List<UpNextsDetails> items) {
    return items.map(_toPendingMediaItem).toList();
  }

  MediaItem _toPendingMediaItem(UpNextsDetails item) {
    final track = QueueTrack(
      videoId: item.videoId,
      needsUrl: true,
      isVideo: item.type == 'VIDEO',
      isExplicit: item.isExplicit,
      artistId: primaryArtistId(item.artists),
      albumId: item.album?.albumId,
      artistsJson: encodeArtistsJson(item.artists),
      title: item.title,
      artist: displayArtists(item.artists),
      album: item.album?.name,
      duration: Duration(seconds: item.duration),
      artUri: item.thumbnails.isNotEmpty
          ? Uri.parse(item.thumbnails.last.url)
          : null,
    );
    return track.toFreshMediaItem();
  }

  MediaItem _mapToMediaItem(UpNextsDetails item, String url) {
    final track = QueueTrack(
      videoId: item.videoId,
      url: url,
      isVideo: item.type == 'VIDEO',
      isExplicit: item.isExplicit,
      artistId: primaryArtistId(item.artists),
      albumId: item.album?.albumId,
      artistsJson: encodeArtistsJson(item.artists),
      title: item.title,
      artist: displayArtists(item.artists),
      album: item.album?.name,
      duration: Duration(seconds: item.duration),
      artUri: item.thumbnails.isNotEmpty
          ? Uri.parse(item.thumbnails.last.url)
          : null,
    );
    return track.toFreshMediaItem();
  }

  UpNextsDetails _watchTrackToUpNext(WatchTrack track) {
    return UpNextsDetails(
      type: isMusicVideoType(track.musicVideoType) ? 'VIDEO' : 'SONG',
      videoId: track.videoId,
      title: track.title,
      artists: track.artists,
      album: track.album,
      duration: track.duration,
      thumbnails: track.thumbnails,
      isExplicit: track.isExplicit,
      musicVideoType: track.musicVideoType,
    );
  }
}

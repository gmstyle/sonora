import 'package:audio_service/audio_service.dart';
import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';

import '../../models/queue_track.dart';
import '../../../core/utils/artists_utils.dart';
import '../../../core/utils/playable_tracks.dart';
import 'play_video_id_use_case.dart';
import 'resolve_lead_track.dart';

/// Builds a [List<MediaItem>] from a playlist's video list.
///
/// Drops tracks with [VideoDetailed.isPlayable] == false. Only resolves the URL
/// for the track at [playIndex] (mapped onto the playable subset), which will
/// play first — via [PlayVideoIdUseCase.resolveUrl] so a completed download or
/// audio cache hit is used instead of a live stream. All other tracks are
/// added as pending ([needsUrl]) — the player resolves their URLs lazily when
/// they are about to play.
///
/// Pass [playIndex] = -1 to skip URL resolution entirely (e.g. when
/// adding to queue without immediate playback).
///
/// Pass a pre-shuffled list when shuffle play is desired.
class PlayPlaylistUseCase {
  final PlayVideoIdUseCase _playVideoId;

  PlayPlaylistUseCase(this._playVideoId);

  Future<List<MediaItem>> execute(
    List<VideoDetailed> videos, {
    int playIndex = 0,
    void Function(int index)? onResolvedLeadIndex,
  }) {
    return buildPlayableQueue(
      videos,
      playable: playableVideos(videos),
      playIndex: playIndex,
      videoIdOf: (v) => v.videoId,
      resolveUrl: _playVideoId.resolveUrl,
      toMediaItem: (v, url) => _toMediaItem(v, url: url),
      onResolvedLeadIndex: onResolvedLeadIndex,
    );
  }

  MediaItem _toMediaItem(VideoDetailed v, {String? url}) {
    final track = QueueTrack(
      videoId: v.videoId,
      url: url,
      needsUrl: url == null,
      isVideo: v.type == 'VIDEO',
      isExplicit: v.isExplicit,
      artistId: primaryArtistId(v.artists),
      artistsJson: encodeArtistsJson(v.artists),
      title: v.name,
      artist: displayArtists(v.artists),
      duration: Duration(seconds: v.duration ?? 0),
      artUri: v.thumbnails.isNotEmpty ? Uri.parse(v.thumbnails.last.url) : null,
    );
    return track.toFreshMediaItem();
  }
}

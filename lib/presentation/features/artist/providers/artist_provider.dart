import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/music_repository_provider.dart';
import '../artist_sections.dart';

final artistProvider = FutureProvider.family<ArtistFull, String>((
  ref,
  artistId,
) {
  final repo = ref.watch(musicRepositoryProvider);
  return repo.getArtist(artistId);
});

final artistSongsProvider = FutureProvider.family<List<SongDetailed>, String>((
  ref,
  artistId,
) {
  final repo = ref.watch(musicRepositoryProvider);
  return repo.getArtistSongs(artistId);
});

final artistVideosProvider = FutureProvider.family<List<VideoDetailed>, String>(
  (ref, artistId) async {
    final repo = ref.watch(musicRepositoryProvider);
    ArtistFull? artist;
    try {
      artist = await ref.watch(artistProvider(artistId).future);
    } catch (_) {
      // Fall through to the legacy endpoint below.
    }
    final more = artist?.videosMore;
    if (more != null && more.browseId.isNotEmpty) {
      try {
        final page = await repo.getHome(
          browseId: more.browseId,
          params: more.params,
        );
        final videos = videosFromBrowseHome(page);
        if (videos.isNotEmpty) return videos;
      } catch (_) {
        // Fall through to the legacy endpoint below.
      }
    }
    return repo.getArtistVideos(artistId);
  },
);

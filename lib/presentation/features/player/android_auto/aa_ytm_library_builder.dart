import 'package:audio_service/audio_service.dart';
import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';

import '../../../../core/utils/playable_tracks.dart';
import '../../../../core/utils/ytm_ids.dart';
import '../../../../l10n/app_localizations.dart';
import 'aa_cache.dart';
import 'aa_content_mapper.dart';
import 'aa_content_styles.dart';
import 'aa_media_id.dart';

/// Builds the slim driving-safe YouTube Music Library tree inside Android Auto
/// (Liked Songs, Playlists, Albums, Artists, Podcasts).
class AaYtmLibraryBuilder {
  final AaBrowseCache _cache;

  AaYtmLibraryBuilder({required this._cache});

  List<MediaItem> buildYtmLibraryRoot(AppLocalizations l10n) {
    return [
      MediaItem(
        id: AaMediaId.ytmLikedSongs,
        title: l10n.favorites,
        displaySubtitle: l10n.aaYtmLikedSongsSubtitle,
        artUri: AaContentStyles.drawableUri('cover_favorites'),
        playable: false,
        extras: AaContentStyles.styleExtras(
          browsable: AaContentStyles.styleList,
          playable: AaContentStyles.styleList,
        ),
      ),
      MediaItem(
        id: AaMediaId.ytmPlaylists,
        title: l10n.playlists,
        displaySubtitle: l10n.ytmLibraryTitle,
        artUri: AaContentStyles.drawableUri('cover_playlist'),
        playable: false,
        extras: AaContentStyles.styleExtras(
          browsable: AaContentStyles.styleGrid,
          playable: AaContentStyles.styleList,
        ),
      ),
      MediaItem(
        id: AaMediaId.ytmAlbums,
        title: l10n.albums,
        displaySubtitle: l10n.ytmLibraryTitle,
        artUri: AaContentStyles.drawableUri('cover_albums'),
        playable: false,
        extras: AaContentStyles.styleExtras(
          browsable: AaContentStyles.styleGrid,
          playable: AaContentStyles.styleList,
        ),
      ),
      MediaItem(
        id: AaMediaId.ytmArtists,
        title: l10n.artists,
        displaySubtitle: l10n.ytmLibraryTitle,
        artUri: AaContentStyles.drawableUri('cover_artists'),
        playable: false,
        extras: AaContentStyles.styleExtras(
          browsable: AaContentStyles.styleGrid,
          playable: AaContentStyles.styleList,
        ),
      ),
      MediaItem(
        id: AaMediaId.ytmPodcasts,
        title: l10n.podcasts,
        displaySubtitle: l10n.ytmLibraryTitle,
        artUri: AaContentStyles.drawableUri('cover_podcasts'),
        playable: false,
        extras: AaContentStyles.styleExtras(
          browsable: AaContentStyles.styleGrid,
          playable: AaContentStyles.styleList,
        ),
      ),
    ];
  }

  Future<List<MediaItem>> buildYtmLikedSongsChildren(
    AppLocalizations l10n,
  ) async {
    final videos = await _cache.getYtmLikedSongs(limit: 100);
    final playable = playableVideos(videos).take(100).toList(growable: false);
    if (playable.isEmpty) return const [];

    return [
      MediaItem(
        id: AaMediaId.action(
          AaMediaId.actPlay,
          AaMediaId.ctxYtmLikedSongs,
          'LM',
        ),
        title: l10n.playAll,
        artUri: AaContentStyles.drawableUri('ic_play_arrow'),
        playable: true,
        extras: AaContentStyles.styleExtras(
          playable: AaContentStyles.styleList,
        ),
      ),
      MediaItem(
        id: AaMediaId.action(
          AaMediaId.actShuffle,
          AaMediaId.ctxYtmLikedSongs,
          'LM',
        ),
        title: l10n.shufflePlay,
        artUri: AaContentStyles.drawableUri('ic_shuffle'),
        playable: true,
        extras: AaContentStyles.styleExtras(
          playable: AaContentStyles.styleList,
        ),
      ),
      for (var i = 0; i < playable.length; i++)
        AaContentMapper.videoToMediaItem(
          playable[i],
          contextKind: AaMediaId.ctxYtmLikedSongs,
          contextId: 'LM',
          contextIndex: i,
        ),
    ];
  }

  Future<List<MediaItem>> buildYtmPlaylistsChildren() async {
    final page = await _cache.getLibraryPage(feMusicLikedPlaylists);
    return page.items
        .whereType<PlaylistDetailed>()
        .where(
          (p) =>
              p.playlistId.isNotEmpty &&
              !isYtmLikedSongsPlaylistId(p.playlistId),
        )
        .map(
          (p) => AaContentMapper.playlistToBrowseItem(
            p,
            browsableStyle: AaContentStyles.styleGrid,
          ),
        )
        .toList(growable: false);
  }

  Future<List<MediaItem>> buildYtmAlbumsChildren() async {
    final page = await _cache.getLibraryPage(feMusicLikedAlbums);
    return page.items
        .whereType<AlbumDetailed>()
        .where((a) => a.albumId.isNotEmpty)
        .map(
          (a) => AaContentMapper.albumToBrowseItem(
            a,
            browsableStyle: AaContentStyles.styleGrid,
          ),
        )
        .toList(growable: false);
  }

  Future<List<MediaItem>> buildYtmArtistsChildren() async {
    final page = await _cache.getLibraryPage(feMusicLibrarySubscriptions);
    return page.items
        .whereType<ArtistDetailed>()
        .where((a) => a.artistId.isNotEmpty)
        .map(
          (a) => AaContentMapper.artistToBrowseItem(
            a,
            browsableStyle: AaContentStyles.styleGrid,
          ),
        )
        .toList(growable: false);
  }

  Future<List<MediaItem>> buildYtmPodcastsChildren() async {
    final page = await _cache.getLibraryPage(feMusicLibraryPodcasts);
    return page.items
        .whereType<PodcastDetailed>()
        .where((p) => p.browseId.isNotEmpty)
        .map(
          (p) => AaContentMapper.podcastToBrowseItem(
            p,
            browsableStyle: AaContentStyles.styleGrid,
          ),
        )
        .toList(growable: false);
  }
}

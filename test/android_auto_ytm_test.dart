import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sonora/domain/models/library_models.dart';
import 'package:sonora/domain/models/queue_track.dart';
import 'package:sonora/domain/repositories/library_repository.dart';
import 'package:sonora/domain/repositories/music_repository.dart';
import 'package:sonora/domain/usecases/player/play_video_id_use_case.dart';
import 'package:sonora/presentation/features/player/android_auto/aa_content_styles.dart';
import 'package:sonora/presentation/features/player/android_auto/aa_media_id.dart';
import 'package:sonora/presentation/features/player/android_auto_browser_controller.dart';
import 'package:sonora/presentation/features/player/ytm_like_controller.dart';

class _FakeConnectivity extends Fake implements Connectivity {
  List<ConnectivityResult> results = [ConnectivityResult.wifi];

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => results;
}

class _FakePlayVideoIdUseCase extends Fake implements PlayVideoIdUseCase {
  @override
  Future<String> resolveUrl(String videoId) async =>
      'https://stream.example/$videoId.m4a';

  @override
  Future<MediaItem> execute(
    String videoId, {
    bool? isVideoHint,
    bool? isExplicitHint,
  }) async {
    return QueueTrack(
      videoId: videoId,
      title: 'Resolved $videoId',
      artist: 'Artist $videoId',
      url: 'https://stream.example/$videoId.m4a',
      needsUrl: false,
    ).toFreshMediaItem();
  }
}

class _FakeLibraryRepo extends Fake implements LibraryRepository {
  @override
  Future<List<LikedSongModel>> getAllLikedSongs() async => const [];

  @override
  Future<List<LikedAlbumModel>> getAllLikedAlbums() async => const [];

  @override
  Future<List<FollowedArtistModel>> getAllFollowedArtists() async => const [];

  @override
  Future<List<LocalPlaylistModel>> getAllPlaylists() async => const [];

  @override
  Future<List<LikedPlaylistModel>> getAllLikedPlaylists() async => const [];

  @override
  Future<List<LikedPodcastModel>> getAllLikedPodcasts() async => const [];

  @override
  Future<List<LikedEpisodeModel>> getAllLikedEpisodes() async => const [];

  @override
  Future<List<HistoryModel>> getRecentHistory({int limit = 50}) async =>
      const [];

  @override
  Future<List<HistoryModel>> getMostPlayedSongs({int limit = 50}) async =>
      const [];

  @override
  Future<List<LikedSongModel>> getForgottenFavorites({
    int daysLimit = 30,
  }) async => const [];

  @override
  Future<List<DownloadModel>> getAllDownloads() async => const [];

  @override
  Future<LikedAlbumModel?> getLikedAlbum(String albumId) async => null;

  @override
  Future<FollowedArtistModel?> getFollowedArtist(String artistId) async => null;

  @override
  Future<LikedPlaylistModel?> getLikedPlaylist(String playlistId) async => null;

  @override
  Future<LikedPodcastModel?> getLikedPodcast(String browseId) async => null;
}

class _FakeMusicRepo extends Fake implements MusicRepository {
  final Map<String, LibraryPageResult> libraryPages = {};
  final Map<String, PlaylistFull> playlists = {};
  final Map<String, AlbumFull> albums = {};
  final Map<String, ArtistFull> artists = {};
  final Map<String, PodcastFull> podcasts = {};
  final Map<String, SongFull> songs = {};

  final List<(String videoId, LikeStatus status)> ratedSongs = [];
  final List<(String playlistId, LikeStatus status)> ratedPlaylists = [];
  final List<(String channelId, bool subscribed)> artistSubscriptions = [];

  bool throwOnRateSong = false;
  Completer<SongFull>? songGate;

  @override
  Future<LibraryPageResult> getLibraryPage({
    String browseId = feMusicLibraryLanding,
    String? params,
    String? continuation,
  }) async {
    return libraryPages[browseId] ?? const LibraryPageResult(items: []);
  }

  @override
  Future<String> resolveAlbumId(String albumId) async => albumId;

  @override
  Future<PlaylistFull> getPlaylist(
    String playlistId, {
    int limit = 100,
  }) async =>
      playlists[playlistId] ??
      PlaylistFull(
        type: 'PLAYLIST',
        playlistId: playlistId,
        name: playlistId,
        videoCount: 0,
        thumbnails: const [],
      );

  @override
  Future<List<VideoDetailed>> getPlaylistVideos(String playlistId) async =>
      playlists[playlistId]?.tracks ?? const [];

  @override
  Future<AlbumFull> getAlbum(String albumId) async => albums[albumId]!;

  @override
  Future<ArtistFull> getArtist(String artistId) async => artists[artistId]!;

  @override
  Future<PodcastFull> getPodcast(String playlistId, {int limit = 100}) async =>
      podcasts[playlistId]!;

  @override
  Future<SongFull> getSong(String videoId) async {
    final gate = songGate;
    if (gate != null) return gate.future;
    return songs[videoId]!;
  }

  @override
  Future<void> rateSong(String videoId, LikeStatus status) async {
    if (throwOnRateSong) {
      throw StateError('network error');
    }
    ratedSongs.add((videoId, status));
  }

  @override
  Future<void> ratePlaylist(String playlistId, LikeStatus status) async {
    ratedPlaylists.add((playlistId, status));
  }

  @override
  Future<void> setArtistSubscription(
    String channelId, {
    required bool subscribed,
  }) async {
    artistSubscriptions.add((channelId, subscribed));
  }
}

VideoDetailed _video(String id, String name, {bool isPlayable = true}) {
  return VideoDetailed(
    type: 'SONG',
    videoId: id,
    name: name,
    artists: [ArtistBasic(name: 'Artist', artistId: 'UC1')],
    duration: 180,
    thumbnails: const [],
    isPlayable: isPlayable,
  );
}

SongDetailed _song(String id, String name) {
  return SongDetailed(
    type: 'SONG',
    videoId: id,
    name: name,
    artists: [ArtistBasic(name: 'Artist', artistId: 'UC1')],
    album: null,
    duration: 180,
    thumbnails: const [],
  );
}

SongFull _songFull(String id, LikeStatus likeStatus) {
  return SongFull(
    type: 'SONG',
    videoId: id,
    name: 'Track $id',
    artists: [ArtistBasic(name: 'Artist', artistId: 'UC1')],
    duration: 180,
    thumbnails: const [],
    formats: const [],
    adaptiveFormats: const [],
    likeStatus: likeStatus,
  );
}

void main() {
  late _FakeConnectivity connectivity;
  late _FakeMusicRepo musicRepo;
  late _FakeLibraryRepo libraryRepo;
  late SharedPreferences prefs;
  late AndroidAutoBrowserController controller;
  late bool signedIn;
  late bool forcedOffline;
  late List<YtmMutationEvent> mutations;
  late List<(List<MediaItem> items, int initialIndex)> playedSessions;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    connectivity = _FakeConnectivity();
    musicRepo = _FakeMusicRepo();
    libraryRepo = _FakeLibraryRepo();
    signedIn = true;
    forcedOffline = false;
    mutations = [];
    playedSessions = [];

    controller = AndroidAutoBrowserController(
      musicRepo: musicRepo,
      libraryRepo: libraryRepo,
      playVideoIdUseCase: _FakePlayVideoIdUseCase(),
      connectivity: connectivity,
      isForcedOffline: () => forcedOffline,
      isYtmSignedIn: () async => signedIn,
      onYtmMutation: mutations.add,
      prefs: prefs,
      userQueue: () => const [],
      upNextQueue: () => const [],
      currentMediaItem: () => null,
      awaitReady: () async {},
      playNow:
          (items, {int initialIndex = 0, bool Function()? shouldAbort}) async {
            playedSessions.add((items, initialIndex));
          },
    );
  });

  group('Android Auto YT Music library browse tree', () {
    test('prepends YT Music folder at index 0 of Library when signed in and online', () async {
      final signedInItems = await controller.getChildren(AaMediaId.library);
      expect(signedInItems.first.id, AaMediaId.ytmLibrary);

      signedIn = false;
      final signedOutItems = await controller.getChildren(AaMediaId.library);
      expect(signedOutItems.any((i) => i.id == AaMediaId.ytmLibrary), isFalse);

      signedIn = true;
      forcedOffline = true;
      final offlineItems = await controller.getChildren(AaMediaId.library);
      expect(offlineItems.any((i) => i.id == AaMediaId.ytmLibrary), isFalse);
    });

    test('ytmLibrary exposes the 5 slim driving folders and hides them offline/signed out', () async {
      final root = await controller.getChildren(AaMediaId.ytmLibrary);
      expect(root.map((e) => e.id).toList(), [
        AaMediaId.ytmLikedSongs,
        AaMediaId.ytmPlaylists,
        AaMediaId.ytmAlbums,
        AaMediaId.ytmArtists,
        AaMediaId.ytmPodcasts,
      ]);

      signedIn = false;
      expect(await controller.getChildren(AaMediaId.ytmLibrary), isEmpty);

      signedIn = true;
      connectivity.results = [ConnectivityResult.none];
      expect(await controller.getChildren(AaMediaId.ytmLibrary), isEmpty);
    });

    test(
      'ytmLikedSongs maps Play All, Shuffle, and playable LM tracks',
      () async {
        musicRepo.playlists['LM'] = PlaylistFull(
          type: 'PLAYLIST',
          playlistId: 'LM',
          name: 'Liked Music',
          videoCount: 3,
          thumbnails: const [],
          tracks: [
            _video('v1', 'Track One'),
            _video('v2', 'Blocked Track', isPlayable: false),
            _video('v3', 'Track Two'),
          ],
        );

        final items = await controller.getChildren(AaMediaId.ytmLikedSongs);
        expect(items.length, 4);
        expect(
          items[0].id,
          AaMediaId.action(AaMediaId.actPlay, AaMediaId.ctxYtmLikedSongs, 'LM'),
        );
        expect(
          items[1].id,
          AaMediaId.action(
            AaMediaId.actShuffle,
            AaMediaId.ctxYtmLikedSongs,
            'LM',
          ),
        );
        expect(
          items[2].id,
          AaMediaId.playTrack(
            contextKind: AaMediaId.ctxYtmLikedSongs,
            contextId: 'LM',
            index: 0,
            videoId: 'v1',
          ),
        );
        expect(
          items[3].id,
          AaMediaId.playTrack(
            contextKind: AaMediaId.ctxYtmLikedSongs,
            contextId: 'LM',
            index: 1,
            videoId: 'v3',
          ),
        );
      },
    );

    test(
      'ytmPlaylists excludes LM/VLLM and other YTM folders map browse items',
      () async {
        musicRepo.libraryPages[feMusicLikedPlaylists] = LibraryPageResult(
          items: [
            PlaylistDetailed(
              type: 'PLAYLIST',
              playlistId: 'VLLM',
              name: 'Liked Music',
              thumbnails: const [],
            ),
            PlaylistDetailed(
              type: 'PLAYLIST',
              playlistId: 'PL_custom',
              name: 'Road Trip',
              thumbnails: const [],
            ),
          ],
        );
        musicRepo.libraryPages[feMusicLikedAlbums] = LibraryPageResult(
          items: [
            AlbumDetailed(
              type: 'ALBUM',
              albumId: 'MPREb_1',
              playlistId: 'OLAK_1',
              name: 'Album One',
              thumbnails: const [],
            ),
          ],
        );
        musicRepo.libraryPages[feMusicLibrarySubscriptions] = LibraryPageResult(
          items: [
            ArtistDetailed(
              artistId: 'UC_art_1',
              name: 'Artist One',
              type: 'ARTIST',
              thumbnails: const [],
            ),
          ],
        );
        musicRepo.libraryPages[feMusicLibraryPodcasts] = LibraryPageResult(
          items: [
            PodcastDetailed(
              type: 'PODCAST',
              browseId: 'MPSP_pod_1',
              name: 'Podcast One',
              thumbnails: const [],
            ),
          ],
        );

        final playlists = await controller.getChildren(AaMediaId.ytmPlaylists);
        expect(playlists.map((e) => e.id), [
          AaMediaId.remotePlaylist('PL_custom'),
        ]);

        final albums = await controller.getChildren(AaMediaId.ytmAlbums);
        expect(albums.map((e) => e.id), [AaMediaId.album('MPREb_1')]);

        final artists = await controller.getChildren(AaMediaId.ytmArtists);
        expect(artists.map((e) => e.id), [AaMediaId.artist('UC_art_1')]);

        final podcasts = await controller.getChildren(AaMediaId.ytmPodcasts);
        expect(podcasts.map((e) => e.id), [AaMediaId.podcast('MPSP_pod_1')]);
      },
    );

    test('suggested includes YTM Liked Songs quick launch only when signed in & online', () async {
      final online = await controller.getChildren(AaMediaId.suggested);
      expect(
        online.any(
          (i) =>
              i.id ==
              AaMediaId.action(
                AaMediaId.actShuffle,
                AaMediaId.ctxYtmLikedSongs,
                'LM',
              ),
        ),
        isTrue,
      );

      signedIn = false;
      final out = await controller.getChildren(AaMediaId.suggested);
      expect(
        out.any((i) => i.id.contains(AaMediaId.ctxYtmLikedSongs)),
        isFalse,
      );
    });
  });

  group('Inline actYtmAffinity & playback dispatch', () {
    test('detail pages expose ic_ytm_filled/outline and toggle toggles remote state + cache override', () async {
      musicRepo.artists['MPLAUC_a1'] = ArtistFull(
        artistId: 'MPLAUC_a1',
        name: 'Artist A',
        type: 'ARTIST',
        thumbnails: const [],
        topSongs: [_song('s1', 'Hit')],
        topAlbums: const [],
        topSingles: const [],
        topVideos: const [],
        featuredOn: const [],
        similarArtists: const [],
        isSubscribed: false,
      );
      musicRepo.albums['MPREb_a1'] = AlbumFull(
        type: 'ALBUM',
        albumId: 'MPREb_a1',
        playlistId: 'OLAK5uy_alb1',
        name: 'Album A',
        thumbnails: const [],
        songs: [_song('s1', 'Track 1')],
        relatedReleases: const [],
        isSaved: true,
      );
      musicRepo.playlists['VLPL_ro'] = PlaylistFull(
        type: 'PLAYLIST',
        playlistId: 'VLPL_ro',
        name: 'Public PL',
        videoCount: 1,
        thumbnails: const [],
        tracks: [_video('s1', 'Track 1')],
        isSaved: false,
        isEditable: false,
      );
      musicRepo.playlists['PL_own'] = PlaylistFull(
        type: 'PLAYLIST',
        playlistId: 'PL_own',
        name: 'My Editable PL',
        videoCount: 1,
        thumbnails: const [],
        tracks: [_video('s1', 'Track 1')],
        isSaved: true,
        isEditable: true,
      );
      musicRepo.podcasts['MPSP_p1'] = PodcastFull(
        browseId: 'MPSP_p1',
        name: 'Pod A',
        thumbnails: const [],
        episodes: const [],
      );
      musicRepo.libraryPages[feMusicLibraryPodcasts] = LibraryPageResult(
        items: [
          PodcastDetailed(
            type: 'PODCAST',
            browseId: 'MPSP_p1',
            name: 'Pod A',
            thumbnails: const [],
          ),
        ],
      );

      // Artist browse + toggle
      final artistItems = await controller.getChildren(
        AaMediaId.artist('MPLAUC_a1'),
      );
      final artistYtm = artistItems.firstWhere(
        (i) => i.id.contains(AaMediaId.actYtmAffinity),
      );
      expect(artistYtm.artUri, AaContentStyles.drawableUri('ic_ytm_outline'));

      await controller.playFromMediaId(artistYtm.id);
      expect(musicRepo.artistSubscriptions, [('UC_a1', true)]);
      expect(mutations.last.kind, YtmMutationKind.artistSubscription);
      expect(mutations.last.isActive, isTrue);

      final artistItemsAfter = await controller.getChildren(
        AaMediaId.artist('MPLAUC_a1'),
      );
      final artistYtmAfter = artistItemsAfter.firstWhere(
        (i) => i.id.contains(AaMediaId.actYtmAffinity),
      );
      expect(
        artistYtmAfter.artUri,
        AaContentStyles.drawableUri('ic_ytm_filled'),
      );

      // Official Artist Channel: browse id differs from subscription channelId.
      musicRepo.artists['MPLAUC_oac_browse'] = ArtistFull(
        artistId: 'UC_oac_browse',
        channelId: 'UC_oac_sub',
        name: 'OAC Artist',
        type: 'ARTIST',
        thumbnails: const [],
        topSongs: [_song('s2', 'OAC Hit')],
        topAlbums: const [],
        topSingles: const [],
        topVideos: const [],
        featuredOn: const [],
        similarArtists: const [],
        isSubscribed: true,
      );
      musicRepo.artistSubscriptions.clear();
      final oacItems = await controller.getChildren(
        AaMediaId.artist('MPLAUC_oac_browse'),
      );
      final oacYtm = oacItems.firstWhere(
        (i) => i.id.contains(AaMediaId.actYtmAffinity),
      );
      expect(oacYtm.artUri, AaContentStyles.drawableUri('ic_ytm_filled'));
      await controller.playFromMediaId(oacYtm.id);
      expect(musicRepo.artistSubscriptions, [('UC_oac_sub', false)]);
      final oacItemsAfter = await controller.getChildren(
        AaMediaId.artist('MPLAUC_oac_browse'),
      );
      final oacYtmAfter = oacItemsAfter.firstWhere(
        (i) => i.id.contains(AaMediaId.actYtmAffinity),
      );
      expect(oacYtmAfter.artUri, AaContentStyles.drawableUri('ic_ytm_outline'));

      // Album browse + toggle
      final albumItems = await controller.getChildren(
        AaMediaId.album('MPREb_a1'),
      );
      final albumYtm = albumItems.firstWhere(
        (i) => i.id.contains(AaMediaId.actYtmAffinity),
      );
      expect(albumYtm.artUri, AaContentStyles.drawableUri('ic_ytm_filled'));
      await controller.playFromMediaId(albumYtm.id);
      expect(musicRepo.ratedPlaylists, [
        ('OLAK5uy_alb1', LikeStatus.indifferent),
      ]);
      expect(mutations.last.kind, YtmMutationKind.albumSaved);
      expect(mutations.last.isActive, isFalse);

      // Non-editable playlist browse + toggle
      final plItems = await controller.getChildren(
        AaMediaId.remotePlaylist('VLPL_ro'),
      );
      final plYtm = plItems.firstWhere(
        (i) => i.id.contains(AaMediaId.actYtmAffinity),
      );
      expect(plYtm.artUri, AaContentStyles.drawableUri('ic_ytm_outline'));
      await controller.playFromMediaId(plYtm.id);
      expect(musicRepo.ratedPlaylists.last, ('PL_ro', LikeStatus.like));
      expect(mutations.last.kind, YtmMutationKind.playlistSaved);
      expect(mutations.last.isActive, isTrue);

      // Editable owned playlist hides actYtmAffinity
      final ownItems = await controller.getChildren(
        AaMediaId.remotePlaylist('PL_own'),
      );
      expect(
        ownItems.any((i) => i.id.contains(AaMediaId.actYtmAffinity)),
        isFalse,
      );

      // Podcast browse + toggle (initially saved in feMusicLibraryPodcasts)
      final podItems = await controller.getChildren(
        AaMediaId.podcast('MPSP_p1'),
      );
      final podYtm = podItems.firstWhere(
        (i) => i.id.contains(AaMediaId.actYtmAffinity),
      );
      expect(podYtm.artUri, AaContentStyles.drawableUri('ic_ytm_filled'));
      await controller.playFromMediaId(podYtm.id);
      expect(musicRepo.ratedPlaylists.last, ('_p1', LikeStatus.indifferent));
      expect(mutations.last.kind, YtmMutationKind.podcastSaved);
      expect(mutations.last.isActive, isFalse);
    });

    test(
      'contextual track play and play-all work for ctxYtmLikedSongs',
      () async {
        musicRepo.playlists['LM'] = PlaylistFull(
          type: 'PLAYLIST',
          playlistId: 'LM',
          name: 'Liked Music',
          videoCount: 2,
          thumbnails: const [],
          tracks: [_video('v1', 'One'), _video('v2', 'Two')],
        );

        await controller.playFromMediaId(
          AaMediaId.playTrack(
            contextKind: AaMediaId.ctxYtmLikedSongs,
            contextId: 'LM',
            index: 1,
            videoId: 'v2',
          ),
        );
        expect(playedSessions.length, 1);
        expect(playedSessions.last.$1.map((e) => e.id).toList(), ['v1', 'v2']);
        expect(playedSessions.last.$2, 1);

        await controller.playFromMediaId(
          AaMediaId.action(AaMediaId.actPlay, AaMediaId.ctxYtmLikedSongs, 'LM'),
        );
        expect(playedSessions.length, 2);
        expect(playedSessions.last.$2, 0);
      },
    );
  });

  group('YtmLikeController', () {
    test('checks song rating, caches result, toggles optimistically and rolls back on error', () async {
      musicRepo.songs['vid1'] = _songFull('vid1', LikeStatus.like);
      var stateChangedCalls = 0;
      final notified = <String>[];
      final emitted = <YtmMutationEvent>[];

      final likeCtrl = YtmLikeController(
        musicRepo: musicRepo,
        isYtmSignedIn: () async => signedIn,
        isOffline: () => forcedOffline,
        onStateChanged: () => stateChangedCalls++,
        onMutation: emitted.add,
        onNotifyChildrenChanged: notified.add,
      );

      final item = const QueueTrack(
        videoId: 'vid1',
        title: 'One',
        artist: 'Artist',
      ).toFreshMediaItem();

      await likeCtrl.checkCurrentSongLiked(item);
      expect(likeCtrl.isSignedIn, isTrue);
      expect(likeCtrl.isCurrentSongLiked, isTrue);
      expect(stateChangedCalls, greaterThan(0));

      // Toggle off succeeds
      final ok = await likeCtrl.toggleCurrentSongLike(item);
      expect(ok, isTrue);
      expect(likeCtrl.isCurrentSongLiked, isFalse);
      expect(musicRepo.ratedSongs, [('vid1', LikeStatus.indifferent)]);
      expect(notified, [AaMediaId.ytmLikedSongs]);
      expect(emitted.single.kind, YtmMutationKind.songLike);
      expect(emitted.single.isActive, isFalse);

      // Toggle back on fails -> rolls back to false
      musicRepo.throwOnRateSong = true;
      final failed = await likeCtrl.toggleCurrentSongLike(item);
      expect(failed, isFalse);
      expect(likeCtrl.isCurrentSongLiked, isFalse);

      // External sync updates active song
      likeCtrl.applyExternalLike('vid1', true);
      expect(likeCtrl.isCurrentSongLiked, isTrue);

      // Episodes stay unliked
      final episode = const QueueTrack(
        videoId: 'ep1',
        title: 'Episode',
        artist: 'Pod',
        contentType: 'episode',
      ).toFreshMediaItem();
      await likeCtrl.checkCurrentSongLiked(episode);
      expect(likeCtrl.isCurrentSongLiked, isFalse);
      expect(await likeCtrl.toggleCurrentSongLike(episode), isFalse);

      likeCtrl.reset();
      expect(likeCtrl.isSignedIn, isFalse);
      expect(likeCtrl.isCurrentSongLiked, isFalse);
    });

    test(
      'refreshSessionState discards stale in-flight getSong responses',
      () async {
        final gate = Completer<SongFull>();
        musicRepo.songGate = gate;

        final likeCtrl = YtmLikeController(
          musicRepo: musicRepo,
          isYtmSignedIn: () async => signedIn,
          isOffline: () => forcedOffline,
          onStateChanged: () {},
        );

        final item = const QueueTrack(
          videoId: 'vid_race',
          title: 'Race',
          artist: 'Artist',
        ).toFreshMediaItem();

        final inFlightCheck = likeCtrl.checkCurrentSongLiked(item);
        await Future<void>.delayed(Duration.zero);

        signedIn = false;
        await likeCtrl.refreshSessionState(item);
        expect(likeCtrl.isSignedIn, isFalse);
        expect(likeCtrl.isCurrentSongLiked, isFalse);

        // Completing the stale getSong response must not overwrite signed-out state.
        gate.complete(_songFull('vid_race', LikeStatus.like));
        await inFlightCheck;
        expect(likeCtrl.isSignedIn, isFalse);
        expect(likeCtrl.isCurrentSongLiked, isFalse);
      },
    );
  });
}

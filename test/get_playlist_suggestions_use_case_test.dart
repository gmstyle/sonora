import 'dart:math';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonora/domain/models/library_models.dart';
import 'package:sonora/domain/repositories/library_repository.dart';
import 'package:sonora/domain/repositories/music_repository.dart';
import 'package:sonora/domain/usecases/playlist/get_playlist_suggestions_use_case.dart';

class _FakeMusicRepository extends Fake implements MusicRepository {
  PlaylistSuggestionsResult Function(String playlistId, String? continuation)?
  onSuggestions;
  WatchPlaylistResult? watchResult;
  List<SongDetailed> searchResult = const [];
  final List<String> calls = [];

  @override
  Future<PlaylistSuggestionsResult> getPlaylistSuggestions(
    String playlistId, {
    String? continuation,
  }) async {
    calls.add('suggestions:$playlistId:${continuation ?? ''}');
    if (onSuggestions != null) {
      return onSuggestions!(playlistId, continuation);
    }
    return const PlaylistSuggestionsResult(tracks: []);
  }

  @override
  Future<WatchPlaylistResult> getWatchPlaylist({
    String? videoId,
    String? playlistId,
    bool radio = false,
    bool shuffle = false,
    String? params,
  }) async {
    calls.add('watch:$videoId:radio=$radio');
    return watchResult ?? WatchPlaylistResult(tracks: const []);
  }

  @override
  Future<List<SongDetailed>> searchSongs(String query, {int limit = 20}) async {
    calls.add('search:$query');
    return searchResult;
  }
}

class _FakeLibraryRepository extends Fake implements LibraryRepository {
  List<LikedSongModel> liked = const [];
  List<HistoryModel> history = const [];

  @override
  Future<List<LikedSongModel>> getAllLikedSongs() async => liked;

  @override
  Future<List<HistoryModel>> getRecentHistory({int limit = 50}) async =>
      history;
}

VideoDetailed _video(String id, {bool playable = true}) => VideoDetailed(
  type: 'SONG',
  videoId: id,
  name: 'Track $id',
  artists: [ArtistBasic(name: 'Artist $id')],
  duration: 180,
  thumbnails: const [],
  isPlayable: playable,
);

void main() {
  group('GetPlaylistSuggestionsUseCase', () {
    test('forYtmPlaylist uses native suggestions, filters unplayable/existing, and returns continuation', () async {
      final music = _FakeMusicRepository()
        ..onSuggestions = (pid, cont) => PlaylistSuggestionsResult(
          tracks: [
            _video('existing1'),
            _video('unplayable', playable: false),
            _video('sug1'),
            _video('sug1'),
            _video('sug2'),
          ],
          continuation: 'reload_tok_1',
        );
      final library = _FakeLibraryRepository();
      final useCase = GetPlaylistSuggestionsUseCase(
        music,
        library,
        random: Random(1),
      );

      final batch = await useCase.forYtmPlaylist(
        playlistId: 'PL_1',
        playlistName: 'My Mix',
        existingVideoIds: {'existing1'},
        continuation: 'init_tok',
      );

      expect(music.calls, ['suggestions:PL_1:init_tok']);
      expect(batch.tracks.map((t) => t.videoId), ['sug1', 'sug2']);
      expect(batch.continuation, 'reload_tok_1');
    });

    test('forYtmPlaylist falls back to title search and local library when native returns empty or throws', () async {
      final music = _FakeMusicRepository()
        ..onSuggestions = (_, _) {
          throw Exception('browse failed');
        }
        ..searchResult = [
          SongDetailed(
            type: 'SONG',
            videoId: 'search1',
            name: 'Jazz Tune',
            artists: [ArtistBasic(name: 'Miles')],
            thumbnails: const [],
          ),
        ];
      final library = _FakeLibraryRepository()
        ..liked = [
          LikedSongModel(
            videoId: 'liked1',
            title: 'Liked Song',
            artist: 'Artist L',
            addedAt: DateTime(2026),
          ),
        ];
      final useCase = GetPlaylistSuggestionsUseCase(
        music,
        library,
        random: Random(2),
      );

      final batch = await useCase.forYtmPlaylist(
        playlistId: 'PL_EMPTY',
        playlistName: 'Jazz Vibes',
        existingVideoIds: const {},
      );

      expect(batch.tracks.map((t) => t.videoId), ['search1', 'liked1']);
      expect(batch.continuation, isNull);
      expect(music.calls, contains('search:Jazz Vibes'));
    });

    test('forLocalPlaylist works offline from liked songs and history while excluding episodes and existing tracks', () async {
      final music = _FakeMusicRepository();
      final library = _FakeLibraryRepository()
        ..liked = [
          LikedSongModel(
            videoId: 'in_playlist',
            title: 'Already In',
            artist: 'A',
            addedAt: DateTime(2026),
          ),
          LikedSongModel(
            videoId: 'liked_ok',
            title: 'Liked Ok',
            artist: 'B',
            addedAt: DateTime(2026),
          ),
        ]
        ..history = [
          HistoryModel(
            id: 1,
            videoId: 'ep_1',
            title: 'Podcast Ep',
            artist: 'Show',
            playedAt: DateTime(2026),
            playCount: 1,
            contentType: 'episode',
          ),
          HistoryModel(
            id: 2,
            videoId: 'hist_ok',
            title: 'Recent Song',
            artist: 'C',
            playedAt: DateTime(2026),
            playCount: 1,
            contentType: 'song',
          ),
        ];
      final useCase = GetPlaylistSuggestionsUseCase(
        music,
        library,
        random: Random(3),
      );

      final tracks = await useCase.forLocalPlaylist(
        playlistName: 'Workout',
        existingVideoIds: {'in_playlist'},
        isOffline: true,
      );

      expect(music.calls, isEmpty);
      expect(tracks.map((t) => t.videoId), ['liked_ok', 'hist_ok']);
    });

    test('forLocalPlaylist enriches online with watch radio when non-empty and prioritizes unseen tracks on refresh', () async {
      final music = _FakeMusicRepository()
        ..watchResult = WatchPlaylistResult(
          tracks: [
            WatchTrack(
              videoId: 'seed1',
              title: 'Seed',
              artists: [ArtistBasic(name: 'Seed Artist')],
              duration: 200,
              thumbnails: const [],
            ),
            WatchTrack(
              videoId: 'rel1',
              title: 'Related 1',
              artists: [ArtistBasic(name: 'Rel Artist')],
              duration: 210,
              thumbnails: const [],
            ),
            WatchTrack(
              videoId: 'rel2',
              title: 'Related 2',
              artists: [ArtistBasic(name: 'Rel Artist')],
              duration: 220,
              thumbnails: const [],
            ),
          ],
        );
      final library = _FakeLibraryRepository()
        ..liked = [
          LikedSongModel(
            videoId: 'liked_unseen',
            title: 'Unseen Liked',
            artist: 'D',
            addedAt: DateTime(2026),
          ),
        ];
      final useCase = GetPlaylistSuggestionsUseCase(
        music,
        library,
        random: Random(4),
      );

      final refreshed = await useCase.forLocalPlaylist(
        playlistName: 'Road Trip',
        existingVideoIds: {'seed1'},
        isOffline: false,
        excludeVideoIds: {'rel1'},
        refreshCount: 1,
        limit: 2,
      );

      expect(music.calls, ['watch:seed1:radio=true']);
      // Unseen tracks (rel2, liked_unseen) come before previously shown rel1.
      expect(refreshed.map((t) => t.videoId).toSet(), {'rel2', 'liked_unseen'});
    });

    test('forYtmPlaylist falls back on refresh when no continuation token or when native repeats already-shown tracks', () async {
      final music = _FakeMusicRepository()
        ..onSuggestions = (pid, cont) {
          return PlaylistSuggestionsResult(
            tracks: [_video('same1')],
            continuation: cont,
          );
        }
        ..searchResult = [
          SongDetailed(
            type: 'SONG',
            videoId: 'fresh_fallback',
            name: 'Fresh Fallback',
            artists: [ArtistBasic(name: 'Artist F')],
            thumbnails: const [],
          ),
        ];
      final library = _FakeLibraryRepository();
      final useCase = GetPlaylistSuggestionsUseCase(
        music,
        library,
        random: Random(5),
      );

      // Refresh without continuation skips native and goes straight to fallback.
      final noCont = await useCase.forYtmPlaylist(
        playlistId: 'PL_1',
        playlistName: 'Indie',
        existingVideoIds: const {},
        continuation: null,
        excludeVideoIds: {'same1'},
        refreshCount: 1,
      );
      expect(music.calls, ['search:Indie']);
      expect(noCont.tracks.map((t) => t.videoId), ['fresh_fallback']);
      expect(noCont.continuation, isNull);

      music.calls.clear();

      // Native returns only already-shown tracks -> falls back instead of repeating.
      final allSeen = await useCase.forYtmPlaylist(
        playlistId: 'PL_1',
        playlistName: 'Indie',
        existingVideoIds: const {},
        continuation: 'tok_repeat',
        excludeVideoIds: {'same1'},
        refreshCount: 1,
      );
      expect(allSeen.tracks.map((t) => t.videoId), ['fresh_fallback']);
      expect(allSeen.continuation, isNull);
    });
  });
}

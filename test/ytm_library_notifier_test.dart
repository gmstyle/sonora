import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonora/domain/repositories/music_repository.dart';
import 'package:sonora/presentation/providers/connectivity_provider.dart';
import 'package:sonora/presentation/providers/music_repository_provider.dart';
import 'package:sonora/presentation/providers/youtube_account_provider.dart';
import 'package:sonora/presentation/providers/ytm_library_notifier.dart';

class _FakeMusicRepository extends Fake implements MusicRepository {
  bool shouldFail = false;
  final List<String> calls = [];
  String createResultId = 'PL_new_123';
  List<PlaylistAddTarget> targets = const [];

  @override
  Future<LibraryPageResult> getLibraryPage({
    String browseId = feMusicLibraryLanding,
    String? params,
    String? continuation,
  }) async {
    return LibraryPageResult(items: const []);
  }

  @override
  Future<List<PlaylistAddTarget>> getAddToPlaylistTargets(
    String videoId,
  ) async {
    calls.add('targets:$videoId');
    if (shouldFail) throw StateError('network error');
    return targets;
  }

  @override
  Future<void> rateSong(String videoId, LikeStatus status) async {
    calls.add('rateSong:$videoId:${status.name}');
    if (shouldFail) throw StateError('rateSong failed');
  }

  @override
  Future<void> ratePlaylist(String playlistId, LikeStatus status) async {
    calls.add('ratePlaylist:$playlistId:${status.name}');
    if (shouldFail) throw StateError('ratePlaylist failed');
  }

  @override
  Future<void> setArtistSubscription(
    String channelId, {
    required bool subscribed,
  }) async {
    calls.add('sub:$channelId:$subscribed');
    if (shouldFail) throw StateError('sub failed');
  }

  @override
  Future<String> createYtmPlaylist(
    String title, {
    PlaylistPrivacy privacy = PlaylistPrivacy.private,
    List<String> videoIds = const [],
    String? description,
  }) async {
    calls.add('create:$title:${privacy.name}:${videoIds.join(',')}');
    if (shouldFail) throw StateError('create failed');
    return createResultId;
  }

  @override
  Future<void> addVideosToYtmPlaylist(
    String playlistId,
    List<String> videoIds,
  ) async {
    calls.add('add:$playlistId:${videoIds.join(',')}');
    if (shouldFail) throw StateError('add failed');
  }

  @override
  Future<void> removeVideoFromYtmPlaylist(
    String playlistId, {
    required String setVideoId,
    String? videoId,
  }) async {
    calls.add('remove:$playlistId:$setVideoId:$videoId');
    if (shouldFail) throw StateError('remove failed');
  }

  @override
  Future<void> renameYtmPlaylist(String playlistId, String title) async {
    calls.add('rename:$playlistId:$title');
    if (shouldFail) throw StateError('rename failed');
  }

  @override
  Future<void> deleteYtmPlaylist(String playlistId) async {
    calls.add('delete:$playlistId');
    if (shouldFail) throw StateError('delete failed');
  }
}

class _FakeYoutubeAccount extends YoutubeAccountNotifier {
  _FakeYoutubeAccount(this._signedIn);

  bool _signedIn;

  @override
  YoutubeAccountState build() => YoutubeAccountState(signedIn: _signedIn);

  void bumpSession({required bool signedIn}) {
    _signedIn = signedIn;
    state = YoutubeAccountState(
      signedIn: signedIn,
      sessionGeneration: state.sessionGeneration + 1,
    );
  }
}

void main() {
  test(
    'optimistically updates ratings/subscriptions and rolls back on failure',
    () async {
      final repo = _FakeMusicRepository();
      final account = _FakeYoutubeAccount(true);
      final container = ProviderContainer(
        overrides: [
          musicRepositoryProvider.overrideWithValue(repo),
          youtubeAccountProvider.overrideWith(() => account),
          isOfflineProvider.overrideWithValue(false),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(ytmLibraryActionsProvider.notifier);

      expect(await notifier.rateSong('dQw4w9WgXcQ', LikeStatus.like), isTrue);
      expect(
        container.read(ytmLibraryActionsProvider).songLiked('dQw4w9WgXcQ'),
        isTrue,
      );

      repo.shouldFail = true;
      expect(
        await notifier.rateSong('dQw4w9WgXcQ', LikeStatus.indifferent),
        isFalse,
      );
      expect(
        container.read(ytmLibraryActionsProvider).songLiked('dQw4w9WgXcQ'),
        isTrue,
      );

      repo.shouldFail = false;
      expect(
        await notifier.setArtistSubscription('MPLAUC_art_1', subscribed: true),
        isTrue,
      );
      expect(repo.calls, contains('sub:UC_art_1:true'));
      expect(
        container.read(ytmLibraryActionsProvider).artistSubscribed('UC_art_1'),
        isTrue,
      );

      expect(
        await notifier.rateCollection('VLPL_mix_1', LikeStatus.like),
        isTrue,
      );
      expect(repo.calls, contains('ratePlaylist:PL_mix_1:like'));
      expect(
        container.read(ytmLibraryActionsProvider).collectionSaved('PL_mix_1'),
        isTrue,
      );
    },
  );

  test('executes playlist CRUD and resets state on session change', () async {
    final repo = _FakeMusicRepository();
    final account = _FakeYoutubeAccount(true);
    final container = ProviderContainer(
      overrides: [
        musicRepositoryProvider.overrideWithValue(repo),
        youtubeAccountProvider.overrideWith(() => account),
        isOfflineProvider.overrideWithValue(false),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(ytmLibraryActionsProvider.notifier);

    final createdId = await notifier.createPlaylist(
      'Roadtrip',
      privacy: PlaylistPrivacy.unlisted,
      videoIds: const ['dQw4w9WgXcQ'],
    );
    expect(createdId, 'PL_new_123');

    expect(
      await notifier.addVideosToPlaylist('VLPL_new_123', const ['abc12345678']),
      isTrue,
    );
    expect(
      await notifier.removeVideoFromPlaylist(
        'PL_new_123',
        setVideoId: 'SET_1',
        videoId: 'abc12345678',
      ),
      isTrue,
    );
    expect(await notifier.renamePlaylist('PL_new_123', 'Chill Mix'), isTrue);
    expect(await notifier.deletePlaylist('PL_new_123'), isTrue);
    expect(repo.calls, [
      'create:Roadtrip:unlisted:dQw4w9WgXcQ',
      'add:PL_new_123:abc12345678',
      'remove:PL_new_123:SET_1:abc12345678',
      'rename:PL_new_123:Chill Mix',
      'delete:PL_new_123',
    ]);

    await notifier.rateSong('dQw4w9WgXcQ', LikeStatus.like);
    expect(
      container.read(ytmLibraryActionsProvider).songLiked('dQw4w9WgXcQ'),
      isTrue,
    );

    account.bumpSession(signedIn: false);
    expect(
      container.read(ytmLibraryActionsProvider).songLiked('dQw4w9WgXcQ'),
      isNull,
    );
    expect(await notifier.rateSong('dQw4w9WgXcQ', LikeStatus.like), isFalse);
  });

  test('offline guard blocks mutations without hitting repository', () async {
    final repo = _FakeMusicRepository();
    final account = _FakeYoutubeAccount(true);
    final container = ProviderContainer(
      overrides: [
        musicRepositoryProvider.overrideWithValue(repo),
        youtubeAccountProvider.overrideWith(() => account),
        isOfflineProvider.overrideWithValue(true),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(ytmLibraryActionsProvider.notifier);
    expect(await notifier.rateSong('dQw4w9WgXcQ', LikeStatus.like), isFalse);
    expect(await notifier.createPlaylist('Blocked'), isNull);
    expect(repo.calls, isEmpty);
  });
}

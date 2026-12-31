import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonora/domain/repositories/music_repository.dart';
import 'package:sonora/presentation/features/ytm_library/providers/ytm_library_provider.dart';
import 'package:sonora/presentation/providers/connectivity_provider.dart';
import 'package:sonora/presentation/providers/music_repository_provider.dart';
import 'package:sonora/presentation/providers/youtube_account_provider.dart';
import 'package:sonora/presentation/providers/ytm_library_notifier.dart';

class _FakeMusicRepository extends Fake implements MusicRepository {
  bool shouldFail = false;
  Object? addError;
  final List<String> calls = [];
  String createResultId = 'PL_new_123';
  List<PlaylistAddTarget> targets = const [];
  List<VideoDetailed> playlistVideos = const [];

  @override
  Future<LibraryPageResult> getLibraryPage({
    String browseId = feMusicLibraryLanding,
    String? params,
    String? continuation,
  }) async {
    calls.add('library:$browseId');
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
  Future<List<VideoDetailed>> getPlaylistVideos(String playlistId) async {
    calls.add('videos:$playlistId');
    return playlistVideos;
  }

  @override
  Future<void> addVideosToYtmPlaylist(
    String playlistId,
    List<String> videoIds,
  ) async {
    calls.add('add:$playlistId:${videoIds.join(',')}');
    if (addError != null) throw addError!;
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
  Future<void> editYtmPlaylist(
    String playlistId, {
    String? title,
    String? description,
    PlaylistPrivacy? privacy,
  }) async {
    calls.add('edit:$playlistId:$title:$description:${privacy?.wireValue}');
    if (shouldFail) throw StateError('edit failed');
  }

  @override
  Future<void> moveYtmPlaylistVideo(
    String playlistId, {
    required String setVideoId,
    String? beforeSetVideoId,
  }) async {
    calls.add('move:$playlistId:$setVideoId:$beforeSetVideoId');
    if (shouldFail) throw StateError('move failed');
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

  @override
  Future<void> removeYtmHistoryItem(String feedbackToken) async {
    calls.add('removeHistory:$feedbackToken');
    if (shouldFail) throw StateError('removeHistory failed');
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

      // Official Artist Channel: browse id differs from subscription channelId.
      repo.calls.clear();
      expect(
        await notifier.setArtistSubscription(
          'UC_browse_oac',
          subscribed: false,
          channelId: 'MPLAUC_oac_channel',
        ),
        isTrue,
      );
      expect(repo.calls, contains('sub:UC_oac_channel:false'));
      expect(repo.calls, isNot(contains('sub:UC_browse_oac:false')));
      expect(
        container
            .read(ytmLibraryActionsProvider)
            .artistSubscribed('UC_browse_oac'),
        isFalse,
      );
      expect(
        container
            .read(ytmLibraryActionsProvider)
            .artistSubscribed('UC_oac_channel'),
        isFalse,
      );

      // Failure rolls back both browse id and channelId keys.
      repo.shouldFail = true;
      expect(
        await notifier.setArtistSubscription(
          'UC_browse_oac',
          subscribed: true,
          channelId: 'UC_oac_channel',
        ),
        isFalse,
      );
      expect(
        container
            .read(ytmLibraryActionsProvider)
            .artistSubscribed('UC_browse_oac'),
        isFalse,
      );
      expect(
        container
            .read(ytmLibraryActionsProvider)
            .artistSubscribed('UC_oac_channel'),
        isFalse,
      );
      repo.shouldFail = false;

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

  test(
    'filters system playlists from targets and blocks editing LM/SE/WL',
    () async {
      final repo = _FakeMusicRepository()
        ..targets = const [
          PlaylistAddTarget(playlistId: 'LM', title: 'Liked Music'),
          PlaylistAddTarget(playlistId: 'VLSE', title: 'Episodes for Later'),
          PlaylistAddTarget(playlistId: 'WL', title: 'Watch Later'),
          PlaylistAddTarget(playlistId: 'PL_real', title: 'My Mix'),
        ];
      final account = _FakeYoutubeAccount(true);
      final container = ProviderContainer(
        overrides: [
          musicRepositoryProvider.overrideWithValue(repo),
          youtubeAccountProvider.overrideWith(() => account),
          isOfflineProvider.overrideWithValue(false),
        ],
      );
      addTearDown(container.dispose);

      final targets = await container.read(
        ytmPlaylistTargetsProvider('dQw4w9WgXcQ').future,
      );
      expect(targets.map((t) => t.playlistId), ['PL_real']);

      final notifier = container.read(ytmLibraryActionsProvider.notifier);
      expect(
        await notifier.addVideosToPlaylist('LM', ['abc12345678']),
        isFalse,
      );
      expect(await notifier.deletePlaylist('VLLM'), isFalse);
      expect(await notifier.renamePlaylist('SE', 'Nope'), isFalse);
      expect(
        await notifier.removeVideoByIdFromPlaylist('WL', 'abc12345678'),
        isFalse,
      );
      expect(repo.calls, ['targets:dQw4w9WgXcQ']);
    },
  );

  test('addVideosToPlaylist recovers when STATUS_FAILED occurs for a video already in the playlist', () async {
    final repo = _FakeMusicRepository()
      ..addError = Exception('browse/edit_playlist failed: STATUS_FAILED')
      ..playlistVideos = [
        VideoDetailed(
          type: 'VIDEO',
          videoId: 'abc12345678',
          name: 'Already There',
          artists: const [],
          thumbnails: const [],
          setVideoId: 'SET_1',
        ),
      ];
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
    expect(await notifier.addVideosToPlaylist('PL_1', ['abc12345678']), isTrue);

    // Genuine STATUS_FAILED when track is NOT in playlist still returns false.
    expect(
      await notifier.addVideosToPlaylist('PL_1', ['other999999']),
      isFalse,
    );
  });

  test(
    'removeVideoByIdFromPlaylist looks up setVideoId and removes track',
    () async {
      final repo = _FakeMusicRepository()
        ..playlistVideos = [
          VideoDetailed(
            type: 'VIDEO',
            videoId: 'abc12345678',
            name: 'Song',
            artists: const [],
            thumbnails: const [],
            setVideoId: 'SET_42',
          ),
        ];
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
      expect(
        await notifier.removeVideoByIdFromPlaylist('VLPL_1', 'abc12345678'),
        isTrue,
      );
      expect(repo.calls, ['videos:PL_1', 'remove:PL_1:SET_42:abc12345678']);
    },
  );

  test('createPlaylist keeps Playlists filter active and inserts created playlist immediately', () async {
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

    // Mount feed and switch to Playlists chip.
    container.read(ytmLibraryFeedProvider);
    await Future<void>.delayed(Duration.zero);
    await container
        .read(ytmLibraryFeedProvider.notifier)
        .selectChip(
          LibraryFilterChip(
            title: 'Playlists',
            browseId: feMusicLikedPlaylists,
            isSelected: false,
          ),
        );

    final createdId = await container
        .read(ytmLibraryActionsProvider.notifier)
        .createPlaylist('New Roadtrip');
    await Future<void>.delayed(Duration.zero);

    expect(createdId, 'PL_new_123');
    final feed = container.read(ytmLibraryFeedProvider);
    expect(feed.selectedBrowseId, feMusicLikedPlaylists);
    expect(
      feed.items.whereType<PlaylistDetailed>().map((p) => p.playlistId),
      contains('PL_new_123'),
    );
  });

  test('mutations do not instantiate or fetch ytmLibraryFeedProvider when tab was never opened', () async {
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

    expect(
      await container
          .read(ytmLibraryActionsProvider.notifier)
          .rateSong('dQw4w9WgXcQ', LikeStatus.like),
      isTrue,
    );
    await Future<void>.delayed(Duration.zero);

    expect(container.read(ytmLibraryFeedProvider.exists), isFalse);
    expect(repo.calls, ['rateSong:dQw4w9WgXcQ:like']);
  });

  test(
    'editPlaylist updates metadata and guards empty, offline, and system ids',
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
      expect(await notifier.editPlaylist('PL_1'), isFalse);
      expect(await notifier.editPlaylist('LM', title: 'Nope'), isFalse);
      expect(await notifier.editPlaylist('PL_1', title: '   '), isFalse);

      expect(
        await notifier.editPlaylist(
          'VLPL_1',
          title: '  New Name  ',
          description: 'New Desc',
          privacy: PlaylistPrivacy.unlisted,
        ),
        isTrue,
      );
      expect(repo.calls, ['edit:PL_1:New Name:New Desc:UNLISTED']);
    },
  );

  test(
    'movePlaylistVideo normalizes ids and guards system playlists',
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
      expect(await notifier.movePlaylistVideo('LM', setVideoId: 'S1'), isFalse);
      expect(
        await notifier.movePlaylistVideo('PL_1', setVideoId: ' '),
        isFalse,
      );

      expect(
        await notifier.movePlaylistVideo(
          'VLPL_1',
          setVideoId: 'SET_2',
          beforeSetVideoId: 'SET_1',
        ),
        isTrue,
      );
      expect(
        await notifier.movePlaylistVideo('PL_1', setVideoId: 'SET_2'),
        isTrue,
      );
      expect(repo.calls, ['move:PL_1:SET_2:SET_1', 'move:PL_1:SET_2:null']);
    },
  );

  test('removeHistoryItem calls repo and removes item from feed', () async {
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
    expect(await notifier.removeHistoryItem('  '), isFalse);
    expect(await notifier.removeHistoryItem('  tok_abc  '), isTrue);
    expect(repo.calls, ['removeHistory:tok_abc']);
  });
}

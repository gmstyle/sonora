import 'package:audio_service/audio_service.dart';
import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sonora/core/constants/app_constants.dart';
import 'package:sonora/domain/repositories/music_repository.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/presentation/features/player/mini_player_content.dart';
import 'package:sonora/presentation/features/player/player_sheet.dart';
import 'package:sonora/presentation/features/player/player_sheet_mobile.dart';
import 'package:sonora/presentation/features/player/widgets/animated_play_pause_icon.dart';
import 'package:sonora/presentation/providers/cast_provider.dart';
import 'package:sonora/presentation/providers/connectivity_provider.dart';
import 'package:sonora/presentation/providers/library_notifier.dart';
import 'package:sonora/presentation/providers/music_repository_provider.dart';
import 'package:sonora/presentation/providers/player_provider.dart';
import 'package:sonora/presentation/providers/settings_provider.dart';
import 'package:sonora/presentation/providers/youtube_account_provider.dart';

PlayerState _seed = const PlayerState();

class _FakePlayer extends PlayerNotifier {
  @override
  PlayerState build() => _seed;
}

class _FakeCast extends CastNotifier {
  @override
  Future<CastState> build() async => CastState();
}

class _FakeYoutubeAccount extends YoutubeAccountNotifier {
  _FakeYoutubeAccount(this.initialSignedIn);

  final bool initialSignedIn;

  @override
  YoutubeAccountState build() => YoutubeAccountState(signedIn: initialSignedIn);
}

class _FakeRepo extends Fake implements MusicRepository {
  final List<String> rateCalls = [];
  LikeStatus? initialLikeStatus;

  @override
  Future<SongFull> getSong(String videoId) async => SongFull(
    type: 'SONG',
    videoId: videoId,
    name: 'Above Water',
    artists: [ArtistBasic(name: 'Jah Lil', artistId: 'art1')],
    duration: 210,
    thumbnails: const [],
    formats: const [],
    adaptiveFormats: const [],
    likeStatus: initialLikeStatus,
  );

  @override
  Future<void> rateSong(String videoId, LikeStatus status) async {
    rateCalls.add('$videoId:${status.name}');
  }
}

void main() {
  final song = MediaItem(id: 'vid1', title: 'Above Water', artist: 'Jah Lil');
  final playing = PlayerState(
    currentSong: song,
    isPlaying: true,
    position: const Duration(minutes: 2, seconds: 32),
    duration: const Duration(minutes: 3, seconds: 30),
  );

  setUp(() {
    _seed = playing;
    SharedPreferences.setMockInitialValues({
      kUseVinylStyleKey: false,
      kReduceEffectsKey: true,
    });
  });

  Future<void> pumpShelf(
    WidgetTester tester, {
    required Size size,
    MediaItem? item,
    bool signedIn = false,
    _FakeRepo? repo,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final current = item ?? song;
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(size: size),
        child: ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            playerStateProvider.overrideWith(_FakePlayer.new),
            likedSongProvider.overrideWith((ref, id) => Stream.value(null)),
            likedEpisodeProvider.overrideWith((ref, id) => Stream.value(null)),
            castStateProvider.overrideWith(_FakeCast.new),
            isOfflineProvider.overrideWithValue(false),
            youtubeAccountProvider.overrideWith(
              () => _FakeYoutubeAccount(signedIn),
            ),
            if (repo != null) musicRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: MediaQuery(
              data: MediaQueryData(size: size),
              child: Scaffold(
                body: SizedBox(
                  width: size.width,
                  height: kMiniPlayerShelfHeight,
                  child: MiniPlayerContent(
                    currentSong: current,
                    playerState: playing,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('wide shelf shows artwork, title, and transport', (tester) async {
    await pumpShelf(tester, size: const Size(1400, 900));
    expect(find.text('Above Water'), findsOneWidget);
    expect(find.text('Jah Lil'), findsOneWidget);
    expect(find.byIcon(LucideIcons.music), findsOneWidget);
    expect(find.byType(AnimatedPlayPauseIcon), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shelf like sits against the title', (tester) async {
    await pumpShelf(
      tester,
      size: const Size(1400, 900),
      item: MediaItem(
        id: 'vid1',
        title: 'Above Water',
        artist: 'Jah Lil',
        album: 'A long album name that must not push the heart away',
        extras: const {'artistId': 'art1', 'albumId': 'alb1'},
      ),
    );
    final title = tester.getRect(find.text('Above Water'));
    final like = tester.getRect(find.byIcon(Icons.favorite_border));
    final album = tester.getRect(
      find.text('A long album name that must not push the heart away'),
    );
    expect(like.left, greaterThan(title.right));
    expect(like.left - title.right, lessThan(24));
    expect((like.center.dy - title.center.dy).abs(), lessThan(12));
    expect(album.right, greaterThan(like.right));
    expect(tester.takeException(), isNull);
  });

  testWidgets('tablet shelf shows artwork and title', (tester) async {
    await pumpShelf(tester, size: const Size(800, 600));
    expect(find.text('Above Water'), findsOneWidget);
    expect(find.byIcon(LucideIcons.music), findsOneWidget);
    expect(find.byIcon(LucideIcons.maximize2), findsOneWidget);
    expect(find.byType(AnimatedPlayPauseIcon), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shelf does not overflow on a wide or tablet width', (
    tester,
  ) async {
    await pumpShelf(tester, size: const Size(1280, 800));
    expect(tester.takeException(), isNull);
    await pumpShelf(tester, size: const Size(640, 800));
    expect(tester.takeException(), isNull);
  });

  testWidgets('artist and album labels navigate to catalog', (tester) async {
    final albumSong = MediaItem(
      id: 'vid1',
      title: 'Above Water',
      artist: 'Jah Lil',
      album: 'Night Bloom',
      extras: const {'videoId': 'vid1', 'artistId': 'art1', 'albumId': 'alb1'},
    );
    final prefs = await SharedPreferences.getInstance();
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: SizedBox(
              width: 1200,
              height: kMiniPlayerShelfHeight,
              child: MiniPlayerContent(
                currentSong: albumSong,
                playerState: playing,
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/artist/:id',
          builder: (_, state) => Text('artist ${state.pathParameters['id']}'),
        ),
        GoRoute(
          path: '/album/:id',
          builder: (_, state) => Text('album ${state.pathParameters['id']}'),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(1400, 900)),
        child: ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            playerStateProvider.overrideWith(_FakePlayer.new),
            likedSongProvider.overrideWith((ref, id) => Stream.value(null)),
            likedEpisodeProvider.overrideWith((ref, id) => Stream.value(null)),
            castStateProvider.overrideWith(_FakeCast.new),
          ],
          child: MaterialApp.router(
            locale: const Locale('en'),
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Night Bloom'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('mini-artist-link')));
    await tester.pumpAndSettle();
    expect(find.text('artist art1'), findsOneWidget);

    router.go('/');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mini-album-link')));
    await tester.pumpAndSettle();
    expect(find.text('album alb1'), findsOneWidget);
  });

  testWidgets('episode artist label opens the podcast', (tester) async {
    final episode = MediaItem(
      id: 'ep1',
      title: 'Episode 12',
      artist: 'Cool Podcast',
      extras: const {
        'contentType': 'episode',
        'podcastBrowseId': 'MPSP123',
        'publishDate': '2024-03-01',
      },
    );
    final prefs = await SharedPreferences.getInstance();
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: SizedBox(
              width: 1200,
              height: kMiniPlayerShelfHeight,
              child: MiniPlayerContent(
                currentSong: episode,
                playerState: playing,
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/podcast/:id',
          builder: (_, state) => Text('podcast ${state.pathParameters['id']}'),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(1400, 900)),
        child: ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            playerStateProvider.overrideWith(_FakePlayer.new),
            likedSongProvider.overrideWith((ref, id) => Stream.value(null)),
            likedEpisodeProvider.overrideWith((ref, id) => Stream.value(null)),
            castStateProvider.overrideWith(_FakeCast.new),
          ],
          child: MaterialApp.router(
            locale: const Locale('en'),
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('mini-artist-link')));
    await tester.pumpAndSettle();
    expect(find.text('podcast MPSP123'), findsOneWidget);
  });

  testWidgets('idle shelf occupies no space', (tester) async {
    _seed = const PlayerState();
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          playerStateProvider.overrideWith(_FakePlayer.new),
        ],
        child: const MaterialApp(home: Scaffold(body: PlayerSheet())),
      ),
    );
    await tester.pump();
    expect(tester.getSize(find.byType(PlayerSheet)).height, 0);
  });

  testWidgets('active shelf is the full mini-player height', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(1400, 900)),
        child: ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            playerStateProvider.overrideWith(_FakePlayer.new),
            likedSongProvider.overrideWith((ref, id) => Stream.value(null)),
            likedEpisodeProvider.overrideWith((ref, id) => Stream.value(null)),
            castStateProvider.overrideWith(_FakeCast.new),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: PlayerSheet()),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(
      tester.getSize(find.byType(PlayerSheet)).height,
      kMiniPlayerShelfHeight,
    );
    expect(find.byIcon(LucideIcons.music), findsOneWidget);
  });

  testWidgets('mobile mini player keeps artwork and play', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          playerStateProvider.overrideWith(_FakePlayer.new),
          likedSongProvider.overrideWith((ref, id) => Stream.value(null)),
          likedEpisodeProvider.overrideWith((ref, id) => Stream.value(null)),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: PlayerSheetMobile()),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Above Water'), findsOneWidget);
    expect(find.byType(AnimatedPlayPauseIcon), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    expect(find.byIcon(LucideIcons.skipForward), findsNothing);
    expect(tester.getSize(find.byType(PlayerSheetMobile)).height, 60);
  });

  testWidgets('landscape phone keeps the floating card, not the shelf', (
    tester,
  ) async {
    final albumSong = MediaItem(
      id: 'vid1',
      title: 'Above Water',
      artist: 'Jah Lil',
      album: 'Night Bloom',
      extras: const {'videoId': 'vid1', 'artistId': 'art1', 'albumId': 'alb1'},
    );
    await pumpShelf(tester, size: const Size(780, 360), item: albumSong);
    expect(find.byKey(const ValueKey('mini-artist-link')), findsNothing);
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    expect(find.byIcon(LucideIcons.skipForward), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('signed-out shelf and mobile mini player hide YTM like button', (
    tester,
  ) async {
    await pumpShelf(tester, size: const Size(1400, 900), signedIn: false);
    expect(find.byKey(const Key('player-ytm-like-button')), findsNothing);

    await pumpShelf(tester, size: const Size(360, 640), signedIn: false);
    expect(find.byKey(const Key('player-ytm-like-button')), findsNothing);
  });

  testWidgets(
    'signed-in wide and tablet shelves show YTM like left of local heart and call rateSong',
    (tester) async {
      final repo = _FakeRepo();
      final richSong = MediaItem(
        id: 'vid1',
        title: 'Above Water with a Very Long Title That Should Ellipsize',
        artist: 'Jah Lil',
        album: 'A long album name that must not push the heart away',
        extras: const {
          'artistId': 'art1',
          'albumId': 'alb1',
          'isExplicit': true,
          'isVideo': true,
        },
      );

      await pumpShelf(
        tester,
        size: const Size(1400, 900),
        item: richSong,
        signedIn: true,
        repo: repo,
      );
      await tester.pumpAndSettle();

      final ytmFinder = find.byKey(const Key('player-ytm-like-button'));
      final heartFinder = find.byIcon(Icons.favorite_border);
      expect(ytmFinder, findsOneWidget);
      expect(heartFinder, findsOneWidget);

      final titleRect = tester.getRect(
        find.text('Above Water with a Very Long Title That Should Ellipsize'),
      );
      final ytmRect = tester.getRect(ytmFinder);
      final heartRect = tester.getRect(heartFinder);
      expect(ytmRect.left, greaterThan(titleRect.right));
      expect(ytmRect.left, lessThan(heartRect.left));
      expect((ytmRect.center.dy - titleRect.center.dy).abs(), lessThan(12));
      expect(tester.takeException(), isNull);

      await tester.tap(ytmFinder);
      await tester.pumpAndSettle();
      expect(repo.rateCalls, contains('vid1:like'));

      await pumpShelf(
        tester,
        size: const Size(640, 800),
        item: richSong,
        signedIn: true,
        repo: repo,
      );
      await tester.pumpAndSettle();
      expect(ytmFinder, findsOneWidget);
      expect(heartFinder, findsOneWidget);
      expect(
        tester.getRect(ytmFinder).left,
        lessThan(tester.getRect(heartFinder).left),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'signed-in mobile mini player shows YTM like left of local heart without overflow and calls rateSong',
    (tester) async {
      final repo = _FakeRepo();
      final richSong = MediaItem(
        id: 'vid1',
        title: 'Above Water with a Very Long Mobile Title',
        artist: 'Jah Lil featuring Another Long Artist Name',
        extras: const {'isExplicit': true, 'isVideo': true},
      );
      _seed = PlayerState(
        currentSong: richSong,
        isPlaying: true,
        position: const Duration(seconds: 30),
        duration: const Duration(minutes: 3),
      );
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(360, 640)),
          child: ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              playerStateProvider.overrideWith(_FakePlayer.new),
              likedSongProvider.overrideWith((ref, id) => Stream.value(null)),
              likedEpisodeProvider.overrideWith(
                (ref, id) => Stream.value(null),
              ),
              isOfflineProvider.overrideWithValue(false),
              youtubeAccountProvider.overrideWith(
                () => _FakeYoutubeAccount(true),
              ),
              musicRepositoryProvider.overrideWithValue(repo),
            ],
            child: const MaterialApp(
              locale: Locale('en'),
              localizationsDelegates: [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(body: PlayerSheetMobile()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final ytmFinder = find.byKey(const Key('player-ytm-like-button'));
      final heartFinder = find.byIcon(Icons.favorite_border);
      expect(ytmFinder, findsOneWidget);
      expect(heartFinder, findsOneWidget);
      expect(tester.getSize(find.byType(PlayerSheetMobile)).height, 60);
      expect(
        tester.getRect(ytmFinder).left,
        lessThan(tester.getRect(heartFinder).left),
      );
      expect(tester.takeException(), isNull);

      await tester.tap(ytmFinder);
      await tester.pumpAndSettle();
      expect(repo.rateCalls, contains('vid1:like'));
    },
  );

  testWidgets(
    'signed-in shelf and mobile mini player hide YTM like button for episodes',
    (tester) async {
      final repo = _FakeRepo();
      final episode = MediaItem(
        id: 'ep1',
        title: 'Episode 12',
        artist: 'Cool Podcast',
        extras: const {'contentType': 'episode', 'podcastBrowseId': 'MPSP123'},
      );
      _seed = PlayerState(
        currentSong: episode,
        isPlaying: true,
        position: const Duration(seconds: 30),
        duration: const Duration(minutes: 30),
      );

      await pumpShelf(
        tester,
        size: const Size(1400, 900),
        item: episode,
        signedIn: true,
        repo: repo,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('player-ytm-like-button')), findsNothing);

      await pumpShelf(
        tester,
        size: const Size(360, 640),
        item: episode,
        signedIn: true,
        repo: repo,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('player-ytm-like-button')), findsNothing);
    },
  );
}

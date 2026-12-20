import 'package:audio_service/audio_service.dart';
import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sonora/core/theme/player_colors.dart';
import 'package:sonora/domain/models/ask_capabilities.dart';
import 'package:sonora/domain/models/ask_chat_models.dart';
import 'package:sonora/domain/repositories/music_repository.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/presentation/features/player/layouts/mobile_player_layout.dart';
import 'package:sonora/presentation/features/player/layouts/wide_player_layout.dart';
import 'package:sonora/presentation/features/player/widgets/cast_button.dart';
import 'package:sonora/presentation/features/player/widgets/player_shared_widgets.dart';
import 'package:sonora/presentation/features/player/widgets/top_bar.dart';
import 'package:sonora/presentation/providers/android_tv_provider.dart';
import 'package:sonora/presentation/providers/ask_llm_provider.dart';
import 'package:sonora/presentation/providers/cast_provider.dart';
import 'package:sonora/presentation/providers/connectivity_provider.dart';
import 'package:sonora/presentation/providers/download_provider.dart';
import 'package:sonora/presentation/providers/equalizer_provider.dart';
import 'package:sonora/presentation/providers/library_notifier.dart';
import 'package:sonora/presentation/providers/music_repository_provider.dart';
import 'package:sonora/presentation/providers/player_provider.dart';
import 'package:sonora/presentation/providers/settings_provider.dart';
import 'package:sonora/presentation/providers/song_credits_provider.dart';
import 'package:sonora/presentation/providers/youtube_account_provider.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/action_tiles.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/episode_context_menu.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/now_playing_context_menu.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/song_full_provider.dart';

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
  @override
  YoutubeAccountState build() => const YoutubeAccountState(signedIn: true);
}

class _FakeEqualizer extends EqualizerNotifier {
  _FakeEqualizer(this._enabled);
  final bool _enabled;

  @override
  EqualizerState build() => EqualizerState(
    enabled: _enabled,
    gains: const [0, 0, 0, 0, 0],
    preset: 'flat',
  );
}

class _IdleLibraryNotifier extends LibraryNotifier {
  @override
  void build() {}

  @override
  Future<void> updateLikedSongMetadata(
    String videoId, {
    String? artistId,
    String? albumId,
    String? artistsJson,
  }) async {}
}

class _FakeRepo extends Fake implements MusicRepository {}

void main() {
  final song = MediaItem(
    id: 'vid11111111',
    title: 'Instant Crush',
    artist: 'Daft Punk',
  );

  setUp(() {
    _seed = PlayerState(
      currentSong: song,
      isPlaying: true,
      position: const Duration(minutes: 1),
      duration: const Duration(minutes: 3),
    );
    SharedPreferences.setMockInitialValues({kReduceEffectsKey: true});
  });

  testWidgets(
    'MobilePlayerLayout A1 shows Cast & badge in TopBar and clean MobilePlayerViewBar at bottom',
    (tester) async {
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          playerStateProvider.overrideWith(_FakePlayer.new),
          castStateProvider.overrideWith(_FakeCast.new),
          equalizerNotifierProvider.overrideWith(() => _FakeEqualizer(true)),
          youtubeAccountProvider.overrideWith(_FakeYoutubeAccount.new),
          likedSongProvider.overrideWith((_, _) => Stream.value(null)),
          likedEpisodeProvider.overrideWith((_, _) => Stream.value(null)),
          askCapabilitiesProvider.overrideWith(
            (_) async => const AskCapabilities(
              backend: AskBackendMode.unconfigured,
              isOffline: false,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: ThemeData(extensions: [PlayerColors.standard()]),
            home: MediaQuery(
              data: const MediaQueryData(size: Size(360, 800)),
              child: Scaffold(
                body: Consumer(
                  builder: (context, ref, _) => MobilePlayerLayout(
                    artworkKey: GlobalKey(),
                    currentSong: song,
                    videoId: song.id,
                    artUrl: null,
                    albumName: 'Random Access Memories',
                    playerState: _seed,
                    playerNotifier: ref.read(playerStateProvider.notifier),
                    availHeight: 800,
                    availWidth: 360,
                    bottomInset: 0,
                    activeView: ref.watch(playerSubViewProvider),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Cast and active utility badge live in TopBar.
      final topBar = find.byType(TopBar);
      expect(
        find.descendant(of: topBar, matching: find.byType(CastButton)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: topBar, matching: find.byType(Badge)),
        findsOneWidget,
      );

      // Clean segmented view bar at the bottom without EQ/Timer/Share/YTM playlist.
      final viewBar = find.byType(MobilePlayerViewBar);
      expect(viewBar, findsOneWidget);
      expect(
        find.descendant(of: viewBar, matching: find.text('Lyrics')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: viewBar, matching: find.text('Queue')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: viewBar, matching: find.text('Related')),
        findsOneWidget,
      );
      expect(find.byIcon(LucideIcons.sliders), findsNothing);
      expect(find.byIcon(LucideIcons.timer), findsNothing);
      expect(find.byIcon(LucideIcons.share2), findsNothing);
      expect(find.byIcon(LucideIcons.listPlus), findsNothing);

      // Tapping Lyrics switches playerSubViewProvider.
      await tester.tap(find.text('Lyrics'));
      await tester.pump();
      expect(container.read(playerSubViewProvider), PlayerSubView.lyrics);
    },
  );

  testWidgets(
    'WidePlayerBottomBar keeps only 4 compact actions on Tablet and omits redundant YTM playlist on Wide',
    (tester) async {
      final prefs = await SharedPreferences.getInstance();

      Future<void> pumpBar({required bool compactActions}) async {
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              playerStateProvider.overrideWith(_FakePlayer.new),
              castStateProvider.overrideWith(_FakeCast.new),
              equalizerNotifierProvider.overrideWith(
                () => _FakeEqualizer(false),
              ),
              youtubeAccountProvider.overrideWith(_FakeYoutubeAccount.new),
              likedSongProvider.overrideWith((_, _) => Stream.value(null)),
              askCapabilitiesProvider.overrideWith(
                (_) async => const AskCapabilities(
                  backend: AskBackendMode.unconfigured,
                  isOffline: false,
                ),
              ),
            ],
            child: MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: ThemeData(extensions: [PlayerColors.standard()]),
              home: Scaffold(
                body: Consumer(
                  builder: (context, ref, _) => WidePlayerBottomBar(
                    currentSong: song,
                    videoId: song.id,
                    artUrl: null,
                    playerState: _seed,
                    playerNotifier: ref.read(playerStateProvider.notifier),
                    hasSleepTimer: false,
                    activeView: PlayerSubView.none,
                    compactActions: compactActions,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      // Tablet (compactActions: true): Lyrics, Queue, Cast only.
      await pumpBar(compactActions: true);
      expect(find.byIcon(LucideIcons.listPlus), findsNothing);
      expect(find.byIcon(LucideIcons.micVocal), findsOneWidget);
      expect(find.byIcon(LucideIcons.listMusic), findsOneWidget);
      expect(find.byType(CastButton), findsOneWidget);
      expect(find.byIcon(LucideIcons.share2), findsNothing);
      expect(find.byIcon(LucideIcons.sliders), findsNothing);
      expect(find.byIcon(LucideIcons.timer), findsNothing);

      // Wide (compactActions: false): keeps Share, Cast, Lyrics, Queue, EQ, Timer.
      await pumpBar(compactActions: false);
      expect(find.byIcon(LucideIcons.listPlus), findsNothing);
      expect(find.byIcon(LucideIcons.share2), findsOneWidget);
      expect(find.byType(CastButton), findsOneWidget);
      expect(find.byIcon(LucideIcons.micVocal), findsOneWidget);
      expect(find.byIcon(LucideIcons.listMusic), findsOneWidget);
      expect(find.byIcon(LucideIcons.sliders), findsOneWidget);
      expect(find.byIcon(LucideIcons.timer), findsOneWidget);
    },
  );

  testWidgets(
    'NowPlayingContextMenuSheet includes Equalizer, Timer, and Share quick tool pills',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            musicRepositoryProvider.overrideWithValue(_FakeRepo()),
            youtubeAccountProvider.overrideWith(_FakeYoutubeAccount.new),
            playerStateProvider.overrideWith(_FakePlayer.new),
            equalizerNotifierProvider.overrideWith(() => _FakeEqualizer(true)),
            libraryNotifierProvider.overrideWith(_IdleLibraryNotifier.new),
            isOfflineProvider.overrideWithValue(false),
            isAndroidTvProvider.overrideWithValue(false),
            downloadedIdsProvider.overrideWithValue(const <String>{}),
            likedSongProvider.overrideWith((_, _) => Stream.value(null)),
            songFullProvider('vid11111111').overrideWith(
              (_) async => SongFull(
                type: 'SONG',
                videoId: 'vid11111111',
                name: 'Instant Crush',
                artists: [ArtistBasic(name: 'Daft Punk')],
                duration: 200,
                thumbnails: const [],
                formats: const [],
                adaptiveFormats: const [],
              ),
            ),
            songCreditsProvider('vid11111111').overrideWith((_) async => null),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: NowPlayingContextMenuSheet(
                videoId: 'vid11111111',
                title: 'Instant Crush',
                artist: 'Daft Punk',
                onGoToArtist: (_) {},
                onGoToAlbum: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ContextQuickActionRow), findsNWidgets(2));
      expect(find.text('Equalizer'), findsOneWidget);
      expect(find.text('Timer'), findsOneWidget);
      expect(find.text('Share'), findsOneWidget);
      expect(find.text('Radio'), findsOneWidget);
      expect(find.text('Download'), findsOneWidget);
    },
  );

  testWidgets(
    'EpisodeContextMenuSheet with showPlayerTools avoids duplicate Share, hides Play Now, and marks Timer active for end-of-track sleep',
    (tester) async {
      _seed = PlayerState(
        currentSong: MediaItem(
          id: 'ep111111111',
          title: 'Deep Dive Ep 1',
          artist: 'Tech Cast',
          extras: const {'contentType': 'episode', 'podcastBrowseId': 'MPSP1'},
        ),
        isPlaying: true,
        sleepUntilEndOfTrack: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            playerStateProvider.overrideWith(_FakePlayer.new),
            equalizerNotifierProvider.overrideWith(() => _FakeEqualizer(false)),
            isAndroidTvProvider.overrideWithValue(false),
            likedEpisodeProvider.overrideWith((_, _) => Stream.value(null)),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: EpisodeContextMenuSheet(
                videoId: 'ep111111111',
                name: 'Deep Dive Ep 1',
                podcastName: 'Tech Cast',
                podcastBrowseId: 'MPSP1',
                showPlayerTools: true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Equalizer'), findsOneWidget);
      expect(find.text('Timer'), findsOneWidget);
      expect(find.text('Share'), findsOneWidget);
      expect(find.text('Play Now'), findsNothing);
      final timerTooltip = find.byTooltip('Sleep timer active');
      expect(timerTooltip, findsOneWidget);
    },
  );

  testWidgets(
    'TopBar utility badge lights up for sleepUntilEndOfTrack even when EQ is off',
    (tester) async {
      _seed = PlayerState(
        currentSong: song,
        isPlaying: true,
        sleepUntilEndOfTrack: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            playerStateProvider.overrideWith(_FakePlayer.new),
            equalizerNotifierProvider.overrideWith(() => _FakeEqualizer(false)),
            castStateProvider.overrideWith(_FakeCast.new),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: ThemeData(extensions: [PlayerColors.standard()]),
            home: Scaffold(
              body: TopBar(
                currentSong: song,
                albumName: 'Random Access Memories',
                showUtilityBadge: true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Badge), findsOneWidget);
    },
  );

  testWidgets(
    'MobilePlayerLayout landscape switches 4-tab view bar to icon-only with tooltips and no overflow',
    (tester) async {
      final prefs = await SharedPreferences.getInstance();
      await tester.binding.setSurfaceSize(const Size(720, 360));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            playerStateProvider.overrideWith(_FakePlayer.new),
            castStateProvider.overrideWith(_FakeCast.new),
            equalizerNotifierProvider.overrideWith(() => _FakeEqualizer(false)),
            youtubeAccountProvider.overrideWith(_FakeYoutubeAccount.new),
            likedSongProvider.overrideWith((_, _) => Stream.value(null)),
            likedEpisodeProvider.overrideWith((_, _) => Stream.value(null)),
            isOfflineProvider.overrideWithValue(false),
            askCapabilitiesProvider.overrideWith(
              (_) async => const AskCapabilities(
                backend: AskBackendMode.byok,
                isOffline: false,
              ),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: ThemeData(extensions: [PlayerColors.standard()]),
            home: MediaQuery(
              data: const MediaQueryData(size: Size(720, 360)),
              child: Scaffold(
                body: Consumer(
                  builder: (context, ref, _) => MobilePlayerLayout(
                    artworkKey: GlobalKey(),
                    currentSong: song,
                    videoId: song.id,
                    artUrl: null,
                    albumName: 'Random Access Memories',
                    playerState: _seed,
                    playerNotifier: ref.read(playerStateProvider.notifier),
                    availHeight: 360,
                    availWidth: 720,
                    bottomInset: 0,
                    activeView: ref.watch(playerSubViewProvider),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final viewBar = find.byType(MobilePlayerViewBar);
      expect(viewBar, findsOneWidget);
      expect(
        find.descendant(of: viewBar, matching: find.byType(Text)),
        findsNothing,
      );
      expect(
        find.descendant(of: viewBar, matching: find.byTooltip('Lyrics')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: viewBar, matching: find.byTooltip('Queue')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: viewBar, matching: find.byTooltip('Related')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: viewBar, matching: find.byTooltip('Curiosities')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'MobilePlayerViewBar hides Ask and disables Related when offline',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          playerStateProvider.overrideWith(_FakePlayer.new),
          isOfflineProvider.overrideWithValue(true),
          askCapabilitiesProvider.overrideWith(
            (_) async => const AskCapabilities(
              backend: AskBackendMode.byok,
              isOffline: true,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: ThemeData(extensions: [PlayerColors.standard()]),
            home: const Scaffold(
              body: SizedBox(
                width: 360,
                child: MobilePlayerViewBar(activeView: PlayerSubView.none),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ask'), findsNothing);
      expect(find.text('Related'), findsOneWidget);
      await tester.tap(find.text('Related'));
      await tester.pump();
      expect(container.read(playerSubViewProvider), PlayerSubView.none);
    },
  );
}

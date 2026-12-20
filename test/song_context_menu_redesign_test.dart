import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonora/domain/repositories/music_repository.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/presentation/providers/android_tv_provider.dart';
import 'package:sonora/presentation/providers/connectivity_provider.dart';
import 'package:sonora/presentation/providers/download_provider.dart';
import 'package:sonora/presentation/providers/equalizer_provider.dart';
import 'package:sonora/presentation/providers/library_notifier.dart';
import 'package:sonora/presentation/providers/music_repository_provider.dart';
import 'package:sonora/presentation/providers/player_provider.dart';
import 'package:sonora/presentation/providers/song_credits_provider.dart';
import 'package:sonora/presentation/providers/youtube_account_provider.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/action_tiles.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/now_playing_context_menu.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/song_context_menu.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/song_full_provider.dart';

class _FakeYoutubeAccount extends YoutubeAccountNotifier {
  _FakeYoutubeAccount(this.initialSignedIn);

  final bool initialSignedIn;

  @override
  YoutubeAccountState build() => YoutubeAccountState(signedIn: initialSignedIn);
}

class _FakePlayer extends PlayerNotifier {
  @override
  PlayerState build() => const PlayerState();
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

class _FakeEqualizer extends EqualizerNotifier {
  @override
  EqualizerState build() => const EqualizerState(
    enabled: false,
    gains: [0, 0, 0, 0, 0],
    preset: 'flat',
  );
}

Future<void> _pumpMenu(
  WidgetTester tester, {
  required Widget child,
  bool signedIn = true,
  bool isOffline = false,
  bool isTv = false,
  Size size = const Size(420, 900),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        musicRepositoryProvider.overrideWithValue(_FakeRepo()),
        youtubeAccountProvider.overrideWith(
          () => _FakeYoutubeAccount(signedIn),
        ),
        playerStateProvider.overrideWith(_FakePlayer.new),
        equalizerNotifierProvider.overrideWith(_FakeEqualizer.new),
        libraryNotifierProvider.overrideWith(_IdleLibraryNotifier.new),
        isOfflineProvider.overrideWithValue(isOffline),
        isAndroidTvProvider.overrideWithValue(isTv),
        downloadedIdsProvider.overrideWithValue(const <String>{}),
        likedSongProvider.overrideWith((_, _) => Stream.value(null)),
        songFullProvider('vid11111111').overrideWith(
          (_) => Future.value(
            SongFull(
              type: 'SONG',
              videoId: 'vid11111111',
              name: 'Instant Crush',
              artists: [ArtistBasic(name: 'Daft Punk', artistId: 'UC_dp')],
              duration: 337,
              thumbnails: const [],
              formats: const [],
              adaptiveFormats: const [],
            ),
          ),
        ),
        songCreditsProvider('vid11111111')
            .overrideWith((_) => Future.value(null)),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Mobile SongContextMenuSheet renders header actions, 4 quick pills, compact YTM card, and destructive bottom group',
    (tester) async {
      await _pumpMenu(
        tester,
        child: SongContextMenuSheet(
          videoId: 'vid11111111',
          title: 'Instant Crush',
          artist: 'Daft Punk',
          artistId: 'UC_dp',
          albumId: 'MPREb_1',
          ytmPlaylistId: 'PL_mine',
          ytmSetVideoId: 'SET_1',
          onRemoveFromHistory: () {},
        ),
      );

      expect(find.byType(ContextHeaderLikeButton), findsOneWidget);
      expect(find.byIcon(LucideIcons.share2), findsOneWidget);
      expect(find.byIcon(LucideIcons.x), findsNothing);

      // 4 touch quick actions
      expect(find.byType(ContextQuickActionRow), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);
      expect(find.text('Queue'), findsOneWidget);
      expect(find.text('Radio'), findsOneWidget);
      expect(find.text('Download'), findsOneWidget);

      // Compact YTM card below quick actions
      expect(find.text('YouTube Music'), findsOneWidget);
      expect(find.text('Like'), findsOneWidget);
      expect(find.text('Playlist'), findsOneWidget);

      // Destructive actions grouped at bottom with error tint
      final removeYtm = find.text('Remove from YT Music playlist');
      final removeHist = find.text('Remove from history');
      expect(removeYtm, findsOneWidget);
      expect(removeHist, findsOneWidget);
      expect(
        tester.getTopLeft(removeYtm).dy,
        greaterThan(tester.getTopLeft(find.text('View song credits')).dy),
      );
      final errorColor = Theme.of(
        tester.element(find.byType(SongContextMenuSheet)),
      ).colorScheme.error;
      final removeTitle = tester.widget<Text>(removeHist);
      expect(removeTitle.style?.color, errorColor);
    },
  );

  testWidgets('Wide SongContextMenuSheet shows close button in header', (
    tester,
  ) async {
    await _pumpMenu(
      tester,
      size: const Size(1280, 900),
      child: const SongContextMenuSheet(
        videoId: 'vid11111111',
        title: 'Instant Crush',
        artist: 'Daft Punk',
      ),
    );

    expect(find.byIcon(LucideIcons.x), findsOneWidget);
    expect(find.byIcon(LucideIcons.share2), findsOneWidget);
  });

  testWidgets(
    'Android TV SongContextMenuSheet uses TV quick row and hides Share, Ask, and header buttons',
    (tester) async {
      await _pumpMenu(
        tester,
        isTv: true,
        size: const Size(960, 540),
        child: const SongContextMenuSheet(
          videoId: 'vid11111111',
          title: 'Instant Crush',
          artist: 'Daft Punk',
          artistId: 'UC_dp',
        ),
      );

      expect(find.byType(ContextHeaderLikeButton), findsNothing);
      expect(find.byIcon(LucideIcons.share2), findsNothing);
      expect(find.text('Ask for similar songs'), findsNothing);

      expect(find.text('Play'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);
      expect(find.text('Queue'), findsOneWidget);
      expect(find.text('Radio'), findsOneWidget);
      expect(find.byType(LikeActionTile), findsOneWidget);
      expect(find.text('Download'), findsOneWidget);
    },
  );

  testWidgets(
    'NowPlayingContextMenuSheet uses 3 quick pills, header Like, and compact YTM card',
    (tester) async {
      await _pumpMenu(
        tester,
        child: NowPlayingContextMenuSheet(
          videoId: 'vid11111111',
          title: 'Instant Crush',
          artist: 'Daft Punk',
          artistId: 'UC_dp',
          albumId: 'MPREb_1',
          onGoToArtist: (_) {},
          onGoToAlbum: (_) {},
        ),
      );

      expect(find.byType(ContextHeaderLikeButton), findsOneWidget);
      expect(find.byType(ContextQuickActionRow), findsNWidgets(2));
      expect(find.text('Equalizer'), findsOneWidget);
      expect(find.text('Timer'), findsOneWidget);
      expect(find.text('Share'), findsOneWidget);
      final quickRow = find.byType(ContextQuickActionRow);
      expect(
        find.descendant(of: quickRow, matching: find.text('Radio')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: quickRow, matching: find.text('Download')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: quickRow, matching: find.text('Playlist')),
        findsOneWidget,
      );
      expect(find.text('YouTube Music'), findsOneWidget);
      expect(find.text('Go to Artist'), findsOneWidget);
      expect(find.text('Go to Album'), findsOneWidget);
      expect(find.text('View song credits'), findsOneWidget);
    },
  );
}

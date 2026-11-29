import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sonora/core/theme/player_colors.dart';
import 'package:sonora/data/services/cast_service.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/presentation/features/player/layouts/wide_player_layout.dart';
import 'package:sonora/presentation/providers/cast_provider.dart';
import 'package:sonora/presentation/providers/connectivity_provider.dart';
import 'package:sonora/presentation/providers/library_notifier.dart';
import 'package:sonora/presentation/providers/player_provider.dart';
import 'package:sonora/presentation/providers/settings_provider.dart';
import 'package:sonora/presentation/providers/youtube_account_provider.dart';
import 'package:sonora/presentation/shared/widgets/detail_affinity_button.dart';
import 'package:sonora/presentation/shared/widgets/explicit_badge.dart';

class _FakePlayer extends PlayerNotifier {
  @override
  PlayerState build() => const PlayerState();
}

class _FakeYoutubeAccount extends YoutubeAccountNotifier {
  @override
  YoutubeAccountState build() => const YoutubeAccountState(signedIn: true);
}

class _FakeCastService extends Fake implements SonoraCastService {}

void main() {
  testWidgets('neighbor cover shows the track title and skips on tap', (
    tester,
  ) async {
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    var tapped = false;
    const title = 'Night Drive';

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PlayerColors.standard()]),
        home: Scaffold(
          body: NeighborTrackCover(
            item: const MediaItem(id: 'v', title: title),
            size: 160,
            semanticsLabel: l10n.previousTrackNamed(title),
            onTap: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text(title), findsOneWidget);
    expect(find.bySemanticsLabel('Previous, Night Drive'), findsOneWidget);

    final text = tester.widget<Text>(find.text(title));
    expect(text.maxLines, 2);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(text.style?.fontWeight, FontWeight.w700);
    expect(text.style?.color, PlayerColors.standard().titlePrimary);
    expect(find.byType(ExplicitBadge), findsNothing);
    expect(tester.widget<Tooltip>(find.byType(Tooltip)).message, title);

    await tester.tap(find.text(title));
    expect(tapped, isTrue);
  });

  testWidgets('the next cover names the upcoming track', (tester) async {
    final l10n = await AppLocalizations.delegate.load(const Locale('it'));

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PlayerColors.standard()]),
        home: Scaffold(
          body: NeighborTrackCover(
            item: const MediaItem(id: 'n', title: 'Alba'),
            size: 160,
            semanticsLabel: l10n.nextTrackNamed('Alba'),
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.text('Alba'), findsOneWidget);
    expect(find.bySemanticsLabel('Successivo, Alba'), findsOneWidget);
  });

  testWidgets('neighbor cover shows the artist and the explicit mark', (
    tester,
  ) async {
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PlayerColors.standard()]),
        home: Scaffold(
          body: NeighborTrackCover(
            item: const MediaItem(
              id: 'v',
              title: 'Night Drive',
              artist: 'Ada',
              extras: {'isExplicit': true},
            ),
            size: 180,
            semanticsLabel: l10n.previousTrackNamed('Night Drive'),
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.textContaining('Night Drive'), findsOneWidget);
    expect(find.text('Ada'), findsOneWidget);
    expect(find.byType(ExplicitBadge), findsOneWidget);
    expect(find.bySemanticsLabel('Previous, Night Drive, Ada'), findsOneWidget);
    expect(
      tester.widget<Tooltip>(find.byType(Tooltip)).message,
      'Night Drive · Ada',
    );

    final artist = tester.widget<Text>(find.text('Ada'));
    expect(artist.maxLines, 1);
    expect(artist.style?.fontWeight, FontWeight.w600);
    expect(artist.style?.color, PlayerColors.standard().titleSecondary);
  });

  testWidgets(
    'neighbor cover uses compact transparent-top lower scrim on wide sizes',
    (tester) async {
      final l10n = await AppLocalizations.delegate.load(const Locale('en'));

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: [PlayerColors.standard()]),
          home: Scaffold(
            body: NeighborTrackCover(
              item: const MediaItem(
                id: 'v',
                title: 'Colours',
                artist: 'Naomi Sharon',
              ),
              size: 320,
              semanticsLabel: l10n.previousTrackNamed('Colours'),
              onTap: () {},
            ),
          ),
        ),
      );

      final scrimPos = tester.widget<Positioned>(
        find.descendant(
          of: find.byType(NeighborTrackCover),
          matching: find.byWidgetPredicate(
            (w) => w is Positioned && w.height != null,
          ),
        ),
      );
      expect(scrimPos.height, closeTo(320 * 0.48, 0.01));

      final scrimBox = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(NeighborTrackCover),
          matching: find.byWidgetPredicate(
            (w) =>
                w is DecoratedBox &&
                w.decoration is BoxDecoration &&
                (w.decoration as BoxDecoration).gradient is LinearGradient,
          ),
        ),
      );
      final gradient =
          (scrimBox.decoration as BoxDecoration).gradient! as LinearGradient;
      expect(gradient.colors, const [Colors.transparent, Color(0xA6000000)]);
    },
  );

  testWidgets(
    'WidePlayerBottomBar hugs YTM and heart controls against left title and artist',
    (tester) async {
      tester.view.physicalSize = const Size(1920, 140);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          isOfflineProvider.overrideWithValue(false),
          castServiceProvider.overrideWithValue(_FakeCastService()),
          youtubeAccountProvider.overrideWith(_FakeYoutubeAccount.new),
          playerStateProvider.overrideWith(_FakePlayer.new),
          likedSongProvider.overrideWith((_, _) => Stream.value(null)),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(playerStateProvider.notifier);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            theme: ThemeData.dark().copyWith(
              extensions: [PlayerColors.standard()],
            ),
            home: Scaffold(
              body: WidePlayerBottomBar(
                currentSong: const MediaItem(
                  id: 'vid1',
                  title: 'Over (Official Video)',
                  artist: 'Lucky Daye',
                ),
                videoId: 'vid1',
                artUrl: null,
                playerState: const PlayerState(),
                playerNotifier: notifier,
                hasSleepTimer: false,
                activeView: PlayerSubView.none,
                compactActions: false,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      final titleRect = tester.getRect(find.text('Over (Official Video)'));
      final ytmPos = tester.getTopLeft(
        find.byKey(const Key('player-ytm-like-button')),
      );
      final heartPos = tester.getTopLeft(
        find.byIcon(DetailAffinityButton.likeIdle),
      );

      expect(ytmPos.dx, greaterThanOrEqualTo(titleRect.right));
      expect(ytmPos.dx - titleRect.right, lessThan(40));
      expect(heartPos.dx - ytmPos.dx, lessThan(80));
    },
  );
}

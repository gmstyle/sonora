import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sonora/data/datasources/local/database.dart';
import 'package:sonora/domain/models/wrapped_narrative.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/presentation/features/library/providers/wrapped_narrative_provider.dart';
import 'package:sonora/presentation/features/stats/stats_screen.dart';
import 'package:sonora/presentation/providers/settings_provider.dart';
import 'package:sonora/presentation/providers/stats_provider.dart';
import 'package:sonora/presentation/shared/widgets/empty_state_widget.dart';

class _FakeStatsNotifier extends StatsNotifier {
  _FakeStatsNotifier(this._state);

  final StatsState _state;

  @override
  StatsState build() => _state;
}

class _FakeWrappedStatsNotifier extends WrappedStatsNotifier {
  _FakeWrappedStatsNotifier(this._state);

  final StatsState _state;

  @override
  StatsState build() => _state;
}

class _FakeNarrativeNotifier extends WrappedNarrativeNotifier {
  _FakeNarrativeNotifier(this._state);

  final WrappedNarrativeState _state;

  @override
  WrappedNarrativeState build() => _state;
}

Future<void> _pumpStats(
  WidgetTester tester, {
  required Size size,
  required StatsState statsState,
  StatsState? wrappedState,
  WrappedNarrativeState narrativeState = const WrappedNarrativeState(),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        statsProvider.overrideWith(() => _FakeStatsNotifier(statsState)),
        wrappedStatsProvider.overrideWith(
          () => _FakeWrappedStatsNotifier(
            wrappedState ?? StatsState(isLoading: false),
          ),
        ),
        wrappedNarrativeProvider.overrideWith(
          () => _FakeNarrativeNotifier(narrativeState),
        ),
      ],
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: StatsScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

StatsState _populatedStats({
  bool isWrappedAvailable = false,
  int? wrappedYear,
}) {
  final now = DateTime(2026, 12, 12);
  return StatsState(
    isLoading: false,
    totalDurationMinutes: 2775,
    topArtists: [
      ArtistStats(name: 'Fred again..', playCount: 48),
      ArtistStats(name: 'Daft Punk', playCount: 34),
    ],
    topSongs: [
      HistoryData(
        id: 1,
        videoId: 'abc12345678',
        title: 'Delilah (pull me out of this)',
        artist: 'Fred again..',
        duration: 250,
        playedAt: now,
        contentType: 'song',
        isExplicit: false,
        isVideo: false,
        playCount: 48,
      ),
      HistoryData(
        id: 2,
        videoId: 'def12345678',
        title: 'Instant Crush',
        artist: 'Daft Punk',
        duration: 337,
        playedAt: now,
        contentType: 'song',
        isExplicit: false,
        isVideo: false,
        playCount: 34,
      ),
    ],
    hourlyDistribution: List<int>.generate(24, (i) => i % 6 + 1),
    weeklyDistribution: const [3, 5, 4, 8, 6, 9, 7],
    isWrappedAvailable: isWrappedAvailable,
    wrappedYear: wrappedYear,
  );
}

void main() {
  testWidgets('StatsScreen shows EmptyStateWidget when there is no history', (
    tester,
  ) async {
    await _pumpStats(
      tester,
      size: const Size(390, 844),
      statsState: StatsState(isLoading: false),
    );

    expect(find.byType(EmptyStateWidget), findsOneWidget);
  });

  for (final entry in const <String, Size>{
    'mobile': Size(390, 844),
    'tablet': Size(900, 700),
    'wide': Size(1400, 900),
  }.entries) {
    testWidgets('StatsScreen renders populated stats cleanly on ${entry.key}', (
      tester,
    ) async {
      await _pumpStats(
        tester,
        size: entry.value,
        statsState: _populatedStats(),
      );

      expect(find.text('2775 minutes'), findsOneWidget);
      expect(find.text('Fred again..'), findsWidgets);
      expect(find.text('Delilah (pull me out of this)'), findsOneWidget);
      expect(find.text('Hourly distribution (24h)'), findsOneWidget);
      expect(find.text('Weekly distribution'), findsOneWidget);
      expect(find.text('Sonora Wrapped 2026'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'StatsScreen shows Wrapped banner and matching AI insight during season',
    (tester) async {
      await _pumpStats(
        tester,
        size: const Size(900, 900),
        statsState: _populatedStats(),
        wrappedState: _populatedStats(
          isWrappedAvailable: true,
          wrappedYear: 2026,
        ),
        narrativeState: const WrappedNarrativeState(
          facts: WrappedFacts(locale: 'en', year: 2026, totalMinutes: 2775),
          narrative: WrappedNarrative(
            title: 'Your loud 2026',
            hook: 'Minutes flew by with music.',
            closing: 'See you next year.',
          ),
        ),
      );

      expect(find.text('Sonora Wrapped 2026'), findsOneWidget);
      expect(find.text('Your 2026 on Sonora'), findsOneWidget);
      expect(find.text('Your loud 2026'), findsOneWidget);
    },
  );

  testWidgets('StatsScreen hides stale-year AI insight card', (tester) async {
    await _pumpStats(
      tester,
      size: const Size(900, 900),
      statsState: _populatedStats(),
      wrappedState: _populatedStats(
        isWrappedAvailable: true,
        wrappedYear: 2027,
      ),
      narrativeState: const WrappedNarrativeState(
        facts: WrappedFacts(locale: 'en', year: 2026, totalMinutes: 2775),
        narrative: WrappedNarrative(
          title: 'Stale 2026 title',
          hook: 'Old hook.',
          closing: 'Old closing.',
        ),
      ),
    );

    expect(find.text('Sonora Wrapped 2027'), findsOneWidget);
    expect(find.text('Stale 2026 title'), findsNothing);
  });
}

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonora/domain/models/library_models.dart';
import 'package:sonora/domain/repositories/music_repository.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/presentation/providers/android_tv_provider.dart';
import 'package:sonora/presentation/providers/connectivity_provider.dart';
import 'package:sonora/presentation/providers/download_provider.dart';
import 'package:sonora/presentation/providers/library_notifier.dart';
import 'package:sonora/presentation/providers/music_repository_provider.dart';
import 'package:sonora/presentation/providers/player_provider.dart';
import 'package:sonora/presentation/providers/song_credits_provider.dart';
import 'package:sonora/presentation/shared/widgets/context_menu/song_credits_sheet.dart';
import 'package:sonora/presentation/shared/widgets/context_menu_sheet.dart';

class _FakePlayer extends PlayerNotifier {
  @override
  PlayerState build() => const PlayerState();
}

class _FakeDownloads extends DownloadsNotifier {
  @override
  Map<String, ActiveDownload> build() => {};
}

class _FakeMusicRepository extends Fake implements MusicRepository {
  SongCredits? creditsResult;
  int creditsCalls = 0;

  @override
  Future<SongFull> getSong(String videoId) async {
    return SongFull(
      type: 'SONG',
      videoId: videoId,
      name: 'All I Want for Christmas Is You',
      artists: [
        ArtistBasic(artistId: 'UCKRnq8aBOCanYlffje7HyvA', name: 'Mariah Carey'),
      ],
      duration: 241,
      thumbnails: const [],
      formats: const [],
      adaptiveFormats: const [],
    );
  }

  @override
  Future<SongCredits?> getSongCredits(String videoId) async {
    creditsCalls++;
    return creditsResult;
  }
}

SongCredits _sampleCredits() => SongCredits(
  videoId: 'fRyhqobl0sk',
  title: 'All I Want for Christmas Is You',
  dialogTitle: 'Song credits',
  artists: [
    ArtistBasic(artistId: 'UCKRnq8aBOCanYlffje7HyvA', name: 'Mariah Carey'),
  ],
  year: 1994,
  sections: const [
    SongCreditSection(title: 'Performed by', entries: ['Mariah Carey']),
    SongCreditSection(
      title: 'Written by',
      entries: ['Mariah Carey', 'Walter Afanasieff'],
    ),
    SongCreditSection(
      title: 'Music metadata provided by',
      entries: ['Columbia'],
    ),
  ],
);

Widget _wrap(Widget child, {List overrides = const []}) {
  return ProviderScope(
    retry: (_, _) => null,
    overrides: [isAndroidTvProvider.overrideWithValue(false), ...overrides],
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets(
    'SongCreditsSheet renders track info, year, and credit sections',
    (tester) async {
      await tester.pumpWidget(
        _wrap(
          const SongCreditsSheet(
            videoId: 'fRyhqobl0sk',
            title: 'All I Want for Christmas Is You',
            artist: 'Mariah Carey',
          ),
          overrides: [
            songCreditsProvider.overrideWith(
              (ref, id) async => _sampleCredits(),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('All I Want for Christmas Is You'), findsOneWidget);
      expect(find.text('Mariah Carey • 1994'), findsOneWidget);
      expect(find.text('Performed by'), findsOneWidget);
      expect(find.text('Written by'), findsOneWidget);
      expect(find.text('Walter Afanasieff'), findsOneWidget);
      expect(find.text('Music metadata provided by'), findsOneWidget);
      expect(find.text('Columbia'), findsOneWidget);
    },
  );

  testWidgets('SongCreditsSheet shows empty state when no credits exist', (
    tester,
  ) async {
    final emptyCredits = SongCredits(
      videoId: 'dQw4w9WgXcQ',
      title: 'Never Gonna Give You Up',
      artists: [ArtistBasic(artistId: 'a1', name: 'Rick Astley')],
    );

    await tester.pumpWidget(
      _wrap(
        const SongCreditsSheet(
          videoId: 'dQw4w9WgXcQ',
          title: 'Never Gonna Give You Up',
          artist: 'Rick Astley',
        ),
        overrides: [
          songCreditsProvider.overrideWith((ref, id) async => emptyCredits),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No credits available for this track'), findsOneWidget);

    await tester.pumpWidget(
      _wrap(
        const SongCreditsSheet(
          videoId: 'nullCredits',
          title: 'Unknown',
          artist: 'Artist',
        ),
        overrides: [songCreditsProvider.overrideWith((ref, id) async => null)],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No credits available for this track'), findsOneWidget);
  });

  testWidgets('SongCreditsSheet shows error state and retries on tap', (
    tester,
  ) async {
    var attempt = 0;
    await tester.pumpWidget(
      _wrap(
        const SongCreditsSheet(
          videoId: 'fRyhqobl0sk',
          title: 'All I Want for Christmas Is You',
          artist: 'Mariah Carey',
        ),
        overrides: [
          songCreditsProvider.overrideWith((ref, id) async {
            attempt++;
            if (attempt == 1) throw Exception('boom');
            return _sampleCredits();
          }),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Failed to load song credits'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(attempt, equals(2));
    expect(find.text('Written by'), findsOneWidget);
    expect(find.text('Walter Afanasieff'), findsOneWidget);
  });

  testWidgets('SongContextMenuSheet opens SongCreditsSheet when online', (
    tester,
  ) async {
    final repo = _FakeMusicRepository()..creditsResult = _sampleCredits();

    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => ContextMenuSheet.showForSong(
              context,
              videoId: 'fRyhqobl0sk',
              title: 'All I Want for Christmas Is You',
              artist: 'Mariah Carey',
            ),
            child: const Text('Open menu'),
          ),
        ),
        overrides: [
          playerStateProvider.overrideWith(_FakePlayer.new),
          activeDownloadsProvider.overrideWith(_FakeDownloads.new),
          musicRepositoryProvider.overrideWithValue(repo),
          isOfflineProvider.overrideWithValue(false),
          downloadedIdsProvider.overrideWithValue(const {}),
          likedSongProvider.overrideWith(
            (ref, id) => Stream<LikedSongModel?>.value(null),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open menu'));
    await tester.pumpAndSettle();

    final creditsTile = find.text('View song credits');
    expect(creditsTile, findsOneWidget);

    await tester.scrollUntilVisible(creditsTile, 200);
    await tester.tap(creditsTile);
    await tester.pumpAndSettle();

    expect(repo.creditsCalls, equals(1));
    expect(find.text('Written by'), findsOneWidget);
    expect(find.text('Columbia'), findsOneWidget);
  });

  testWidgets('SongContextMenuSheet disables View song credits when offline', (
    tester,
  ) async {
    final repo = _FakeMusicRepository()..creditsResult = _sampleCredits();

    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => ContextMenuSheet.showForSong(
              context,
              videoId: 'fRyhqobl0sk',
              title: 'All I Want for Christmas Is You',
              artist: 'Mariah Carey',
            ),
            child: const Text('Open offline menu'),
          ),
        ),
        overrides: [
          playerStateProvider.overrideWith(_FakePlayer.new),
          activeDownloadsProvider.overrideWith(_FakeDownloads.new),
          musicRepositoryProvider.overrideWithValue(repo),
          isOfflineProvider.overrideWithValue(true),
          downloadedIdsProvider.overrideWithValue(const {}),
          likedSongProvider.overrideWith(
            (ref, id) => Stream<LikedSongModel?>.value(null),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open offline menu'));
    await tester.pumpAndSettle();

    final offlineTile = find.ancestor(
      of: find.text('View song credits'),
      matching: find.byType(ListTile),
    );
    expect(tester.widget<ListTile>(offlineTile).enabled, isFalse);
  });

  testWidgets(
    'SongContextMenuSheet disables View song credits when track has no credits',
    (tester) async {
      final repo = _FakeMusicRepository()
        ..creditsResult = SongCredits(
          videoId: 'dQw4w9WgXcQ',
          title: 'Never Gonna Give You Up',
          artists: [ArtistBasic(artistId: 'a1', name: 'Rick Astley')],
        );

      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => ContextMenuSheet.showForSong(
                context,
                videoId: 'dQw4w9WgXcQ',
                title: 'Never Gonna Give You Up',
                artist: 'Rick Astley',
              ),
              child: const Text('Open no-credits menu'),
            ),
          ),
          overrides: [
            playerStateProvider.overrideWith(_FakePlayer.new),
            activeDownloadsProvider.overrideWith(_FakeDownloads.new),
            musicRepositoryProvider.overrideWithValue(repo),
            isOfflineProvider.overrideWithValue(false),
            downloadedIdsProvider.overrideWithValue(const {}),
            likedSongProvider.overrideWith(
              (ref, id) => Stream<LikedSongModel?>.value(null),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open no-credits menu'));
      await tester.pumpAndSettle();

      final tile = find.ancestor(
        of: find.text('View song credits'),
        matching: find.byType(ListTile),
      );
      expect(tester.widget<ListTile>(tile).enabled, isFalse);
    },
  );
}

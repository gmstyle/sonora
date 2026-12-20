import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonora/core/theme/app_theme.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/l10n/app_localizations_en.dart';
import 'package:sonora/presentation/features/album/album_header_metadata.dart';
import 'package:sonora/presentation/features/album/album_screen.dart';
import 'package:sonora/presentation/features/album/providers/album_provider.dart';
import 'package:sonora/presentation/providers/android_tv_provider.dart';
import 'package:sonora/presentation/providers/connectivity_provider.dart';
import 'package:sonora/presentation/providers/download_provider.dart';
import 'package:sonora/presentation/providers/library_notifier.dart';
import 'package:sonora/presentation/providers/player_provider.dart';
import 'package:sonora/presentation/providers/youtube_account_provider.dart';

class _GuestAccount extends YoutubeAccountNotifier {
  @override
  YoutubeAccountState build() => const YoutubeAccountState(signedIn: false);
}

class _IdlePlayer extends PlayerNotifier {
  @override
  PlayerState build() => const PlayerState();
}

SongDetailed _song(String id, int duration) {
  return SongDetailed(
    type: 'SONG',
    videoId: id,
    name: id,
    artists: [ArtistBasic(name: 'Artist')],
    duration: duration,
    thumbnails: const [],
  );
}

AlbumFull _album({
  List<SongDetailed> songs = const [],
  int? year,
  String? secondSubtitle,
  int? trackCount,
  int? durationSeconds,
}) {
  return AlbumFull(
    type: 'ALBUM',
    albumId: 'MPREb_1',
    playlistId: 'OLAK5uy_1',
    name: 'Album',
    artists: [ArtistBasic(name: 'Artist')],
    year: year,
    thumbnails: const [],
    songs: songs,
    relatedReleases: const [],
    secondSubtitle: secondSubtitle,
    trackCount: trackCount,
    durationSeconds: durationSeconds,
  );
}

String _format(Duration d) => '${d.inHours}h ${d.inMinutes.remainder(60)}m';

List<String> _parts(AlbumFull album, [AppLocalizationsEn? l10n]) {
  final strings = l10n ?? AppLocalizationsEn();
  return albumCountDurationParts(
    album,
    strings,
    trackCountLabel: strings.catalogSongCount,
    formatDuration: _format,
  );
}

void main() {
  final en = AppLocalizationsEn();

  test('prefers localized secondSubtitle when present', () {
    final album = _album(
      songs: [_song('s1', 100)],
      secondSubtitle: '19 songs • 1 hour, 17 minutes',
      trackCount: 19,
      durationSeconds: 4620,
    );

    expect(_parts(album, en), ['19 songs • 1 hour, 17 minutes']);
  });

  test('falls back to header trackCount and durationSeconds', () {
    final album = _album(
      songs: [_song('s1', 100)],
      trackCount: 12,
      durationSeconds: 3660,
    );

    expect(_parts(album, en), ['12 songs', '1h 1m']);
  });

  test('falls back to loaded songs when header metadata is absent', () {
    final album = _album(songs: [_song('s1', 300), _song('s2', 300)]);

    expect(_parts(album, en), ['2 songs', '0h 10m']);
  });

  test('omits zero duration fallback', () {
    final album = _album(songs: const [], trackCount: 0, durationSeconds: 0);

    expect(_parts(album, en), ['0 songs']);
  });

  group('AlbumScreen header metadata', () {
    Future<void> pumpAlbum(WidgetTester tester, AlbumFull album) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [
            isAndroidTvProvider.overrideWithValue(false),
            isOfflineProvider.overrideWithValue(false),
            youtubeAccountProvider.overrideWith(_GuestAccount.new),
            playerStateProvider.overrideWith(_IdlePlayer.new),
            downloadedIdsProvider.overrideWithValue(const <String>{}),
            likedAlbumProvider.overrideWith((ref, _) => Stream.value(null)),
            albumProvider.overrideWith((ref, id) async => album),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: AlbumScreen(albumId: album.albumId),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('prefers header secondSubtitle', (tester) async {
      final album = _album(
        songs: [_song('s1', 180), _song('s2', 180)],
        year: 2021,
        secondSubtitle: '19 songs • 1 hour, 17 minutes',
        trackCount: 19,
        durationSeconds: 4620,
      );

      await pumpAlbum(tester, album);

      expect(
        find.textContaining('19 songs • 1 hour, 17 minutes'),
        findsOneWidget,
      );
      expect(find.textContaining('2 songs'), findsNothing);
    });

    testWidgets('falls back to header count and duration', (tester) async {
      final album = AlbumFull(
        type: 'ALBUM',
        albumId: 'MPREb_2',
        playlistId: 'OLAK5uy_2',
        name: 'Album',
        artists: [ArtistBasic(name: 'Artist', artistId: 'UC1')],
        thumbnails: const [],
        songs: [_song('s1', 180), _song('s2', 180)],
        relatedReleases: const [],
        trackCount: 12,
        durationSeconds: 3660,
      );

      await pumpAlbum(tester, album);

      expect(find.text('12 songs · 1h 1m'), findsOneWidget);
    });
  });
}

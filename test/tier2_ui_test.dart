import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonora/core/theme/app_theme.dart';
import 'package:sonora/l10n/app_localizations.dart';
import 'package:sonora/presentation/features/album/album_screen.dart';
import 'package:sonora/presentation/features/album/providers/album_provider.dart';
import 'package:sonora/presentation/features/artist/artist_screen.dart';
import 'package:sonora/presentation/features/artist/providers/artist_provider.dart';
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

SongDetailed _song(String id, String name) {
  return SongDetailed(
    type: 'SONG',
    videoId: id,
    name: name,
    artists: [ArtistBasic(name: 'Artist', artistId: 'UC1')],
    duration: 180,
    thumbnails: const [],
  );
}

VideoDetailed _video(String id, String name) {
  return VideoDetailed(
    type: 'VIDEO',
    videoId: id,
    name: name,
    artists: [ArtistBasic(name: 'Artist', artistId: 'UC1')],
    duration: 200,
    thumbnails: const [],
  );
}

PlaylistDetailed _playlist(String id, String name) {
  return PlaylistDetailed(
    type: 'PLAYLIST',
    playlistId: id,
    name: name,
    thumbnails: const [],
  );
}

Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  ArtistFull? artist,
  AlbumFull? album,
}) async {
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
        followedArtistProvider.overrideWith((ref, _) => Stream.value(null)),
        likedAlbumProvider.overrideWith((ref, _) => Stream.value(null)),
        if (artist != null)
          artistProvider.overrideWith((ref, id) async => artist),
        if (album != null) albumProvider.overrideWith((ref, id) async => album),
      ],
      child: MaterialApp(
        theme: AppTheme.dark(),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('ArtistScreen renders dedicated live and playlist sections', (
    tester,
  ) async {
    final artist = ArtistFull(
      artistId: 'UC1',
      name: 'Artist',
      type: 'ARTIST',
      thumbnails: const [],
      topSongs: const [],
      topAlbums: const [],
      topSingles: const [],
      topVideos: [_video('v1', 'Official Video'), _video('l1', 'Live Take')],
      livePerformances: [_video('l1', 'Live Take')],
      featuredOn: [
        _playlist('p1', 'Featured Pick'),
        _playlist('p2', 'By Artist Pick'),
      ],
      playlistsByArtist: [_playlist('p2', 'By Artist Pick')],
      similarArtists: const [],
    );

    await _pump(tester, const ArtistScreen(artistId: 'UC1'), artist: artist);

    expect(find.text('Live performances'), findsOneWidget);
    expect(find.text('Playlists by Artist'), findsOneWidget);
    expect(find.text('Featured On'), findsOneWidget);
    expect(find.text('Official Video'), findsOneWidget);
    expect(find.text('Live Take'), findsOneWidget);
    expect(find.text('By Artist Pick'), findsOneWidget);
    expect(find.text('Featured Pick'), findsOneWidget);
  });

  testWidgets('AlbumScreen prefers header secondSubtitle', (tester) async {
    final album = AlbumFull(
      type: 'ALBUM',
      albumId: 'MPREb_1',
      playlistId: 'OLAK5uy_1',
      name: 'Album',
      artists: [ArtistBasic(name: 'Artist', artistId: 'UC1')],
      year: 2021,
      thumbnails: const [],
      songs: [_song('s1', 'Track 1'), _song('s2', 'Track 2')],
      relatedReleases: const [],
      secondSubtitle: '19 songs • 1 hour, 17 minutes',
      trackCount: 19,
      durationSeconds: 4620,
    );

    await _pump(tester, const AlbumScreen(albumId: 'MPREb_1'), album: album);

    expect(
      find.textContaining('19 songs • 1 hour, 17 minutes'),
      findsOneWidget,
    );
    expect(find.textContaining('2 songs'), findsNothing);
  });

  testWidgets('AlbumScreen falls back to header count and duration', (
    tester,
  ) async {
    final album = AlbumFull(
      type: 'ALBUM',
      albumId: 'MPREb_2',
      playlistId: 'OLAK5uy_2',
      name: 'Album',
      artists: [ArtistBasic(name: 'Artist', artistId: 'UC1')],
      thumbnails: const [],
      songs: [_song('s1', 'Track 1'), _song('s2', 'Track 2')],
      relatedReleases: const [],
      trackCount: 12,
      durationSeconds: 3660,
    );

    await _pump(tester, const AlbumScreen(albumId: 'MPREb_2'), album: album);

    expect(find.text('12 songs · 1h 1m'), findsOneWidget);
  });
}

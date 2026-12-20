import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonora/l10n/app_localizations_en.dart';
import 'package:sonora/presentation/features/album/album_header_metadata.dart';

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
}

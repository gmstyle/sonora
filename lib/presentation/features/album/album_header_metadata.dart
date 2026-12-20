import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';

import '../../../core/utils/playable_tracks.dart';
import '../../../l10n/app_localizations.dart';

/// Count and duration metadata for an album header.
///
/// Prefers the localized YouTube Music `secondSubtitle` when present and
/// falls back to [AlbumFull.trackCount] / [AlbumFull.durationSeconds] before
/// deriving values from the loaded track list.
List<String> albumCountDurationParts(
  AlbumFull album,
  AppLocalizations l10n, {
  required String Function(int count) trackCountLabel,
  required String Function(Duration duration) formatDuration,
}) {
  final subtitle = album.secondSubtitle?.trim();
  if (subtitle != null && subtitle.isNotEmpty) {
    final parts = subtitle
        .split(RegExp(r'\s*[•·]\s*'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isNotEmpty) return parts;
  }

  final count = album.trackCount ?? album.songs.length;
  final duration = album.durationSeconds != null
      ? Duration(seconds: album.durationSeconds!)
      : playableDuration(album.songs);
  return [
    trackCountLabel(count),
    if (duration > Duration.zero) formatDuration(duration),
  ];
}

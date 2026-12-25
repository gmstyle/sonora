import 'dart:convert';

import 'package:path/path.dart' as p;

import '../models/download_group.dart';
import '../models/library_models.dart';

/// Builds the destination folder name for an album download:
/// `"Artist - Album"` when an artist is available, otherwise `"Album"`.
String formatAlbumDownloadSubdirectory({
  required String albumName,
  String? artist,
}) {
  final cleanAlbum = albumName.trim();
  final cleanArtist = artist?.trim() ?? '';
  if (cleanArtist.isEmpty) return cleanAlbum;
  if (cleanAlbum.isEmpty) return cleanArtist;
  return '$cleanArtist - $cleanAlbum';
}

/// Resolves a single display artist for an album download group, or `null`
/// when tracks do not agree on a clear primary artist (e.g. compilations).
String? resolveAlbumGroupArtist(List<DownloadModel> tracks) {
  final rawArtists = <String>[];
  for (final t in tracks) {
    final trimmed = t.artist.trim();
    if (trimmed.isNotEmpty) rawArtists.add(trimmed);
  }
  if (rawArtists.isEmpty) return null;

  final normalizedFull = rawArtists.map((a) => a.toLowerCase()).toSet();
  if (normalizedFull.length == 1) {
    return rawArtists.first;
  }

  final counts = <String, int>{};
  final displayByKey = <String, String>{};
  var totalWithArtist = 0;

  for (final t in tracks) {
    final primary = _primaryTrackArtist(t);
    if (primary == null) continue;
    totalWithArtist++;
    final key = primary.toLowerCase();
    displayByKey.putIfAbsent(key, () => primary);
    counts[key] = (counts[key] ?? 0) + 1;
  }

  if (totalWithArtist == 0) return null;

  String? bestKey;
  var bestCount = 0;
  for (final entry in counts.entries) {
    if (entry.value > bestCount) {
      bestKey = entry.key;
      bestCount = entry.value;
    }
  }

  if (bestKey != null && bestCount * 2 > totalWithArtist) {
    return displayByKey[bestKey];
  }
  return null;
}

String? _primaryTrackArtist(DownloadModel track) {
  final json = track.artistsJson;
  if (json != null && json.isNotEmpty) {
    try {
      final decoded = jsonDecode(json);
      if (decoded is List && decoded.isNotEmpty) {
        final first = decoded.first;
        if (first is Map) {
          final name = first['name'];
          if (name is String) {
            final trimmed = name.trim();
            if (trimmed.isNotEmpty) return trimmed;
          }
        }
      }
    } catch (_) {}
  }
  final fallback = track.artist.trim();
  return fallback.isEmpty ? null : fallback;
}

/// Known collection type prefixes used in bulk `batchId` values (`album:…`).
const kDownloadCollectionTypes = {
  'album',
  'playlist',
  'podcast',
  'localPlaylist',
};

/// Parses `album:id` / `playlist:id` / … into id + type.
({String collectionId, String collectionType})? parseDownloadBatchId(
  String? batchId,
) {
  if (batchId == null || batchId.isEmpty) return null;
  final idx = batchId.indexOf(':');
  if (idx <= 0 || idx >= batchId.length - 1) return null;
  final type = batchId.substring(0, idx);
  final id = batchId.substring(idx + 1);
  if (!kDownloadCollectionTypes.contains(type) || id.isEmpty) return null;
  return (collectionId: id, collectionType: type);
}

DownloadGroupKind? downloadGroupKindFromType(String? type) {
  return switch (type) {
    'album' => DownloadGroupKind.album,
    'playlist' => DownloadGroupKind.playlist,
    'podcast' => DownloadGroupKind.podcast,
    'localPlaylist' => DownloadGroupKind.localPlaylist,
    'inferred' => DownloadGroupKind.inferred,
    _ => null,
  };
}

/// Groups completed downloads: persisted collection > inferred folder > Singles.
List<DownloadGroup> groupCompletedDownloads(List<DownloadModel> downloads) {
  if (downloads.isEmpty) return const [];

  final rootParents = _shallowestParents(downloads);
  final buckets = <String, _MutableGroup>{};

  for (final d in downloads) {
    final assigned = _primaryAssignment(d, rootParents);
    final bucket = buckets.putIfAbsent(
      assigned.key,
      () => _MutableGroup(
        key: assigned.key,
        kind: assigned.kind,
        name: assigned.name,
      ),
    );
    bucket.tracks.add(d);
    if (bucket.name.isEmpty && assigned.name.isNotEmpty) {
      bucket.name = assigned.name;
    }
  }

  final groups = buckets.values
      .map(
        (b) => DownloadGroup(
          key: b.key,
          kind: b.kind,
          name: b.name,
          artist: _resolveGroupArtist(b),
          tracks: List<DownloadModel>.unmodifiable(b.tracks),
        ),
      )
      .toList();

  groups.sort((a, b) {
    final byKind = a.kind.index.compareTo(b.kind.index);
    if (byKind != 0) return byKind;
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  });

  return groups;
}

({String key, DownloadGroupKind kind, String name}) _primaryAssignment(
  DownloadModel d,
  Set<String> rootParents,
) {
  final id = d.collectionId;
  final type = d.collectionType;
  final kind = downloadGroupKindFromType(type);
  if (id != null &&
      id.isNotEmpty &&
      kind != null &&
      kind != DownloadGroupKind.inferred) {
    return (
      key: '$type:$id',
      kind: kind,
      name: (d.collectionName?.isNotEmpty ?? false) ? d.collectionName! : id,
    );
  }

  final folder = _inferredFolderName(d.localPath, rootParents);
  if (folder != null) {
    return (
      key: 'inferred:$folder',
      kind: DownloadGroupKind.inferred,
      name: folder,
    );
  }

  return (key: 'singles', kind: DownloadGroupKind.singles, name: 'Singles');
}

/// Folder name when file lives in `…/Sonora/<name>/` or under a shallower root.
String? _inferredFolderName(String? localPath, Set<String> rootParents) {
  if (localPath == null || localPath.isEmpty) return null;
  final parent = p.normalize(p.dirname(localPath));
  final parentName = p.basename(parent);
  if (parentName.isEmpty || parentName == 'Sonora') return null;

  final grandparent = p.normalize(p.dirname(parent));
  if (p.basename(grandparent) == 'Sonora') return parentName;

  if (rootParents.contains(parent)) return null;
  for (final root in rootParents) {
    if (p.equals(grandparent, root)) return parentName;
  }
  return null;
}

Set<String> _shallowestParents(List<DownloadModel> downloads) {
  final parents = downloads
      .map((d) => d.localPath)
      .whereType<String>()
      .where((path) => path.isNotEmpty)
      .map((path) => p.normalize(p.dirname(path)))
      .toSet();
  if (parents.isEmpty) return const {};

  int depth(String path) =>
      path.split(p.separator).where((s) => s.isNotEmpty).length;

  final minDepth = parents.map(depth).reduce((a, b) => a < b ? a : b);
  return parents.where((path) => depth(path) == minDepth).toSet();
}

class _MutableGroup {
  final String key;
  final DownloadGroupKind kind;
  String name;
  final List<DownloadModel> tracks = [];

  _MutableGroup({required this.key, required this.kind, required this.name});
}

String? _resolveGroupArtist(_MutableGroup group) {
  if (group.kind == DownloadGroupKind.album) {
    return resolveAlbumGroupArtist(group.tracks);
  }
  if (group.kind == DownloadGroupKind.podcast) {
    final author = resolveAlbumGroupArtist(group.tracks);
    if (author == null) return null;
    if (author.toLowerCase() == group.name.trim().toLowerCase()) return null;
    return author;
  }
  return null;
}

/// Latest `downloadedAt` across [group]'s tracks (epoch 0 when none are set).
DateTime latestDownloadGroupAt(DownloadGroup group) {
  var latest = DateTime.fromMillisecondsSinceEpoch(0);
  for (final track in group.tracks) {
    final dt = track.downloadedAt;
    if (dt != null && dt.isAfter(latest)) {
      latest = dt;
    }
  }
  return latest;
}

/// High-level filter categories exposed in the Downloads UI.
enum DownloadFilterCategory { all, albums, playlists, podcasts, singles }

/// Maps a [DownloadGroupKind] into its UI filter bucket.
DownloadFilterCategory downloadFilterCategoryForKind(DownloadGroupKind kind) {
  return switch (kind) {
    DownloadGroupKind.album => DownloadFilterCategory.albums,
    DownloadGroupKind.playlist ||
    DownloadGroupKind.localPlaylist ||
    DownloadGroupKind.inferred => DownloadFilterCategory.playlists,
    DownloadGroupKind.podcast => DownloadFilterCategory.podcasts,
    DownloadGroupKind.singles => DownloadFilterCategory.singles,
  };
}

/// Filters [groups] by [category] and case-insensitive [query].
///
/// When [query] matches a group's name or artist, the entire group is kept.
/// Otherwise only matching tracks inside the group are retained.
List<DownloadGroup> filterDownloadGroups(
  List<DownloadGroup> groups, {
  DownloadFilterCategory category = DownloadFilterCategory.all,
  String query = '',
}) {
  final q = query.trim().toLowerCase();
  final result = <DownloadGroup>[];

  for (final group in groups) {
    if (category != DownloadFilterCategory.all &&
        downloadFilterCategoryForKind(group.kind) != category) {
      continue;
    }
    if (q.isEmpty) {
      result.add(group);
      continue;
    }

    final groupMatches =
        group.name.toLowerCase().contains(q) ||
        (group.artist?.toLowerCase().contains(q) ?? false);
    if (groupMatches) {
      result.add(group);
      continue;
    }

    final matchingTracks = group.tracks
        .where(
          (t) =>
              t.title.toLowerCase().contains(q) ||
              t.artist.toLowerCase().contains(q),
        )
        .toList();
    if (matchingTracks.isNotEmpty) {
      result.add(
        DownloadGroup(
          key: group.key,
          kind: group.kind,
          name: group.name,
          artist: group.artist,
          tracks: List<DownloadModel>.unmodifiable(matchingTracks),
        ),
      );
    }
  }

  return result;
}

/// Aggregated track count and disk usage for one [DownloadFilterCategory].
class DownloadCategoryStorageSummary {
  final DownloadFilterCategory category;
  final int groupCount;
  final int trackCount;
  final int totalBytes;

  const DownloadCategoryStorageSummary({
    required this.category,
    required this.groupCount,
    required this.trackCount,
    required this.totalBytes,
  });
}

/// Computes non-empty storage summaries ordered as albums, playlists,
/// podcasts, singles.
List<DownloadCategoryStorageSummary> summarizeDownloadsByCategory(
  List<DownloadGroup> groups,
) {
  const order = [
    DownloadFilterCategory.albums,
    DownloadFilterCategory.playlists,
    DownloadFilterCategory.podcasts,
    DownloadFilterCategory.singles,
  ];
  final groupCounts = <DownloadFilterCategory, int>{};
  final trackCounts = <DownloadFilterCategory, int>{};
  final byteTotals = <DownloadFilterCategory, int>{};

  for (final group in groups) {
    final category = downloadFilterCategoryForKind(group.kind);
    groupCounts[category] = (groupCounts[category] ?? 0) + 1;
    trackCounts[category] = (trackCounts[category] ?? 0) + group.tracks.length;
    byteTotals[category] = (byteTotals[category] ?? 0) + group.totalBytes;
  }

  return [
    for (final category in order)
      if ((trackCounts[category] ?? 0) > 0)
        DownloadCategoryStorageSummary(
          category: category,
          groupCount: groupCounts[category] ?? 0,
          trackCount: trackCounts[category] ?? 0,
          totalBytes: byteTotals[category] ?? 0,
        ),
  ];
}

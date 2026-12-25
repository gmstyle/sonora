import 'dart:io';

import 'package:path/path.dart' as p;

/// Deletes the immediate parent directory of [filePath] when it is empty and
/// represents a collection subdirectory under either a known [protectedBaseDirs]
/// root or the default `Sonora/` downloads folder.
///
/// Base roots themselves are never deleted, and deletion is non-recursive so
/// concurrent writes into the directory safely prevent removal.
Future<void> pruneEmptyDownloadSubdirectory(
  String filePath, {
  Iterable<String> protectedBaseDirs = const [],
}) async {
  if (filePath.isEmpty) return;

  final parentPath = p.normalize(p.dirname(filePath));
  final grandparentPath = p.normalize(p.dirname(parentPath));
  if (p.equals(parentPath, grandparentPath)) return;

  final normalizedRoots = [
    for (final base in protectedBaseDirs)
      if (base.isNotEmpty) p.normalize(base),
  ];

  // Never delete a configured base directory itself.
  for (final root in normalizedRoots) {
    if (p.equals(parentPath, root)) return;
  }

  final isUnderKnownRoot = normalizedRoots.any(
    (root) => p.equals(grandparentPath, root),
  );
  final isUnderDefaultSonora =
      p.basename(grandparentPath) == 'Sonora' &&
      p.basename(parentPath) != 'Sonora';
  if (!isUnderKnownRoot && !isUnderDefaultSonora) return;

  try {
    final parentDir = Directory(parentPath);
    if (!await parentDir.exists()) return;
    if (!await parentDir.list(followLinks: false).isEmpty) return;
    await parentDir.delete(recursive: false);
  } catch (_) {}
}

import 'dart:io';

import '../../repositories/library_repository.dart';
import 'download_directory_cleanup.dart';
import 'download_replacement.dart';

/// Removes download rows that never reached the `completed` status (e.g. the
/// app was killed mid-download) together with their partial files on disk.
class CleanupIncompleteDownloadsUseCase {
  final LibraryRepository _libraryRepository;

  CleanupIncompleteDownloadsUseCase(this._libraryRepository);

  Future<void> execute({String? downloadPath}) async {
    final incomplete = await _libraryRepository.getIncompleteDownloads();
    if (incomplete.isEmpty) return;

    await _libraryRepository.deleteIncompleteDownloads();

    final protectedBaseDirs = [
      if (downloadPath != null && downloadPath.isNotEmpty) downloadPath,
    ];

    for (final download in incomplete) {
      final path = download.localPath;
      if (path == null || path.isEmpty) continue;
      await _deleteIfExists(path);
      await _deleteIfExists(downloadPartPath(path));
      await pruneEmptyDownloadSubdirectory(
        path,
        protectedBaseDirs: protectedBaseDirs,
      );
    }
  }
}

Future<void> _deleteIfExists(String path) async {
  try {
    final file = File(path);
    if (await file.exists()) await file.delete();
  } catch (_) {}
}

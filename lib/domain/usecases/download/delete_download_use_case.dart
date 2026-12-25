import 'dart:io';

import '../../repositories/library_repository.dart';
import 'download_directory_cleanup.dart';
import 'download_replacement.dart';

class DeleteDownloadUseCase {
  final LibraryRepository _libraryRepository;

  DeleteDownloadUseCase(this._libraryRepository);

  Future<void> execute(String videoId, {String? downloadPath}) async {
    final download = await _libraryRepository.getDownload(videoId);
    await _libraryRepository.deleteDownload(videoId);

    final path = download?.localPath;
    if (path != null && path.isNotEmpty) {
      await _deleteIfExists(path);
      await _deleteIfExists(downloadPartPath(path));
      await pruneEmptyDownloadSubdirectory(
        path,
        protectedBaseDirs: [
          if (downloadPath != null && downloadPath.isNotEmpty) downloadPath,
        ],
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

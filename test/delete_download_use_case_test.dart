import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sonora/data/datasources/local/database.dart';
import 'package:sonora/data/datasources/local/daos/downloads_dao.dart';
import 'package:sonora/data/datasources/local/daos/history_dao.dart';
import 'package:sonora/data/datasources/local/daos/library_dao.dart';
import 'package:sonora/data/datasources/local/daos/playlists_dao.dart';
import 'package:sonora/data/repositories/library_repository_impl.dart';
import 'package:sonora/domain/usecases/download/cleanup_incomplete_downloads_use_case.dart';
import 'package:sonora/domain/usecases/download/delete_download_use_case.dart';
import 'package:sonora/domain/usecases/download/download_replacement.dart';

void main() {
  late AppDatabase db;
  late LibraryRepositoryImpl repo;
  late DeleteDownloadUseCase deleteUseCase;
  late Directory tempDir;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = LibraryRepositoryImpl(
      LibraryDao(db),
      PlaylistsDao(db),
      DownloadsDao(db),
      HistoryDao(db),
    );
    deleteUseCase = DeleteDownloadUseCase(repo);
    tempDir = await Directory.systemTemp.createTemp('sonora_delete_dl_');
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  Future<void> seedDownload({
    required String videoId,
    required String localPath,
    String status = 'completed',
  }) async {
    final file = File(localPath);
    await file.parent.create(recursive: true);
    await file.writeAsString('audio');
    await repo.insertDownload(
      videoId: videoId,
      title: 'Track $videoId',
      artist: 'Artist',
      status: status,
      localPath: localPath,
      format: 'm4a',
      fileSize: 5,
      downloadedAt: DateTime(2026, 12, 1),
    );
  }

  test('deleting the last track removes empty album directory under Sonora and preserves Sonora', () async {
    final sonoraDir = Directory(p.join(tempDir.path, 'Sonora'));
    final albumDir = Directory(p.join(sonoraDir.path, 'Full Circle'));
    final trackPath = p.join(albumDir.path, 'Intro-v1.m4a');
    await seedDownload(videoId: 'v1', localPath: trackPath);

    await deleteUseCase.execute('v1');

    expect(await repo.getDownload('v1'), isNull);
    expect(await File(trackPath).exists(), isFalse);
    expect(await albumDir.exists(), isFalse);
    expect(await sonoraDir.exists(), isTrue);
  });

  test('keeps album directory while other tracks remain, removes it when last track is deleted', () async {
    final sonoraDir = Directory(p.join(tempDir.path, 'Sonora'));
    final albumDir = Directory(p.join(sonoraDir.path, 'Full Circle'));
    final track1 = p.join(albumDir.path, 'Intro-v1.m4a');
    final track2 = p.join(albumDir.path, 'Outro-v2.m4a');
    await seedDownload(videoId: 'v1', localPath: track1);
    await seedDownload(videoId: 'v2', localPath: track2);

    await deleteUseCase.execute('v1');
    expect(await albumDir.exists(), isTrue);
    expect(await File(track2).exists(), isTrue);

    await deleteUseCase.execute('v2');
    expect(await albumDir.exists(), isFalse);
    expect(await sonoraDir.exists(), isTrue);
  });

  test('deleting a single directly inside Sonora preserves Sonora', () async {
    final sonoraDir = Directory(p.join(tempDir.path, 'Sonora'));
    final trackPath = p.join(sonoraDir.path, 'Single-v1.m4a');
    await seedDownload(videoId: 'v1', localPath: trackPath);

    await deleteUseCase.execute('v1');

    expect(await File(trackPath).exists(), isFalse);
    expect(await sonoraDir.exists(), isTrue);
  });

  test('deleting a collection track under custom downloadPath prunes subdirectory and preserves root', () async {
    final customRoot = Directory(p.join(tempDir.path, 'CustomDir'));
    final playlistDir = Directory(p.join(customRoot.path, 'My Playlist'));
    final trackPath = p.join(playlistDir.path, 'Track-v1.m4a');
    await seedDownload(videoId: 'v1', localPath: trackPath);

    await deleteUseCase.execute('v1', downloadPath: customRoot.path);

    expect(await File(trackPath).exists(), isFalse);
    expect(await playlistDir.exists(), isFalse);
    expect(await customRoot.exists(), isTrue);
  });

  test(
    'deleting a single directly inside custom downloadPath preserves root',
    () async {
      final customRoot = Directory(p.join(tempDir.path, 'CustomDir'));
      final trackPath = p.join(customRoot.path, 'Single-v1.m4a');
      await seedDownload(videoId: 'v1', localPath: trackPath);

      await deleteUseCase.execute('v1', downloadPath: customRoot.path);

      expect(await File(trackPath).exists(), isFalse);
      expect(await customRoot.exists(), isTrue);
    },
  );

  test(
    'preserves subdirectory when an unrelated file exists inside it',
    () async {
      final sonoraDir = Directory(p.join(tempDir.path, 'Sonora'));
      final albumDir = Directory(p.join(sonoraDir.path, 'Full Circle'));
      final trackPath = p.join(albumDir.path, 'Intro-v1.m4a');
      await seedDownload(videoId: 'v1', localPath: trackPath);
      await File(p.join(albumDir.path, 'cover.jpg')).writeAsString('img');

      await deleteUseCase.execute('v1');

      expect(await File(trackPath).exists(), isFalse);
      expect(await albumDir.exists(), isTrue);
    },
  );

  test('CleanupIncompleteDownloadsUseCase removes .part files and prunes empty subdirectory', () async {
    final customRoot = Directory(p.join(tempDir.path, 'CustomDir'));
    final albumDir = Directory(p.join(customRoot.path, 'Partial Album'));
    final trackPath = p.join(albumDir.path, 'Song-v1.m4a');
    await albumDir.create(recursive: true);
    await File(downloadPartPath(trackPath)).writeAsString('partial');
    await repo.insertDownload(
      videoId: 'v1',
      title: 'Song',
      artist: 'Artist',
      status: 'downloading',
      localPath: trackPath,
    );

    await CleanupIncompleteDownloadsUseCase(repo)
        .execute(downloadPath: customRoot.path);

    expect(await repo.getDownload('v1'), isNull);
    expect(await File(downloadPartPath(trackPath)).exists(), isFalse);
    expect(await albumDir.exists(), isFalse);
    expect(await customRoot.exists(), isTrue);
  });
}

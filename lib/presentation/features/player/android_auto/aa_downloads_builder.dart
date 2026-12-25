import 'package:audio_service/audio_service.dart';

import '../../../../domain/models/download_group.dart';
import '../../../../domain/models/library_models.dart';
import '../../../../domain/repositories/library_repository.dart';
import '../../../../domain/utils/download_grouping.dart';
import '../../../../l10n/app_localizations.dart';
import 'aa_content_mapper.dart';
import 'aa_content_styles.dart';
import 'aa_media_id.dart';

/// Maximum number of singles shown directly in the Android Auto Downloads root
/// before collapsing them into a single browsable "Singles" entry.
const int kAaInlineSinglesThreshold = 6;

/// Builds the grouped Android Auto Downloads tab reusing [groupCompletedDownloads].
class AaDownloadsBuilder {
  final LibraryRepository _libraryRepo;
  final Future<bool> Function(String path)? fileExists;

  AaDownloadsBuilder(this._libraryRepo, {this.fileExists});

  Future<List<DownloadModel>> getCompletedDownloads() async {
    final all = await _libraryRepo.getAllDownloads();
    final completed = all
        .where((d) => d.status == 'completed' && d.localPath != null)
        .toList();

    final existsCheck = fileExists;
    final available = <DownloadModel>[];
    if (existsCheck == null) {
      available.addAll(completed);
    } else {
      for (final d in completed) {
        try {
          if (await existsCheck(d.localPath!)) {
            available.add(d);
          }
        } catch (_) {}
      }
    }

    available.sort((a, b) {
      final aDt = a.downloadedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDt = b.downloadedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final byDate = bDt.compareTo(aDt);
      if (byDate != 0) return byDate;
      final aIdx = a.collectionIndex;
      final bIdx = b.collectionIndex;
      if (aIdx != null && bIdx != null) {
        final byIdx = aIdx.compareTo(bIdx);
        if (byIdx != 0) return byIdx;
      } else if (aIdx != null) {
        return -1;
      } else if (bIdx != null) {
        return 1;
      }
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
    return available;
  }

  /// Sorts tracks within a download group by `collectionIndex` ascending,
  /// falling back to `downloadedAt` descending when index metadata is absent.
  static List<DownloadModel> sortGroupTracks(DownloadGroup group) {
    final sorted = List<DownloadModel>.of(group.tracks);
    sorted.sort((a, b) {
      final aIdx = a.collectionIndex;
      final bIdx = b.collectionIndex;
      if (aIdx != null && bIdx != null) return aIdx.compareTo(bIdx);
      if (aIdx != null) return -1;
      if (bIdx != null) return 1;
      return (b.downloadedAt ?? DateTime(0)).compareTo(
        a.downloadedAt ?? DateTime(0),
      );
    });
    return sorted;
  }

  Future<List<DownloadGroup>> getGroups() async {
    final completed = await getCompletedDownloads();
    final groups = List<DownloadGroup>.of(groupCompletedDownloads(completed));
    groups.sort((a, b) {
      final byKind = a.kind.index.compareTo(b.kind.index);
      if (byKind != 0) return byKind;
      final byDate = latestDownloadGroupAt(b)
          .compareTo(latestDownloadGroupAt(a));
      if (byDate != 0) return byDate;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return groups;
  }

  Future<DownloadGroup?> findGroup(String groupKey) async {
    final groups = await getGroups();
    for (final g in groups) {
      if (g.key == groupKey) return g;
    }
    return null;
  }

  Future<List<MediaItem>> buildDownloadsRoot(AppLocalizations l10n) async {
    final groups = await getGroups();
    if (groups.isEmpty) return const [];

    final items = <MediaItem>[
      MediaItem(
        id: AaMediaId.action(AaMediaId.actPlay, AaMediaId.ctxDownloads, 'all'),
        title: l10n.playAll,
        artUri: AaContentStyles.drawableUri('ic_play_arrow'),
        playable: true,
        extras: AaContentStyles.styleExtras(
          playable: AaContentStyles.styleList,
        ),
      ),
      MediaItem(
        id: AaMediaId.action(
          AaMediaId.actShuffle,
          AaMediaId.ctxDownloads,
          'all',
        ),
        title: l10n.shufflePlay,
        artUri: AaContentStyles.drawableUri('ic_shuffle'),
        playable: true,
        extras: AaContentStyles.styleExtras(
          playable: AaContentStyles.styleList,
        ),
      ),
    ];

    for (final group in groups) {
      if (group.kind == DownloadGroupKind.singles) {
        if (group.tracks.length > kAaInlineSinglesThreshold) {
          items.add(
            MediaItem(
              id: AaMediaId.downloadGroup(group.key),
              title: l10n.aaSingleTracks,
              displaySubtitle: l10n.songCount(group.tracks.length),
              artUri: AaContentStyles.drawableUri('cover_downloads'),
              playable: false,
              extras: AaContentStyles.styleExtras(
                browsable: AaContentStyles.styleList,
                playable: AaContentStyles.styleList,
                groupTitle: l10n.aaSingleTracks,
              ),
            ),
          );
          continue;
        }
        final tracks = sortGroupTracks(group);
        for (var i = 0; i < tracks.length; i++) {
          items.add(
            AaContentMapper.downloadToMediaItem(
              tracks[i],
              index: i,
              groupKey: group.key,
              groupTitle: l10n.aaSingleTracks,
            ),
          );
        }
        continue;
      }

      final sectionTitle = switch (group.kind) {
        DownloadGroupKind.album => l10n.aaDownloadedAlbums,
        DownloadGroupKind.podcast => l10n.aaDownloadedPodcasts,
        DownloadGroupKind.playlist ||
        DownloadGroupKind.localPlaylist ||
        DownloadGroupKind.inferred => l10n.aaDownloadedPlaylists,
        DownloadGroupKind.singles => l10n.aaSingleTracks,
      };
      final fallbackCover = switch (group.kind) {
        DownloadGroupKind.album => 'cover_albums',
        DownloadGroupKind.podcast => 'cover_podcasts',
        _ => 'cover_downloads',
      };
      final countLabel = group.kind == DownloadGroupKind.podcast
          ? l10n.episodeCount(group.tracks.length)
          : l10n.songCount(group.tracks.length);
      final thumb = group.thumbnailUrl;
      items.add(
        MediaItem(
          id: AaMediaId.downloadGroup(group.key),
          title: group.name,
          displaySubtitle: [
            if (group.artist != null) group.artist!,
            countLabel,
          ].join(' · '),
          artUri: thumb != null
              ? Uri.tryParse(thumb)
              : AaContentStyles.drawableUri(fallbackCover),
          playable: false,
          extras: AaContentStyles.styleExtras(
            browsable: AaContentStyles.styleGrid,
            playable: AaContentStyles.styleList,
            groupTitle: sectionTitle,
          ),
        ),
      );
    }

    return items;
  }

  Future<List<MediaItem>> buildGroupChildren(
    String encodedKey,
    AppLocalizations l10n,
  ) async {
    final groupKey = Uri.decodeComponent(encodedKey);
    final group = await findGroup(groupKey);
    if (group == null) return const [];

    final tracks = sortGroupTracks(group);
    return [
      MediaItem(
        id: AaMediaId.action(
          AaMediaId.actPlay,
          AaMediaId.ctxDownloadGroup,
          groupKey,
        ),
        title: l10n.playAll,
        artUri: AaContentStyles.drawableUri('ic_play_arrow'),
        playable: true,
        extras: AaContentStyles.styleExtras(
          playable: AaContentStyles.styleList,
        ),
      ),
      MediaItem(
        id: AaMediaId.action(
          AaMediaId.actShuffle,
          AaMediaId.ctxDownloadGroup,
          groupKey,
        ),
        title: l10n.shufflePlay,
        artUri: AaContentStyles.drawableUri('ic_shuffle'),
        playable: true,
        extras: AaContentStyles.styleExtras(
          playable: AaContentStyles.styleList,
        ),
      ),
      for (var i = 0; i < tracks.length; i++)
        AaContentMapper.downloadToMediaItem(
          tracks[i],
          index: i,
          groupKey: groupKey,
        ),
    ];
  }
}

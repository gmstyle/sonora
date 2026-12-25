import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../domain/models/download_group.dart';
import '../../../../domain/models/library_models.dart';
import '../../../../domain/models/queue_track.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../providers/action_feedback_provider.dart';
import '../../../providers/connectivity_provider.dart';
import '../../../providers/download_provider.dart';
import '../../../providers/play_video_id_use_case_provider.dart';
import '../../../providers/player_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../shared/widgets/context_menu/action_tiles.dart';
import '../../../shared/widgets/context_menu/context_menu_presenter.dart';
import '../../../shared/widgets/thumbnail_widget.dart';
import '../../library/providers/library_provider.dart';
import '../../library/widgets/playlist_detail_view.dart';
import 'completed_downloads_view.dart';

/// Builds a [QueueTrack] from a completed [DownloadModel], preserving album
/// and podcast episode metadata so Now Playing / lyrics / history behave like
/// catalog playback.
QueueTrack downloadToQueueTrack(DownloadModel d, String url) {
  final isPodcast = d.collectionType == 'podcast';
  return QueueTrack(
    videoId: d.videoId,
    url: url,
    isVideo: d.isVideo,
    isExplicit: d.isExplicit,
    artistsJson: d.artistsJson,
    contentType: isPodcast ? 'episode' : 'song',
    podcastBrowseId: isPodcast ? d.collectionId : null,
    title: d.title,
    artist: d.artist,
    album: d.collectionName,
    artUri: d.thumbnailUrl != null && d.thumbnailUrl!.isNotEmpty
        ? Uri.parse(d.thumbnailUrl!)
        : null,
  );
}

Future<({List<MediaItem> items, int initialIndex})> _resolveTracksForPlayback(
  WidgetRef ref,
  List<DownloadModel> tracks, {
  int startIndex = 0,
}) async {
  final resolve = ref.read(playVideoIdUseCaseProvider);
  final items = <MediaItem>[];
  var resolvedIndex = 0;
  var foundTarget = false;

  for (var i = 0; i < tracks.length; i++) {
    final d = tracks[i];
    final String url;
    try {
      url = await resolve.resolveUrl(d.videoId);
    } catch (_) {
      continue;
    }
    if (i == startIndex) {
      resolvedIndex = items.length;
      foundTarget = true;
    }
    items.add(downloadToQueueTrack(d, url).toFreshMediaItem());
  }

  if (!foundTarget) resolvedIndex = 0;
  return (items: items, initialIndex: resolvedIndex);
}

/// Plays a download group starting at [startIndex] (or shuffled from index 0).
Future<void> playDownloadGroup(
  WidgetRef ref,
  DownloadGroup group,
  DownloadsSort sort, {
  int startIndex = 0,
  bool shuffle = false,
}) async {
  if (group.tracks.isEmpty) return;
  final ordered = sortDownloadTracks(group.tracks, sort);
  final targetList = shuffle
      ? (List<DownloadModel>.of(ordered)..shuffle())
      : ordered;
  final targetIndex = shuffle ? 0 : startIndex.clamp(0, targetList.length - 1);

  final resolved = await _resolveTracksForPlayback(
    ref,
    targetList,
    startIndex: targetIndex,
  );
  if (resolved.items.isEmpty) return;
  await ref
      .read(playerStateProvider.notifier)
      .playNow(resolved.items, initialIndex: resolved.initialIndex);
}

/// Appends all tracks in [group] to the playback queue in the active sort order.
Future<void> enqueueDownloadGroup(
  BuildContext context,
  WidgetRef ref,
  DownloadGroup group,
  DownloadsSort sort,
) async {
  if (group.tracks.isEmpty) return;
  final l10n = AppLocalizations.of(context)!;
  final feedback = ref.read(actionFeedbackProvider.notifier);
  final ordered = sortDownloadTracks(group.tracks, sort);
  final resolved = await _resolveTracksForPlayback(ref, ordered);
  if (resolved.items.isEmpty) return;
  await ref.read(playerStateProvider.notifier).addAllToQueue(resolved.items);
  feedback.report(
    group.kind == DownloadGroupKind.podcast
        ? l10n.addedEpisodesToQueue(resolved.items.length)
        : l10n.addedToQueue(resolved.items.length),
  );
}

/// Plays all tracks across [groups] (optionally shuffled).
///
/// When [excludePodcasts] is true, podcast episodes are skipped unless every
/// downloaded group is a podcast.
Future<void> playAllDownloads(
  WidgetRef ref,
  List<DownloadGroup> groups,
  DownloadsSort sort, {
  bool shuffle = false,
  bool excludePodcasts = false,
}) async {
  if (groups.isEmpty) return;
  final sourceGroups = excludePodcasts
      ? () {
          final musicOnly = groups
              .where((g) => g.kind != DownloadGroupKind.podcast)
              .toList();
          return musicOnly.isNotEmpty ? musicOnly : groups;
        }()
      : groups;
  final tracks = <DownloadModel>[
    for (final group in sortDownloadGroups(sourceGroups, sort))
      ...sortDownloadTracks(group.tracks, sort),
  ];
  if (tracks.isEmpty) return;
  if (shuffle) tracks.shuffle();

  final resolved = await _resolveTracksForPlayback(ref, tracks);
  if (resolved.items.isEmpty) return;
  await ref.read(playerStateProvider.notifier).playNow(resolved.items);
}

/// Prompts for confirmation and deletes every track in [group].
Future<void> confirmDeleteDownloadGroup(
  BuildContext context,
  WidgetRef ref,
  DownloadGroup group,
) async {
  final l10n = AppLocalizations.of(context)!;
  final name = group.kind == DownloadGroupKind.singles
      ? l10n.downloadSingles
      : group.name;
  final confirm = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.deleteDownloadCollection),
      content: Text(
        l10n.deleteDownloadCollectionConfirm(group.tracks.length, name),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(l10n.delete),
        ),
      ],
    ),
  );
  if (confirm != true) return;
  final notifier = ref.read(activeDownloadsProvider.notifier);
  for (final track in group.tracks) {
    await notifier.deleteDownload(track.videoId);
  }
}

/// Prompts for confirmation and deletes one downloaded track.
Future<void> confirmDeleteSingleDownload(
  BuildContext context,
  WidgetRef ref,
  DownloadModel download,
) async {
  final l10n = AppLocalizations.of(context)!;
  final confirm = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.deleteDownload),
      content: Text(l10n.deleteDownloadConfirm(download.title)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(l10n.delete),
        ),
      ],
    ),
  );
  if (confirm == true) {
    await ref
        .read(activeDownloadsProvider.notifier)
        .deleteDownload(download.videoId);
  }
}

/// Opens the context menu for a completed download group.
///
/// Pass [omitBarActions] as `true` when invoked from the detail header bar
/// so Play, Shuffle, and Add to Queue are not duplicated.
Future<void> showDownloadGroupMenu(
  BuildContext context,
  WidgetRef ref,
  DownloadGroup group,
  DownloadsSort sort, {
  bool omitBarActions = false,
}) {
  return presentContextMenu(
    context,
    _DownloadGroupMenuSheet(
      group: group,
      sort: sort,
      omitBarActions: omitBarActions,
    ),
  );
}

/// Opens the configured downloads directory in the Linux file manager.
Future<void> openDownloadFolderOnDesktop(
  BuildContext context,
  WidgetRef ref,
) async {
  if (!Platform.isLinux) return;
  try {
    final customPath = ref.read(settingsProvider).downloadPath;
    final basePath = (customPath != null && customPath.isNotEmpty)
        ? customPath
        : '${(await getDownloadsDirectory())?.path}/Sonora';
    final dir = Directory(basePath);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    await Process.start('xdg-open', [
      dir.path,
    ], mode: ProcessStartMode.detached);
  } catch (e) {
    debugPrint('Failed to open download folder: $e');
  }
}

/// Formats the track/episode count for a [DownloadGroup].
String downloadGroupCountLabel(AppLocalizations l10n, DownloadGroup group) {
  return group.kind == DownloadGroupKind.podcast
      ? l10n.episodeCount(group.tracks.length)
      : l10n.downloadGroupTrackStats(group.tracks.length);
}

class _DownloadGroupMenuSheet extends ConsumerWidget {
  final DownloadGroup group;
  final DownloadsSort sort;
  final bool omitBarActions;

  const _DownloadGroupMenuSheet({
    required this.group,
    required this.sort,
    this.omitBarActions = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final isOffline = ref.watch(isOfflineProvider);
    final title = group.kind == DownloadGroupKind.singles
        ? l10n.downloadSingles
        : group.name;
    final subtitle = [
      if (group.artist != null) group.artist!,
      downloadGroupCountLabel(l10n, group),
      if (group.totalBytes > 0) formatDownloadBytes(group.totalBytes),
    ].join(' · ');
    final collectionId = group.collectionId;

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                ThumbnailWidget(
                  imageUrl: group.thumbnailUrl,
                  size: 48,
                  shape: ThumbnailShape.rounded,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!omitBarActions) ...[
                    ActionTile(
                      icon: LucideIcons.play,
                      label: l10n.playAll,
                      onTap: () {
                        Navigator.pop(context);
                        playDownloadGroup(ref, group, sort);
                      },
                    ),
                    ActionTile(
                      icon: LucideIcons.shuffle,
                      label: l10n.shufflePlay,
                      onTap: () {
                        Navigator.pop(context);
                        playDownloadGroup(ref, group, sort, shuffle: true);
                      },
                    ),
                    ActionTile(
                      icon: LucideIcons.listMusic,
                      label: l10n.addToQueue,
                      onTap: () {
                        final rootContext = Navigator.of(
                          context,
                          rootNavigator: true,
                        ).context;
                        Navigator.pop(context);
                        enqueueDownloadGroup(rootContext, ref, group, sort);
                      },
                    ),
                  ],
                  if (collectionId != null &&
                      group.kind == DownloadGroupKind.album)
                    ActionTile(
                      icon: LucideIcons.disc,
                      label: l10n.goToAlbum,
                      enabled: !isOffline,
                      onTap: () =>
                          pushFromContextMenu(context, '/album/$collectionId'),
                    ),
                  if (collectionId != null &&
                      group.kind == DownloadGroupKind.playlist)
                    ActionTile(
                      icon: LucideIcons.listMusic,
                      label: l10n.goToPlaylist,
                      enabled: !isOffline,
                      onTap: () => pushFromContextMenu(
                        context,
                        '/playlist/$collectionId',
                      ),
                    ),
                  if (collectionId != null &&
                      group.kind == DownloadGroupKind.podcast)
                    ActionTile(
                      icon: LucideIcons.mic,
                      label: l10n.goToPodcast,
                      enabled: !isOffline,
                      onTap: () => pushFromContextMenu(
                        context,
                        '/podcast/$collectionId',
                      ),
                    ),
                  if (collectionId != null &&
                      group.kind == DownloadGroupKind.localPlaylist)
                    ActionTile(
                      icon: LucideIcons.listVideo,
                      label: l10n.goToPlaylist,
                      onTap: () {
                        final id = int.tryParse(collectionId);
                        final playlists =
                            ref.read(playlistsProvider).asData?.value ??
                            const <LocalPlaylistModel>[];
                        LocalPlaylistModel? target;
                        if (id != null) {
                          for (final p in playlists) {
                            if (p.id == id) {
                              target = p;
                              break;
                            }
                          }
                        }
                        final nav = Navigator.of(context, rootNavigator: true);
                        Navigator.pop(context);
                        if (target != null) {
                          final resolved = target;
                          nav.push(
                            MaterialPageRoute(
                              builder: (_) => PlaylistDetailView(
                                playlist: resolved,
                                onUpdated: () {},
                              ),
                            ),
                          );
                        } else {
                          context.go('/library');
                        }
                      },
                    ),
                  if (group.isCollection)
                    ActionTile(
                      icon: LucideIcons.trash2,
                      label: l10n.deleteDownloadCollection,
                      destructive: true,
                      onTap: () {
                        final rootContext = Navigator.of(
                          context,
                          rootNavigator: true,
                        ).context;
                        Navigator.pop(context);
                        confirmDeleteDownloadGroup(rootContext, ref, group);
                      },
                    ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

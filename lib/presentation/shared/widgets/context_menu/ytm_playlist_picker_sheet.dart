import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../features/ytm_library/widgets/create_ytm_playlist_dialog.dart';
import '../../../providers/action_feedback_provider.dart';
import '../../../providers/connectivity_provider.dart';
import '../../../providers/music_repository_provider.dart';
import '../../../providers/ytm_library_notifier.dart';
import '../empty_state_widget.dart';
import '../error_retry_widget.dart';
import '../ytm_logo_icon.dart';
import 'action_tiles.dart';
import 'context_menu_presenter.dart';

/// Opens a picker to add [videoId] to one of the user's YT Music playlists.
Future<void> showYtmPlaylistPicker(
  BuildContext context, {
  required String videoId,
}) {
  return presentContextMenu(context, YtmPlaylistPickerSheet(videoId: videoId));
}

class YtmPlaylistPickerSheet extends ConsumerWidget {
  final String videoId;

  const YtmPlaylistPickerSheet({super.key, required this.videoId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final isOffline = ref.watch(isOfflineProvider);
    final targetsAsync = ref.watch(ytmPlaylistTargetsProvider(videoId));

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                YtmLogoIcon(size: 20, color: cs.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.ytmAddToPlaylist,
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          ActionTile(
            icon: LucideIcons.plus,
            label: l10n.ytmNewPlaylist,
            enabled: !isOffline,
            onTap: () {
              Navigator.pop(context);
              unawaited(
                CreateYtmPlaylistDialog.showCreate(
                  context,
                  initialVideoIds: [videoId],
                ),
              );
            },
          ),
          Flexible(
            child: targetsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, _) => ErrorRetryWidget(
                message: l10n.ytmActionFailed,
                onRetry: () =>
                    ref.invalidate(ytmPlaylistTargetsProvider(videoId)),
              ),
              data: (targets) {
                if (targets.isEmpty) {
                  return EmptyStateWidget(
                    icon: LucideIcons.listMusic,
                    title: l10n.ytmEmptyTitle,
                  );
                }
                return ListView.builder(
                  shrinkWrap: true,
                  itemCount: targets.length,
                  itemBuilder: (context, index) {
                    final target = targets[index];
                    return ActionTile(
                      icon: target.containsVideo
                          ? LucideIcons.check
                          : LucideIcons.listPlus,
                      label: target.title,
                      enabled: !isOffline,
                      onTap: () async {
                        final notifier = ref.read(
                          ytmLibraryActionsProvider.notifier,
                        );
                        final feedback = ref.read(
                          actionFeedbackProvider.notifier,
                        );
                        var ok = false;
                        var msg = l10n.ytmActionFailed;

                        if (target.containsVideo) {
                          try {
                            final videos = await ref
                                .read(musicRepositoryProvider)
                                .getPlaylistVideos(target.playlistId);
                            String? setVideoId;
                            for (final v in videos) {
                              if (v.videoId == videoId &&
                                  v.setVideoId != null &&
                                  v.setVideoId!.isNotEmpty) {
                                setVideoId = v.setVideoId;
                                break;
                              }
                            }
                            if (setVideoId != null) {
                              ok = await notifier.removeVideoFromPlaylist(
                                target.playlistId,
                                setVideoId: setVideoId,
                                videoId: videoId,
                              );
                              if (ok) msg = l10n.ytmRemovedFromPlaylist;
                            }
                          } catch (_) {
                            ok = false;
                          }
                        } else {
                          ok = await notifier.addVideosToPlaylist(
                            target.playlistId,
                            [videoId],
                          );
                          if (ok) msg = l10n.ytmAddedToPlaylist;
                        }
                        if (!context.mounted) return;
                        feedback.report(
                          msg,
                          kind: ok ? FeedbackKind.confirm : FeedbackKind.error,
                        );
                        Navigator.pop(context);
                      },
                    );
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

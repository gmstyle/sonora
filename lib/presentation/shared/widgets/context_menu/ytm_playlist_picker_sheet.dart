import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../features/ytm_library/widgets/create_ytm_playlist_dialog.dart';
import '../../../providers/action_feedback_provider.dart';
import '../../../providers/connectivity_provider.dart';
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

class YtmPlaylistPickerSheet extends ConsumerStatefulWidget {
  final String videoId;

  const YtmPlaylistPickerSheet({super.key, required this.videoId});

  @override
  ConsumerState<YtmPlaylistPickerSheet> createState() =>
      _YtmPlaylistPickerSheetState();
}

class _YtmPlaylistPickerSheetState
    extends ConsumerState<YtmPlaylistPickerSheet> {
  String? _busyPlaylistId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final isOffline = ref.watch(isOfflineProvider);
    final targetsAsync = ref.watch(ytmPlaylistTargetsProvider(widget.videoId));
    final isBusy = _busyPlaylistId != null;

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
            enabled: !isOffline && !isBusy,
            onTap: () {
              Navigator.pop(context);
              unawaited(
                CreateYtmPlaylistDialog.showCreate(
                  context,
                  initialVideoIds: [widget.videoId],
                ),
              );
            },
          ),
          Flexible(
            child: targetsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  heightFactor: 1,
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (_, _) => ErrorRetryWidget(
                message: l10n.ytmActionFailed,
                shrinkWrap: true,
                onRetry: () =>
                    ref.invalidate(ytmPlaylistTargetsProvider(widget.videoId)),
              ),
              data: (targets) {
                if (targets.isEmpty) {
                  return EmptyStateWidget(
                    icon: LucideIcons.listMusic,
                    title: l10n.ytmEmptyTitle,
                    shrinkWrap: true,
                  );
                }
                return ListView.builder(
                  shrinkWrap: true,
                  itemCount: targets.length,
                  itemBuilder: (context, index) {
                    final target = targets[index];
                    final isRowBusy = _busyPlaylistId == target.playlistId;
                    return ActionTile(
                      icon: target.containsVideo
                          ? LucideIcons.check
                          : LucideIcons.listPlus,
                      leading: isRowBusy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : null,
                      label: target.title,
                      enabled: !isOffline && !isBusy,
                      onTap: () async {
                        if (_busyPlaylistId != null) return;
                        setState(() => _busyPlaylistId = target.playlistId);

                        final notifier = ref.read(
                          ytmLibraryActionsProvider.notifier,
                        );
                        final feedback = ref.read(
                          actionFeedbackProvider.notifier,
                        );
                        var ok = false;
                        var msg = l10n.ytmActionFailed;

                        try {
                          if (target.containsVideo) {
                            ok = await notifier.removeVideoByIdFromPlaylist(
                              target.playlistId,
                              widget.videoId,
                            );
                            if (ok) msg = l10n.ytmRemovedFromPlaylist;
                          } else {
                            ok = await notifier.addVideosToPlaylist(
                              target.playlistId,
                              [widget.videoId],
                            );
                            if (ok) msg = l10n.ytmAddedToPlaylist;
                          }
                        } finally {
                          if (mounted) {
                            setState(() => _busyPlaylistId = null);
                          }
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

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/link/sonora_link.dart';
import '../../../../core/utils/ytm_ids.dart';
import '../../../../domain/usecases/player/start_radio_use_case.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../features/player/player_navigation.dart';
import '../../../features/tv/tv_metrics.dart';
import '../../../features/tv/widgets/tv_focusable.dart';
import '../../../providers/action_feedback_provider.dart';
import '../../../providers/android_tv_provider.dart';
import '../../../providers/download_provider.dart';
import '../../../providers/player_provider.dart';

/// Present [child] as a centered dialog on wide / Android TV, else a sheet.
///
/// TV always uses a centered modal dialog with dark backdrop (`rgba(0,0,0,0.85)`)
/// and an explicit D-pad Close button — leanback D-pad cannot drive bottom sheets.
Future<void> presentContextMenu(BuildContext context, Widget child) {
  final isTv = ProviderScope.containerOf(context).read(isAndroidTvProvider);
  final resetChild = ListTileTheme(
    data: Theme.of(context).listTileTheme,
    child: child,
  );
  if (isTv) {
    return showDialog(
      context: context,
      useRootNavigator: true,
      barrierColor: Colors.black.withValues(alpha: 0.85),
      builder: (dialogCtx) {
        final l10n = AppLocalizations.of(dialogCtx)!;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 410, maxHeight: 500),
            child: Material(
              color: TvColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: TvColors.border),
              ),
              elevation: 16,
              clipBehavior: Clip.antiAlias,
              child: FocusScope(
                autofocus: true,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Flexible(child: resetChild),
                      const SizedBox(height: 6),
                      TvFocusable(
                        onSelect: () => Navigator.of(dialogCtx).pop(),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: TvColors.surfaceButton,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: TvColors.borderSubtle),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            l10n.close,
                            style: Theme.of(dialogCtx).textTheme.labelLarge
                                ?.copyWith(
                                  color: TvColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
  final asDialog = MediaQuery.of(context).size.width >= kExpandedBreakpoint;
  final maxHeight = MediaQuery.sizeOf(context).height * 0.85;
  if (asDialog) {
    return showDialog(
      context: context,
      useRootNavigator: true,
      builder: (_) => Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 420, maxHeight: maxHeight),
          child: Card(
            elevation: 8,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            clipBehavior: Clip.hardEdge,
            child: resetChild,
          ),
        ),
      ),
    );
  }
  return showModalBottomSheet(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    constraints: BoxConstraints(maxHeight: maxHeight),
    builder: (_) => resetChild,
  );
}

/// Share a Sonora link; on Linux copies to clipboard and shows a toast.
Future<void> shareSonoraLinkFromMenu(
  WidgetRef ref,
  BuildContext context, {
  required SonoraLink link,
  String? title,
  String? subtitle,
}) async {
  final feedback = ref.read(actionFeedbackProvider.notifier);
  final copiedMsg = AppLocalizations.of(context)!.linkCopied;
  final result = await shareSonoraLink(link, title: title, subtitle: subtitle);
  if (result == SonoraShareResult.copied) {
    feedback.report(copiedMsg);
  }
}

/// Whether [context] is already showing the entity identified by [paramKey]/[id]
/// (e.g. `artistId` / `albumId` on the current go_router match).
bool isOnEntityPage(BuildContext context, String paramKey, String id) {
  try {
    final current = GoRouterState.of(context).pathParameters[paramKey];
    if (current == null) return false;
    if (paramKey == 'playlistId' || paramKey == 'browseId') {
      return normalizeYtmPlaylistId(current) == normalizeYtmPlaylistId(id);
    }
    return current == id;
  } catch (_) {
    return false;
  }
}

/// Whether an action should appear given [omitActionIds] from a detail header.
bool showAction(Set<String> omitActionIds, String id) =>
    !omitActionIds.contains(id);

/// Close the sheet first, then download using [notifier] captured while mounted.
void enqueueSingleTrackDownload({
  required BuildContext sheetContext,
  required DownloadsNotifier notifier,
  required bool isDownloaded,
  required String videoId,
  required String title,
  required String artist,
  String? artistsJson,
  String? thumbnailUrl,
  bool isExplicit = false,
  bool isVideo = false,
}) {
  final l10n = AppLocalizations.of(sheetContext)!;
  final dialogContext = Navigator.of(sheetContext, rootNavigator: true).context;
  Navigator.pop(sheetContext);

  void start() {
    notifier.startDownload(
      videoId: videoId,
      title: title,
      artist: artist,
      artistsJson: artistsJson,
      thumbnailUrl: thumbnailUrl,
      isExplicit: isExplicit,
      isVideo: isVideo,
    );
  }

  if (!isDownloaded) {
    start();
    return;
  }
  if (!dialogContext.mounted) return;
  showDialog<bool>(
    context: dialogContext,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.alreadyDownloaded),
      content: Text(l10n.alreadyDownloadedConfirm),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(l10n.continueAction),
        ),
      ],
    ),
  ).then((proceed) {
    if (proceed == true) start();
  });
}

/// Closes the active context menu (and any imperative full-player route
/// underneath it) before pushing [location] onto GoRouter.
void pushFromContextMenu(BuildContext context, String location) {
  final router = GoRouter.maybeOf(context);
  final nav = Navigator.of(context);
  final rootNav = Navigator.of(context, rootNavigator: true);

  final fullPlayerRoute =
      activeFullPlayerRoute(rootNav) ?? activeFullPlayerRoute(nav);
  final playerNav = fullPlayerRoute?.navigator;

  if (nav != playerNav && nav.canPop()) {
    nav.pop();
  }

  if (fullPlayerRoute != null && playerNav != null) {
    var poppedPlayer = false;
    playerNav.popUntil((route) {
      if (poppedPlayer) return true;
      if (identical(route, fullPlayerRoute)) {
        poppedPlayer = true;
        return false;
      }
      return route.isFirst;
    });
  } else if (nav.canPop()) {
    nav.pop();
  }

  router?.push(location);
}

/// Closes the context menu (plus any imperative routes pushed above the
/// shell such as playlist detail views) and opens Sonora Ask with [prompt].
void openAskFromContextMenu(BuildContext context, String prompt) {
  final router = GoRouter.maybeOf(context);
  final rootNav = Navigator.of(context, rootNavigator: true);
  final uri = Uri(path: '/ask', queryParameters: {'prompt': prompt}).toString();
  if (Navigator.of(context).canPop()) {
    Navigator.pop(context);
  }
  if (router != null) {
    rootNav.popUntil((route) => route.isFirst);
    router.go(uri);
  }
}

/// Shared song-radio starter used by song and now-playing menus.
Future<void> startSongRadio({
  required String videoId,
  required StartRadioUseCase useCase,
  required PlayerNotifier player,
  required ActionFeedbackNotifier feedback,
  required AppLocalizations l10n,
}) async {
  try {
    final result = await useCase.execute(videoId);
    await player.playNow([result.firstItem]);
    if (result.remaining.isNotEmpty) {
      final pendingItems = useCase.toPendingItems(result.remaining);
      player.addAllToQueue(pendingItems);
    }
  } catch (e) {
    debugPrint('Failed to start radio: $e');
    feedback.report(l10n.failedToStartRadio, kind: FeedbackKind.error);
  }
}

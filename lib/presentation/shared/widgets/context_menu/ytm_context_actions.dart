import 'dart:async';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../features/album/providers/album_provider.dart';
import '../../../features/artist/providers/artist_provider.dart';
import '../../../features/playlist/providers/playlist_provider.dart';
import '../../../features/tv/tv_metrics.dart';
import '../../../features/tv/widgets/tv_focusable.dart';
import '../../../features/ytm_library/widgets/create_ytm_playlist_dialog.dart';
import '../../../providers/action_feedback_provider.dart';
import '../../../providers/android_tv_provider.dart';
import '../../../providers/connectivity_provider.dart';
import '../../../providers/youtube_account_provider.dart';
import '../../../providers/ytm_library_notifier.dart';
import '../detail_affinity_button.dart';
import '../ytm_detail_action_button.dart';
import '../ytm_logo_icon.dart';
import 'action_tiles.dart';
import 'ytm_playlist_picker_sheet.dart';

/// Highlighted container holding YouTube Music actions at the top of a menu.
class _YtmContextBlock extends ConsumerWidget {
  final List<Widget> children;

  const _YtmContextBlock({required this.children});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final isTv = ref.watch(isAndroidTvProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      child: Material(
        color: isTv
            ? TvColors.surfaceCard
            : cs.surfaceContainerHigh.withValues(alpha: 0.65),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isTv
                ? TvColors.border
                : cs.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
                child: Row(
                  children: [
                    YtmLogoIcon(size: 16, color: cs.primary),
                    const SizedBox(width: 8),
                    Text(
                      l10n.ytmSectionTitle,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: isTv
                            ? TvColors.textSecondary
                            : cs.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

/// Song-level YT Music actions rendered as a compact 2-button card
/// (`Like` | `+ Playlist`), with optional inline destructive actions for
/// standalone callers.
class YtmSongContextActions extends ConsumerWidget {
  final String videoId;
  final String? ytmPlaylistId;
  final String? ytmSetVideoId;
  final String? ytmHistoryFeedbackToken;
  final bool isPlayable;
  final bool showDestructive;

  const YtmSongContextActions({
    super.key,
    required this.videoId,
    this.ytmPlaylistId,
    this.ytmSetVideoId,
    this.ytmHistoryFeedbackToken,
    this.isPlayable = true,
    this.showDestructive = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(youtubeAccountProvider).signedIn) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final isTv = ref.watch(isAndroidTvProvider);
    final isOffline = ref.watch(isOfflineProvider);
    final isLiked = resolveYtmSongLiked(ref, videoId, isOffline: isOffline);
    final enabled = !isOffline && isPlayable;

    return _YtmContextBlock(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
          child: Row(
            children: [
              Expanded(
                child: _YtmCompactButton(
                  icon: isLiked
                      ? DetailAffinityButton.likeActive
                      : DetailAffinityButton.likeIdle,
                  label: isLiked ? l10n.liked : l10n.like,
                  tooltip: isLiked ? l10n.ytmRemoveLike : l10n.ytmLikeSong,
                  isActive: isLiked,
                  enabled: enabled,
                  isTv: isTv,
                  cs: cs,
                  onTap: () {
                    final nextStatus = isLiked
                        ? LikeStatus.indifferent
                        : LikeStatus.like;
                    final notifier = ref.read(
                      ytmLibraryActionsProvider.notifier,
                    );
                    final feedback = ref.read(actionFeedbackProvider.notifier);
                    Navigator.pop(context);
                    unawaited(() async {
                      final ok = await notifier.rateSong(videoId, nextStatus);
                      feedback.report(
                        ok
                            ? (nextStatus == LikeStatus.like
                                  ? l10n.ytmSongLiked
                                  : l10n.ytmSongUnliked)
                            : l10n.ytmActionFailed,
                        kind: ok ? FeedbackKind.confirm : FeedbackKind.error,
                      );
                    }());
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _YtmCompactButton(
                  icon: LucideIcons.listPlus,
                  label: l10n.quickActionPlaylist,
                  tooltip: l10n.ytmAddToPlaylist,
                  isActive: false,
                  enabled: enabled,
                  isTv: isTv,
                  cs: cs,
                  onTap: () {
                    Navigator.pop(context);
                    unawaited(showYtmPlaylistPicker(context, videoId: videoId));
                  },
                ),
              ),
            ],
          ),
        ),
        if (showDestructive)
          YtmSongDestructiveActions(
            videoId: videoId,
            ytmPlaylistId: ytmPlaylistId,
            ytmSetVideoId: ytmSetVideoId,
            ytmHistoryFeedbackToken: ytmHistoryFeedbackToken,
          ),
      ],
    );
  }
}

class _YtmCompactButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String tooltip;
  final bool isActive;
  final bool enabled;
  final bool isTv;
  final ColorScheme cs;
  final VoidCallback onTap;

  const _YtmCompactButton({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.isActive,
    required this.enabled,
    required this.isTv,
    required this.cs,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isActive && enabled
        ? cs.primary.withValues(alpha: 0.16)
        : (isTv ? TvColors.surface : cs.surfaceContainer);
    final borderColor = isActive && enabled
        ? cs.primary
        : (isTv
              ? TvColors.borderFaint
              : cs.outlineVariant.withValues(alpha: 0.45));
    final fg = isActive && enabled
        ? cs.primary
        : (isTv ? TvColors.textPrimary : cs.onSurface);

    final row = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 15, color: fg),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: fg, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );

    final content = Opacity(
      opacity: enabled ? 1.0 : 0.42,
      child: isTv
          ? TvFocusable(
              onSelect: enabled ? onTap : null,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child: row,
              ),
            )
          : Material(
              color: bg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: borderColor),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: enabled ? onTap : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  child: row,
                ),
              ),
            ),
    );
    return Tooltip(message: tooltip, child: content);
  }
}

/// Contextual destructive YT Music actions (`Remove from playlist` /
/// `Remove from history`) intended for the bottom section of a song menu.
class YtmSongDestructiveActions extends ConsumerWidget {
  final String videoId;
  final String? ytmPlaylistId;
  final String? ytmSetVideoId;
  final String? ytmHistoryFeedbackToken;

  const YtmSongDestructiveActions({
    super.key,
    required this.videoId,
    this.ytmPlaylistId,
    this.ytmSetVideoId,
    this.ytmHistoryFeedbackToken,
  });

  static bool hasActions({
    required bool signedIn,
    String? ytmPlaylistId,
    String? ytmSetVideoId,
    String? ytmHistoryFeedbackToken,
  }) {
    if (!signedIn) return false;
    final canRemoveFromPlaylist =
        ytmPlaylistId != null &&
        ytmSetVideoId != null &&
        ytmSetVideoId.isNotEmpty;
    final canRemoveFromHistory =
        ytmHistoryFeedbackToken != null && ytmHistoryFeedbackToken.isNotEmpty;
    return canRemoveFromPlaylist || canRemoveFromHistory;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(youtubeAccountProvider).signedIn;
    if (!hasActions(
      signedIn: signedIn,
      ytmPlaylistId: ytmPlaylistId,
      ytmSetVideoId: ytmSetVideoId,
      ytmHistoryFeedbackToken: ytmHistoryFeedbackToken,
    )) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context)!;
    final isOffline = ref.watch(isOfflineProvider);
    final canRemoveFromPlaylist =
        ytmPlaylistId != null &&
        ytmSetVideoId != null &&
        ytmSetVideoId!.isNotEmpty;
    final canRemoveFromHistory =
        ytmHistoryFeedbackToken != null && ytmHistoryFeedbackToken!.isNotEmpty;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (canRemoveFromPlaylist)
          ActionTile(
            icon: LucideIcons.trash2,
            label: l10n.ytmRemoveFromPlaylist,
            enabled: !isOffline,
            destructive: true,
            onTap: () {
              final notifier = ref.read(ytmLibraryActionsProvider.notifier);
              final feedback = ref.read(actionFeedbackProvider.notifier);
              Navigator.pop(context);
              unawaited(() async {
                final ok = await notifier.removeVideoFromPlaylist(
                  ytmPlaylistId!,
                  setVideoId: ytmSetVideoId!,
                  videoId: videoId,
                );
                feedback.report(
                  ok ? l10n.ytmRemovedFromPlaylist : l10n.ytmActionFailed,
                  kind: ok ? FeedbackKind.confirm : FeedbackKind.error,
                );
              }());
            },
          ),
        if (canRemoveFromHistory)
          ActionTile(
            icon: LucideIcons.trash2,
            label: l10n.ytmRemoveFromHistory,
            enabled: !isOffline,
            destructive: true,
            onTap: () {
              final notifier = ref.read(ytmLibraryActionsProvider.notifier);
              final feedback = ref.read(actionFeedbackProvider.notifier);
              Navigator.pop(context);
              unawaited(() async {
                final ok = await notifier.removeHistoryItem(
                  ytmHistoryFeedbackToken!,
                );
                feedback.report(
                  ok ? l10n.ytmRemovedFromHistory : l10n.ytmActionFailed,
                  kind: ok ? FeedbackKind.confirm : FeedbackKind.error,
                );
              }());
            },
          ),
      ],
    );
  }
}

/// Artist Subscribe / Unsubscribe action on YouTube Music.
class YtmArtistContextActions extends ConsumerWidget {
  final String artistId;
  final bool? initialSubscribed;

  const YtmArtistContextActions({
    super.key,
    required this.artistId,
    this.initialSubscribed,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(youtubeAccountProvider).signedIn) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context)!;
    final isOffline = ref.watch(isOfflineProvider);
    final cachedArtist = ref.watch(artistProvider(artistId)).asData?.value;
    final actions = ref.watch(ytmLibraryActionsProvider);
    final cachedChannelId = cachedArtist?.channelId;
    final optimistic =
        actions.artistSubscribed(artistId) ??
        (cachedChannelId != null && cachedChannelId.isNotEmpty
            ? actions.artistSubscribed(cachedChannelId)
            : null);
    final isSubscribed =
        optimistic ?? initialSubscribed ?? cachedArtist?.isSubscribed ?? false;

    return _YtmContextBlock(
      children: [
        ActionTile(
          icon: isSubscribed
              ? DetailAffinityButton.followActive
              : DetailAffinityButton.followIdle,
          label: isSubscribed
              ? l10n.ytmUnsubscribeArtist
              : l10n.ytmSubscribeArtist,
          enabled: !isOffline,
          onTap: () {
            final nextSubscribed = !isSubscribed;
            final notifier = ref.read(ytmLibraryActionsProvider.notifier);
            final feedback = ref.read(actionFeedbackProvider.notifier);
            final artistFuture =
                (cachedChannelId == null || cachedChannelId.isEmpty)
                ? ref.read(artistProvider(artistId).future)
                : null;
            Navigator.pop(context);
            unawaited(() async {
              String? resolvedChannelId = cachedChannelId;
              if ((resolvedChannelId == null || resolvedChannelId.isEmpty) &&
                  artistFuture != null) {
                try {
                  resolvedChannelId = (await artistFuture).channelId;
                } catch (e) {
                  debugPrint(
                    'YtmArtistContextActions channelId lookup failed: $e',
                  );
                }
              }
              final ok = await notifier.setArtistSubscription(
                artistId,
                subscribed: nextSubscribed,
                channelId: resolvedChannelId,
              );
              feedback.report(
                ok
                    ? (nextSubscribed
                          ? l10n.ytmArtistSubscribed
                          : l10n.ytmArtistUnsubscribed)
                    : l10n.ytmActionFailed,
                kind: ok ? FeedbackKind.confirm : FeedbackKind.error,
              );
            }());
          },
        ),
      ],
    );
  }
}

/// Album Save / Remove action on YouTube Music.
class YtmAlbumContextActions extends ConsumerWidget {
  final String albumId;
  final String? ytmPlaylistId;
  final bool? initialSaved;

  const YtmAlbumContextActions({
    super.key,
    required this.albumId,
    this.ytmPlaylistId,
    this.initialSaved,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(youtubeAccountProvider).signedIn) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context)!;
    final isOffline = ref.watch(isOfflineProvider);
    final cachedAlbum = ref.watch(albumProvider(albumId)).asData?.value;
    final resolvedPlaylistId = ytmPlaylistId ?? cachedAlbum?.playlistId;
    final optimistic =
        resolvedPlaylistId != null && resolvedPlaylistId.isNotEmpty
        ? ref
              .watch(ytmLibraryActionsProvider)
              .collectionSaved(resolvedPlaylistId)
        : null;
    final isSaved = optimistic ?? initialSaved ?? cachedAlbum?.isSaved ?? false;

    return _YtmContextBlock(
      children: [
        ActionTile(
          icon: isSaved
              ? DetailAffinityButton.likeActive
              : DetailAffinityButton.likeIdle,
          label: isSaved ? l10n.ytmRemoveAlbum : l10n.ytmSaveAlbum,
          enabled: !isOffline,
          onTap: () {
            final nextSaved = !isSaved;
            final notifier = ref.read(ytmLibraryActionsProvider.notifier);
            final feedback = ref.read(actionFeedbackProvider.notifier);
            final albumFuture =
                resolvedPlaylistId != null && resolvedPlaylistId.isNotEmpty
                ? Future.value(resolvedPlaylistId)
                : ref
                      .read(albumProvider(albumId).future)
                      .then((a) => a.playlistId);
            Navigator.pop(context);
            unawaited(() async {
              try {
                final pid = await albumFuture;
                final ok = await notifier.rateCollection(
                  pid,
                  nextSaved ? LikeStatus.like : LikeStatus.indifferent,
                );
                feedback.report(
                  ok
                      ? (nextSaved
                            ? l10n.ytmSavedToLibrary
                            : l10n.ytmRemovedFromLibrary)
                      : l10n.ytmActionFailed,
                  kind: ok ? FeedbackKind.confirm : FeedbackKind.error,
                );
              } catch (e, st) {
                debugPrint('YtmAlbumContextActions failed: $e\n$st');
                feedback.report(l10n.ytmActionFailed, kind: FeedbackKind.error);
              }
            }());
          },
        ),
      ],
    );
  }
}

/// Playlist Save/Remove or Rename/Delete actions on YouTube Music.
class YtmPlaylistContextActions extends ConsumerWidget {
  final String playlistId;
  final String name;
  final bool? initialSaved;
  final bool? isEditable;
  final bool popDetailOnDelete;

  const YtmPlaylistContextActions({
    super.key,
    required this.playlistId,
    required this.name,
    this.initialSaved,
    this.isEditable,
    this.popDetailOnDelete = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(youtubeAccountProvider).signedIn ||
        isYtmSystemPlaylistId(playlistId)) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context)!;
    final isOffline = ref.watch(isOfflineProvider);
    final playlistAsync = ref.watch(playlistProvider(playlistId));
    if (isEditable == null && playlistAsync.isLoading && !isOffline) {
      return const _YtmContextBlock(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(
              heightFactor: 1,
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
        ],
      );
    }
    final cached = playlistAsync.asData?.value;
    final editable = isEditable ?? cached?.isEditable ?? false;

    if (editable) {
      return _YtmContextBlock(
        children: [
          ActionTile(
            icon: LucideIcons.pencil,
            label: l10n.ytmEditPlaylist,
            enabled: !isOffline,
            onTap: () {
              Navigator.pop(context);
              unawaited(
                CreateYtmPlaylistDialog.showEdit(
                  context,
                  playlistId: playlistId,
                  initialTitle: cached?.name ?? name,
                  initialDescription: cached?.description,
                  initialPrivacy: cached?.privacy,
                ),
              );
            },
          ),
          ActionTile(
            icon: LucideIcons.trash2,
            label: l10n.ytmDeletePlaylist,
            enabled: !isOffline,
            onTap: () {
              Navigator.pop(context);
              unawaited(
                confirmAndDeleteYtmPlaylist(
                  context,
                  ref,
                  playlistId: playlistId,
                  popOnDelete: popDetailOnDelete,
                ),
              );
            },
          ),
        ],
      );
    }

    final optimistic = ref
        .watch(ytmLibraryActionsProvider)
        .collectionSaved(playlistId);
    final isSaved = optimistic ?? initialSaved ?? cached?.isSaved ?? false;

    return _YtmContextBlock(
      children: [
        ActionTile(
          icon: isSaved
              ? DetailAffinityButton.likeActive
              : DetailAffinityButton.likeIdle,
          label: isSaved ? l10n.ytmRemovePlaylist : l10n.ytmSavePlaylist,
          enabled: !isOffline,
          onTap: () {
            final nextSaved = !isSaved;
            final notifier = ref.read(ytmLibraryActionsProvider.notifier);
            final feedback = ref.read(actionFeedbackProvider.notifier);
            Navigator.pop(context);
            unawaited(() async {
              final ok = await notifier.rateCollection(
                playlistId,
                nextSaved ? LikeStatus.like : LikeStatus.indifferent,
              );
              feedback.report(
                ok
                    ? (nextSaved
                          ? l10n.ytmSavedToLibrary
                          : l10n.ytmRemovedFromLibrary)
                    : l10n.ytmActionFailed,
                kind: ok ? FeedbackKind.confirm : FeedbackKind.error,
              );
            }());
          },
        ),
      ],
    );
  }
}

/// Podcast Save / Remove action on YouTube Music.
class YtmPodcastContextActions extends ConsumerWidget {
  final String browseId;

  const YtmPodcastContextActions({super.key, required this.browseId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(youtubeAccountProvider).signedIn) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context)!;
    final isOffline = ref.watch(isOfflineProvider);
    final isSaved =
        ref.watch(ytmLibraryActionsProvider).collectionSaved(browseId) ?? false;

    return _YtmContextBlock(
      children: [
        ActionTile(
          icon: isSaved
              ? DetailAffinityButton.bookmarkActive
              : DetailAffinityButton.bookmarkIdle,
          label: isSaved ? l10n.ytmRemovePodcast : l10n.ytmSavePodcast,
          enabled: !isOffline,
          onTap: () {
            final nextSaved = !isSaved;
            final notifier = ref.read(ytmLibraryActionsProvider.notifier);
            final feedback = ref.read(actionFeedbackProvider.notifier);
            Navigator.pop(context);
            unawaited(() async {
              final ok = await notifier.rateCollection(
                browseId,
                nextSaved ? LikeStatus.like : LikeStatus.indifferent,
              );
              feedback.report(
                ok
                    ? (nextSaved
                          ? l10n.ytmSavedToLibrary
                          : l10n.ytmRemovedFromLibrary)
                    : l10n.ytmActionFailed,
                kind: ok ? FeedbackKind.confirm : FeedbackKind.error,
              );
            }());
          },
        ),
      ],
    );
  }
}

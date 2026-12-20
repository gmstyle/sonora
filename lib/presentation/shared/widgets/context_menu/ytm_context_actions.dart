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

/// Song-level YT Music actions (Like, Add to YTM playlist, optional Remove).
class YtmSongContextActions extends ConsumerWidget {
  final String videoId;
  final String? ytmPlaylistId;
  final String? ytmSetVideoId;
  final String? ytmHistoryFeedbackToken;
  final bool isPlayable;

  const YtmSongContextActions({
    super.key,
    required this.videoId,
    this.ytmPlaylistId,
    this.ytmSetVideoId,
    this.ytmHistoryFeedbackToken,
    this.isPlayable = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(youtubeAccountProvider).signedIn) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context)!;
    final isOffline = ref.watch(isOfflineProvider);
    final isLiked = resolveYtmSongLiked(ref, videoId, isOffline: isOffline);
    final canRemoveFromPlaylist =
        ytmPlaylistId != null &&
        ytmSetVideoId != null &&
        ytmSetVideoId!.isNotEmpty;
    final canRemoveFromHistory =
        ytmHistoryFeedbackToken != null && ytmHistoryFeedbackToken!.isNotEmpty;

    return _YtmContextBlock(
      children: [
        ActionTile(
          icon: isLiked
              ? DetailAffinityButton.likeActive
              : DetailAffinityButton.likeIdle,
          label: isLiked ? l10n.ytmRemoveLike : l10n.ytmLikeSong,
          enabled: !isOffline && isPlayable,
          onTap: () {
            final nextStatus = isLiked
                ? LikeStatus.indifferent
                : LikeStatus.like;
            final notifier = ref.read(ytmLibraryActionsProvider.notifier);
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
        ActionTile(
          icon: LucideIcons.listPlus,
          label: l10n.ytmAddToPlaylist,
          enabled: !isOffline && isPlayable,
          onTap: () {
            Navigator.pop(context);
            unawaited(showYtmPlaylistPicker(context, videoId: videoId));
          },
        ),
        if (canRemoveFromPlaylist)
          ActionTile(
            icon: LucideIcons.trash2,
            label: l10n.ytmRemoveFromPlaylist,
            enabled: !isOffline,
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
    final optimistic = ref
        .watch(ytmLibraryActionsProvider)
        .artistSubscribed(artistId);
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
            Navigator.pop(context);
            unawaited(() async {
              final ok = await notifier.setArtistSubscription(
                artistId,
                subscribed: nextSubscribed,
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

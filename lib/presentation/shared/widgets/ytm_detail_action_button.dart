import 'dart:async';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../features/album/providers/album_provider.dart';
import '../../features/artist/providers/artist_provider.dart';
import '../../features/playlist/providers/playlist_provider.dart';
import '../../features/ytm_library/widgets/create_ytm_playlist_dialog.dart';
import '../../providers/action_feedback_provider.dart';
import '../../providers/connectivity_provider.dart';
import '../../providers/youtube_account_provider.dart';
import '../../providers/ytm_library_notifier.dart';
import 'context_menu/song_full_provider.dart';
import 'context_menu/ytm_playlist_picker_sheet.dart';
import 'ytm_logo_icon.dart';

/// Resolves whether [videoId] is currently liked on YouTube Music, preferring
/// optimistic/in-session mutations and falling back to [songFullProvider] when online.
bool resolveYtmSongLiked(
  WidgetRef ref,
  String videoId, {
  required bool isOffline,
}) {
  final sessionOverride = ref
      .watch(ytmLibraryActionsProvider)
      .songLiked(videoId);
  if (sessionOverride != null) return sessionOverride;
  if (isOffline) return false;
  return ref.watch(songFullProvider(videoId)).asData?.value.likeStatus ==
      LikeStatus.like;
}

/// Shared delete confirmation flow for an owned YouTube Music playlist.
Future<void> confirmAndDeleteYtmPlaylist(
  BuildContext context,
  WidgetRef ref, {
  required String playlistId,
  bool popOnDelete = false,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final router = GoRouter.maybeOf(context);
  final nav = Navigator.of(context);
  final rootNav = Navigator.of(context, rootNavigator: true);
  final notifier = ref.read(ytmLibraryActionsProvider.notifier);
  final feedback = ref.read(actionFeedbackProvider.notifier);

  final confirm = await showDialog<bool>(
    context: rootNav.context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.ytmDeletePlaylist),
      content: Text(l10n.ytmDeletePlaylistConfirm),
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

  final ok = await notifier.deletePlaylist(playlistId);
  feedback.report(
    ok ? l10n.ytmPlaylistDeleted : l10n.ytmActionFailed,
    kind: ok ? FeedbackKind.confirm : FeedbackKind.error,
  );
  if (ok && popOnDelete) {
    if (router != null && router.canPop()) {
      router.pop();
    } else if (nav.mounted && nav.canPop()) {
      nav.pop();
    } else if (rootNav.canPop()) {
      rootNav.pop();
    }
  }
}

enum _YtmEntityKind { artist, album, playlist, podcast }

/// Compact YouTube Music status/action button for [DetailActionsBar].
class YtmDetailActionButton extends ConsumerWidget {
  final _YtmEntityKind _kind;
  final String entityId;
  final String? ytmPlaylistId;
  final String? name;
  final String? description;
  final PlaylistPrivacy? privacy;
  final bool? initialActive;
  final bool isEditable;

  const YtmDetailActionButton.artist({
    super.key,
    required String artistId,
    bool? initialSubscribed,
  }) : _kind = _YtmEntityKind.artist,
       entityId = artistId,
       ytmPlaylistId = null,
       name = null,
       description = null,
       privacy = null,
       initialActive = initialSubscribed,
       isEditable = false;

  const YtmDetailActionButton.album({
    super.key,
    required String albumId,
    required String playlistId,
    bool? initialSaved,
  }) : _kind = _YtmEntityKind.album,
       entityId = albumId,
       ytmPlaylistId = playlistId,
       name = null,
       description = null,
       privacy = null,
       initialActive = initialSaved,
       isEditable = false;

  const YtmDetailActionButton.playlist({
    super.key,
    required String playlistId,
    required this.name,
    this.description,
    this.privacy,
    bool? initialSaved,
    this.isEditable = false,
  }) : _kind = _YtmEntityKind.playlist,
       entityId = playlistId,
       ytmPlaylistId = playlistId,
       initialActive = initialSaved;

  const YtmDetailActionButton.podcast({super.key, required String browseId})
    : _kind = _YtmEntityKind.podcast,
      entityId = browseId,
      ytmPlaylistId = browseId,
      name = null,
      description = null,
      privacy = null,
      initialActive = null,
      isEditable = false;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(youtubeAccountProvider).signedIn) {
      return const SizedBox.shrink();
    }
    if (_kind == _YtmEntityKind.playlist && isYtmSystemPlaylistId(entityId)) {
      return const SizedBox.shrink();
    }

    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final isOffline = ref.watch(isOfflineProvider);
    final actions = ref.watch(ytmLibraryActionsProvider);

    if (_kind == _YtmEntityKind.playlist && isEditable) {
      return PopupMenuButton<String>(
        enabled: !isOffline,
        tooltip: l10n.ytmSectionTitle,
        icon: YtmLogoIcon(
          size: 18,
          filled: true,
          color: isOffline ? cs.onSurface.withValues(alpha: 0.38) : cs.primary,
        ),
        onSelected: (choice) {
          if (choice == 'edit') {
            unawaited(
              CreateYtmPlaylistDialog.showEdit(
                context,
                playlistId: entityId,
                initialTitle: name ?? '',
                initialDescription: description,
                initialPrivacy: privacy,
              ),
            );
          } else if (choice == 'delete') {
            unawaited(
              confirmAndDeleteYtmPlaylist(
                context,
                ref,
                playlistId: entityId,
                popOnDelete: true,
              ),
            );
          }
        },
        itemBuilder: (_) => [
          PopupMenuItem<String>(
            value: 'edit',
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: const Icon(LucideIcons.pencil, size: 18),
              title: Text(l10n.ytmEditPlaylist),
            ),
          ),
          PopupMenuItem<String>(
            value: 'delete',
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: Icon(LucideIcons.trash2, size: 18, color: cs.error),
              title: Text(
                l10n.ytmDeletePlaylist,
                style: TextStyle(color: cs.error),
              ),
            ),
          ),
        ],
      );
    }

    final isActive = switch (_kind) {
      _YtmEntityKind.artist =>
        actions.artistSubscribed(entityId) ??
            initialActive ??
            ref.watch(artistProvider(entityId)).asData?.value.isSubscribed ??
            false,
      _YtmEntityKind.album =>
        (ytmPlaylistId != null && ytmPlaylistId!.isNotEmpty
                ? actions.collectionSaved(ytmPlaylistId!)
                : null) ??
            initialActive ??
            ref.watch(albumProvider(entityId)).asData?.value.isSaved ??
            false,
      _YtmEntityKind.playlist =>
        actions.collectionSaved(entityId) ??
            initialActive ??
            ref.watch(playlistProvider(entityId)).asData?.value.isSaved ??
            false,
      _YtmEntityKind.podcast => actions.collectionSaved(entityId) ?? false,
    };

    final tooltip = switch (_kind) {
      _YtmEntityKind.artist =>
        isActive ? l10n.ytmUnsubscribeArtist : l10n.ytmSubscribeArtist,
      _YtmEntityKind.album =>
        isActive ? l10n.ytmRemoveAlbum : l10n.ytmSaveAlbum,
      _YtmEntityKind.playlist =>
        isActive ? l10n.ytmRemovePlaylist : l10n.ytmSavePlaylist,
      _YtmEntityKind.podcast =>
        isActive ? l10n.ytmRemovePodcast : l10n.ytmSavePodcast,
    };

    final glyphColor = isOffline
        ? cs.onSurface.withValues(alpha: 0.38)
        : isActive
        ? cs.primary
        : cs.onSurfaceVariant;

    return IconButton(
      tooltip: tooltip,
      onPressed: isOffline
          ? null
          : () => unawaited(_toggle(context, ref, l10n, !isActive)),
      icon: YtmLogoIcon(size: 18, filled: isActive, color: glyphColor),
      style: IconButton.styleFrom(
        minimumSize: const Size(36, 36),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    bool nextActive,
  ) async {
    final notifier = ref.read(ytmLibraryActionsProvider.notifier);
    final feedback = ref.read(actionFeedbackProvider.notifier);

    bool ok;
    String successMsg;
    if (_kind == _YtmEntityKind.artist) {
      ok = await notifier.setArtistSubscription(
        entityId,
        subscribed: nextActive,
      );
      successMsg = nextActive
          ? l10n.ytmArtistSubscribed
          : l10n.ytmArtistUnsubscribed;
    } else {
      var targetId = ytmPlaylistId ?? entityId;
      if (_kind == _YtmEntityKind.album && targetId.isEmpty) {
        final album = await ref.read(albumProvider(entityId).future);
        targetId = album.playlistId;
      }
      ok = await notifier.rateCollection(
        targetId,
        nextActive ? LikeStatus.like : LikeStatus.indifferent,
      );
      successMsg = nextActive
          ? l10n.ytmSavedToLibrary
          : l10n.ytmRemovedFromLibrary;
    }

    feedback.report(
      ok ? successMsg : l10n.ytmActionFailed,
      kind: ok ? FeedbackKind.confirm : FeedbackKind.error,
    );
  }
}

/// 1-tap YT Music Like button for Now Playing (long-press opens YTM playlist picker).
class YtmPlayerLikeButton extends ConsumerWidget {
  final String videoId;
  final double iconSize;
  final Color? idleColor;
  final ButtonStyle? style;

  const YtmPlayerLikeButton({
    super.key,
    required this.videoId,
    this.iconSize = 24,
    this.idleColor,
    this.style,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(youtubeAccountProvider).signedIn) {
      return const SizedBox.shrink();
    }

    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final isOffline = ref.watch(isOfflineProvider);
    final isLiked = resolveYtmSongLiked(ref, videoId, isOffline: isOffline);

    final color = isOffline
        ? cs.onSurface.withValues(alpha: 0.38)
        : isLiked
        ? cs.primary
        : (idleColor ?? cs.onSurfaceVariant);

    void openPicker() =>
        unawaited(showYtmPlaylistPicker(context, videoId: videoId));

    return GestureDetector(
      onLongPress: isOffline ? null : openPicker,
      onSecondaryTap: isOffline ? null : openPicker,
      child: IconButton(
        key: const Key('player-ytm-like-button'),
        style: style,
        tooltip: isLiked ? l10n.ytmRemoveLike : l10n.ytmLikeSong,
        onPressed: isOffline
            ? null
            : () {
                final actions = ref.read(ytmLibraryActionsProvider);
                if (actions.isPending('song:$videoId')) return;
                HapticFeedback.lightImpact();
                final nextStatus = isLiked
                    ? LikeStatus.indifferent
                    : LikeStatus.like;
                final notifier = ref.read(ytmLibraryActionsProvider.notifier);
                final feedback = ref.read(actionFeedbackProvider.notifier);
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
        icon: YtmLogoIcon(size: iconSize, filled: isLiked, color: color),
      ),
    );
  }
}

/// Quick "Add to YT Music playlist" icon button for the Player bottom actions row.
class YtmPlayerPlaylistButton extends ConsumerWidget {
  final String videoId;
  final double iconSize;
  final Color? color;
  final ButtonStyle? style;

  const YtmPlayerPlaylistButton({
    super.key,
    required this.videoId,
    this.iconSize = 22,
    this.color,
    this.style,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(youtubeAccountProvider).signedIn) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context)!;
    final isOffline = ref.watch(isOfflineProvider);

    return IconButton(
      key: const Key('player-ytm-playlist-button'),
      style: style,
      icon: Icon(LucideIcons.listPlus, size: iconSize),
      color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
      tooltip: l10n.ytmAddToPlaylist,
      onPressed: isOffline
          ? null
          : () => unawaited(showYtmPlaylistPicker(context, videoId: videoId)),
    );
  }
}

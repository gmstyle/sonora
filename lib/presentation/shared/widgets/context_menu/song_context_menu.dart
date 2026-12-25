import 'dart:async';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/extensions/stat_format.dart';
import '../../../../core/link/sonora_link.dart';
import '../../../../core/utils/artists_utils.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../providers/action_feedback_provider.dart';
import '../../../providers/android_tv_provider.dart';
import '../../../providers/connectivity_provider.dart';
import '../../../providers/download_provider.dart';
import '../../../providers/library_notifier.dart';
import '../../../providers/player_provider.dart';
import '../../../providers/start_radio_use_case_provider.dart';
import '../../../providers/youtube_account_provider.dart';
import '../ask_icon.dart';
import '../explicit_badge.dart';
import '../thumbnail_widget.dart';
import 'action_tiles.dart';
import 'context_menu_presenter.dart';
import 'pickers.dart';
import 'song_credits_sheet.dart';
import 'song_full_provider.dart';
import 'ytm_context_actions.dart';

class SongContextMenuSheet extends ConsumerWidget {
  final String videoId;
  final String title;
  final String artist;
  final String? thumbnailUrl;
  final int? duration;
  final bool isVideo;
  final String? albumName;
  final String? artistId;
  final String? albumId;
  final List<ArtistBasic>? artists;
  final String? artistsJson;
  final String? playCount;
  final int? viewCount;
  final bool isExplicit;
  final bool isPlayable;
  final String? ytmPlaylistId;
  final String? ytmSetVideoId;
  final String? ytmHistoryFeedbackToken;
  final VoidCallback? onRemoveFromHistory;
  final VoidCallback? onDeleteDownload;

  const SongContextMenuSheet({
    super.key,
    required this.videoId,
    required this.title,
    required this.artist,
    this.thumbnailUrl,
    this.duration,
    this.isVideo = false,
    this.albumName,
    this.artistId,
    this.albumId,
    this.artists,
    this.artistsJson,
    this.playCount,
    this.viewCount,
    this.isExplicit = false,
    this.isPlayable = true,
    this.ytmPlaylistId,
    this.ytmSetVideoId,
    this.ytmHistoryFeedbackToken,
    this.onRemoveFromHistory,
    this.onDeleteDownload,
  });

  String? _formatStat() {
    if (playCount != null && playCount!.isNotEmpty) {
      return stripYtLabel(playCount);
    }
    if (viewCount != null) return viewCount!.toCompact();
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.read(playerStateProvider.notifier);
    final downloadedIds = ref.watch(downloadedIdsProvider);
    final isDownloaded = downloadedIds.contains(videoId);
    final isOffline = ref.watch(isOfflineProvider);
    final isTv = ref.watch(isAndroidTvProvider);
    final isWide = MediaQuery.sizeOf(context).width >= kExpandedBreakpoint;
    final signedIn = ref.watch(youtubeAccountProvider).signedIn;
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    final songAsync = ref.watch(songFullProvider(videoId));
    final resolvedArtists = resolveArtistsList(
      artists: artists,
      artistsJson: artistsJson,
      artist: artist,
      artistId: artistId,
      enrichment: songAsync.asData?.value.artists,
    );
    final navigable = navigableArtists(resolvedArtists);
    final resolvedArtistId = primaryArtistId(resolvedArtists) ?? artistId;
    final resolvedAlbumId = albumId ?? songAsync.asData?.value.album?.albumId;
    final resolvedArtistsJson =
        artistsJson ?? encodeArtistsJson(resolvedArtists);
    final hasLocalArtistCredits =
        (artists != null && artists!.isNotEmpty) ||
        decodeArtistsJson(artistsJson).isNotEmpty ||
        artistId != null;
    final isLoadingArtists =
        !hasLocalArtistCredits && navigable.isEmpty && songAsync.isLoading;
    final isLoadingAlbum = albumId == null && songAsync.isLoading;
    ref.listen(songFullProvider(videoId), (_, next) {
      if (next is AsyncData &&
          (artistId == null || albumId == null || artistsJson == null)) {
        final data = next.value;
        if (data == null) return;
        final fullId = primaryArtistId(data.artists);
        final fullAlbumId = data.album?.albumId;
        final fullJson = encodeArtistsJson(data.artists);
        if (fullId != null || fullAlbumId != null || fullJson != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!context.mounted) return;
            ref
                .read(libraryNotifierProvider.notifier)
                .updateLikedSongMetadata(
                  videoId,
                  artistId: artistId ?? fullId,
                  albumId: albumId ?? fullAlbumId,
                  artistsJson: artistsJson ?? fullJson,
                );
          });
        }
      }
    });

    final hasYtmDestructive = YtmSongDestructiveActions.hasActions(
      signedIn: signedIn,
      ytmPlaylistId: ytmPlaylistId,
      ytmSetVideoId: ytmSetVideoId,
      ytmHistoryFeedbackToken: ytmHistoryFeedbackToken,
    );
    final hasDestructiveSection =
        hasYtmDestructive ||
        onRemoveFromHistory != null ||
        onDeleteDownload != null;

    void startRadio() {
      final useCase = ref.read(startRadioUseCaseProvider);
      final feedback = ref.read(actionFeedbackProvider.notifier);
      final currentPlayer = player;
      Navigator.pop(context);
      unawaited(
        startSongRadio(
          videoId: videoId,
          useCase: useCase,
          player: currentPlayer,
          feedback: feedback,
          l10n: l10n,
        ),
      );
    }

    void triggerDownload() {
      enqueueSingleTrackDownload(
        sheetContext: context,
        notifier: ref.read(activeDownloadsProvider.notifier),
        isDownloaded: isDownloaded,
        videoId: videoId,
        title: title,
        artist: artist,
        artistsJson: resolvedArtistsJson,
        thumbnailUrl: thumbnailUrl,
        isExplicit: isExplicit,
        isVideo: isVideo,
      );
    }

    void playNext() {
      Navigator.pop(context);
      ref.read(actionFeedbackProvider.notifier).report(l10n.playNext);
      player.playNextVideoId(
        videoId,
        title: title,
        artist: artist,
        thumbnailUrl: thumbnailUrl,
        durationSec: duration,
        isVideo: isVideo,
        isExplicit: isExplicit,
        albumName: albumName,
        artistId: resolvedArtistId,
        albumId: resolvedAlbumId,
      );
    }

    void addToQueue() {
      Navigator.pop(context);
      ref.read(actionFeedbackProvider.notifier).report(l10n.addToQueue);
      player.addToQueueVideoId(
        videoId,
        title: title,
        artist: artist,
        thumbnailUrl: thumbnailUrl,
        durationSec: duration,
        isVideo: isVideo,
        isExplicit: isExplicit,
        albumName: albumName,
        artistId: resolvedArtistId,
        albumId: resolvedAlbumId,
      );
    }

    final quickActions = isPlayable
        ? (isTv
              ? [
                  ContextQuickAction(
                    icon: LucideIcons.play,
                    label: l10n.quickActionPlay,
                    isPrimary: true,
                    onTap: () {
                      Navigator.pop(context);
                      ref
                          .read(actionFeedbackProvider.notifier)
                          .report(l10n.playNow);
                      player.playVideoId(
                        videoId,
                        isVideo: isVideo,
                        isExplicit: isExplicit,
                      );
                    },
                  ),
                  ContextQuickAction(
                    icon: LucideIcons.listVideo,
                    label: l10n.quickActionNext,
                    tooltip: l10n.playNext,
                    onTap: playNext,
                  ),
                  ContextQuickAction(
                    icon: LucideIcons.listMusic,
                    label: l10n.quickActionQueue,
                    tooltip: l10n.addToQueue,
                    onTap: addToQueue,
                  ),
                  ContextQuickAction(
                    icon: LucideIcons.radio,
                    label: l10n.quickActionRadio,
                    tooltip: l10n.startRadio,
                    enabled: !isOffline,
                    onTap: startRadio,
                  ),
                ]
              : [
                  ContextQuickAction(
                    icon: LucideIcons.listVideo,
                    label: l10n.quickActionNext,
                    tooltip: l10n.playNext,
                    onTap: playNext,
                  ),
                  ContextQuickAction(
                    icon: LucideIcons.listMusic,
                    label: l10n.quickActionQueue,
                    tooltip: l10n.addToQueue,
                    onTap: addToQueue,
                  ),
                  ContextQuickAction(
                    icon: LucideIcons.radio,
                    label: l10n.quickActionRadio,
                    tooltip: l10n.startRadio,
                    enabled: !isOffline,
                    onTap: startRadio,
                  ),
                  ContextQuickAction(
                    icon: isDownloaded
                        ? LucideIcons.checkCircle
                        : LucideIcons.download,
                    label: isDownloaded ? l10n.downloaded : l10n.download,
                    isActive: isDownloaded,
                    enabled: !isOffline,
                    onTap: triggerDownload,
                  ),
                ])
        : const <ContextQuickAction>[];

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 10),
            child: Row(
              children: [
                ThumbnailWidget(
                  imageUrl: thumbnailUrl,
                  size: 48,
                  shape: ThumbnailShape.rounded,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            if (isExplicit)
                              WidgetSpan(
                                alignment: PlaceholderAlignment.middle,
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 4),
                                  child: ExplicitBadge(),
                                ),
                              ),
                            TextSpan(
                              text: title,
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        artist,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: cs.onSurfaceVariant),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (_formatStat() != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          _formatStat()!,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: cs.onSurfaceVariant),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                if (!isTv) ...[
                  const SizedBox(width: 6),
                  ContextHeaderLikeButton(
                    videoId: videoId,
                    title: title,
                    artist: artist,
                    thumbnailUrl: thumbnailUrl,
                    artistId: resolvedArtistId,
                    albumId: resolvedAlbumId,
                    artistsJson: resolvedArtistsJson,
                    isVideo: isVideo,
                    isExplicit: isExplicit,
                    duration: duration,
                    isPlayable: isPlayable,
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    icon: const Icon(LucideIcons.share2, size: 17),
                    tooltip: l10n.share,
                    style: IconButton.styleFrom(
                      minimumSize: const Size(36, 36),
                      fixedSize: const Size(36, 36),
                      padding: EdgeInsets.zero,
                      backgroundColor: cs.surfaceContainer,
                      foregroundColor: cs.onSurfaceVariant,
                    ),
                    onPressed: () {
                      final share = shareSonoraLinkFromMenu(
                        ref,
                        context,
                        link: SonoraLink(
                          kind: SonoraLinkKind.track,
                          id: videoId,
                        ),
                        title: title,
                        subtitle: artist,
                      );
                      Navigator.pop(context);
                      unawaited(share);
                    },
                  ),
                  if (isWide) ...[
                    const SizedBox(width: 2),
                    IconButton(
                      icon: const Icon(LucideIcons.x, size: 18),
                      tooltip: l10n.close,
                      onPressed: () => Navigator.pop(context),
                      style: IconButton.styleFrom(
                        minimumSize: const Size(34, 34),
                        fixedSize: const Size(34, 34),
                        padding: EdgeInsets.zero,
                        foregroundColor: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (quickActions.isNotEmpty)
                    ContextQuickActionRow(actions: quickActions),
                  if (isTv)
                    LikeActionTile(
                      videoId: videoId,
                      title: title,
                      artist: artist,
                      thumbnailUrl: thumbnailUrl,
                      artistId: resolvedArtistId,
                      albumId: resolvedAlbumId,
                      artistsJson: resolvedArtistsJson,
                      isVideo: isVideo,
                      isExplicit: isExplicit,
                      duration: duration,
                      isPlayable: isPlayable,
                    ),
                  if (isPlayable)
                    ActionTile(
                      icon: LucideIcons.plus,
                      label: l10n.addToPlaylist,
                      onTap: () {
                        Navigator.pop(context);
                        showPlaylistPicker(
                          context,
                          ref,
                          videoId,
                          title: title,
                          artist: artist,
                          artistsJson: resolvedArtistsJson,
                          thumbnailUrl: thumbnailUrl,
                          isExplicit: isExplicit,
                          duration: duration,
                        );
                      },
                    ),
                  YtmSongContextActions(
                    videoId: videoId,
                    isPlayable: isPlayable,
                    showDestructive: false,
                  ),
                  const ContextMenuSectionDivider(),
                  if (isTv && isPlayable)
                    ActionTile(
                      icon: isDownloaded
                          ? LucideIcons.checkCircle
                          : LucideIcons.download,
                      label: isDownloaded ? l10n.downloaded : l10n.download,
                      enabled: !isOffline,
                      onTap: triggerDownload,
                    ),
                  if (isLoadingArtists)
                    LoadingTile(icon: LucideIcons.user, label: l10n.goToArtist),
                  if (!isLoadingArtists && navigable.length == 1)
                    ActionTile(
                      icon: LucideIcons.user,
                      label: l10n.goToArtist,
                      onTap: () => pushFromContextMenu(
                        context,
                        '/artist/${navigable.first.artistId}',
                      ),
                    ),
                  if (!isLoadingArtists && navigable.length > 1)
                    ActionTile(
                      icon: LucideIcons.users,
                      label: l10n.goToArtists,
                      onTap: () {
                        showArtistPicker(
                          context,
                          navigable,
                          onSelect: (id) =>
                              pushFromContextMenu(context, '/artist/$id'),
                        );
                      },
                    ),
                  if (isLoadingAlbum)
                    LoadingTile(icon: LucideIcons.disc, label: l10n.goToAlbum),
                  if (resolvedAlbumId != null)
                    ActionTile(
                      icon: LucideIcons.disc,
                      label: l10n.goToAlbum,
                      onTap: () => pushFromContextMenu(
                        context,
                        '/album/$resolvedAlbumId',
                      ),
                    ),
                  if (isPlayable && !isTv)
                    ActionTile(
                      leading: const AskIcon(),
                      label: l10n.askContextSimilarSongs,
                      enabled: !isOffline,
                      onTap: () {
                        final prompt = artist.trim().isEmpty
                            ? l10n.askContextSimilarSongPromptNoArtist(title)
                            : l10n.askContextSimilarSongPrompt(title, artist);
                        openAskFromContextMenu(context, prompt);
                      },
                    ),
                  SongCreditsActionTile(
                    videoId: videoId,
                    title: title,
                    artist: artist,
                    thumbnailUrl: thumbnailUrl,
                    isExplicit: isExplicit,
                  ),
                  if (hasDestructiveSection) ...[
                    const ContextMenuSectionDivider(),
                    YtmSongDestructiveActions(
                      videoId: videoId,
                      ytmPlaylistId: ytmPlaylistId,
                      ytmSetVideoId: ytmSetVideoId,
                      ytmHistoryFeedbackToken: ytmHistoryFeedbackToken,
                    ),
                    if (onRemoveFromHistory != null)
                      ActionTile(
                        icon: LucideIcons.trash2,
                        label: l10n.removeFromHistory,
                        destructive: true,
                        onTap: () {
                          Navigator.pop(context);
                          onRemoveFromHistory!();
                        },
                      ),
                    if (onDeleteDownload != null)
                      ActionTile(
                        icon: LucideIcons.trash2,
                        label: l10n.deleteDownload,
                        destructive: true,
                        onTap: () {
                          Navigator.pop(context);
                          onDeleteDownload!();
                        },
                      ),
                  ],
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

import 'dart:async';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/link/sonora_link.dart';
import '../../../../core/utils/artists_utils.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../features/player/widgets/equalizer_panel.dart';
import '../../../features/player/widgets/player_shared_widgets.dart';
import '../../../providers/action_feedback_provider.dart';
import '../../../providers/android_tv_provider.dart';
import '../../../providers/connectivity_provider.dart';
import '../../../providers/download_provider.dart';
import '../../../providers/equalizer_provider.dart';
import '../../../providers/library_notifier.dart';
import '../../../providers/player_provider.dart';
import '../../../providers/start_radio_use_case_provider.dart';
import '../explicit_badge.dart';
import '../thumbnail_widget.dart';
import 'action_tiles.dart';
import 'context_menu_presenter.dart';
import 'pickers.dart';
import 'song_credits_sheet.dart';
import 'song_full_provider.dart';
import 'ytm_context_actions.dart';

class NowPlayingContextMenuSheet extends ConsumerWidget {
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
  final void Function(String artistId) onGoToArtist;
  final void Function(String albumId) onGoToAlbum;
  final bool isExplicit;

  const NowPlayingContextMenuSheet({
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
    required this.onGoToArtist,
    required this.onGoToAlbum,
    this.isExplicit = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.read(playerStateProvider.notifier);
    final downloadedIds = ref.watch(downloadedIdsProvider);
    final isDownloaded = downloadedIds.contains(videoId);
    final isOffline = ref.watch(isOfflineProvider);
    final isTv = ref.watch(isAndroidTvProvider);
    final isWide = MediaQuery.sizeOf(context).width >= kExpandedBreakpoint;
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
      if (next is AsyncData) {
        final data = next.value;
        if (data == null) return;
        final fullId = primaryArtistId(data.artists);
        final fullAlbumId = data.album?.albumId;
        final fullJson = encodeArtistsJson(data.artists);
        if (fullId != null || fullAlbumId != null || fullJson != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            ref
                .read(libraryNotifierProvider.notifier)
                .updateLikedSongMetadata(
                  videoId,
                  artistId: fullId,
                  albumId: fullAlbumId,
                  artistsJson: fullJson,
                );
          });
        }
      }
    });

    final resolvedArtistId = primaryArtistId(resolvedArtists) ?? artistId;
    final eqEnabled = ref.watch(
      equalizerNotifierProvider.select((s) => s.enabled),
    );
    final sleepRemaining = ref.watch(
      playerStateProvider.select((s) => s.sleepTimerRemaining),
    );
    final hasSleepTimer = ref.watch(
      playerStateProvider.select((s) => s.hasSleepTimer),
    );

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
                  if (!isTv)
                    ContextQuickActionRow(
                      actions: [
                        ContextQuickAction(
                          icon: LucideIcons.sliders,
                          label: l10n.equalizer,
                          isActive: eqEnabled,
                          onTap: () {
                            final rootCtx = Navigator.of(
                              context,
                              rootNavigator: true,
                            ).context;
                            Navigator.pop(context);
                            if (rootCtx.mounted) {
                              EqualizerPanel.show(rootCtx);
                            }
                          },
                        ),
                        ContextQuickAction(
                          icon: LucideIcons.timer,
                          label: sleepRemaining != null
                              ? '${sleepRemaining.inMinutes.clamp(1, 999)}m'
                              : l10n.quickActionTimer,
                          tooltip: hasSleepTimer
                              ? l10n.sleepTimerActive
                              : l10n.sleepTimer,
                          isActive: hasSleepTimer,
                          onTap: () {
                            final rootCtx = Navigator.of(
                              context,
                              rootNavigator: true,
                            ).context;
                            Navigator.pop(context);
                            if (rootCtx.mounted) {
                              showPlayerTimerDialog(rootCtx, player);
                            }
                          },
                        ),
                        ContextQuickAction(
                          icon: LucideIcons.share2,
                          label: l10n.share,
                          onTap: () {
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
                      ],
                    ),
                  ContextQuickActionRow(
                    padding: !isTv
                        ? const EdgeInsets.fromLTRB(12, 2, 12, 6)
                        : const EdgeInsets.fromLTRB(12, 10, 12, 6),
                    actions: [
                      ContextQuickAction(
                        icon: LucideIcons.radio,
                        label: l10n.quickActionRadio,
                        tooltip: l10n.startRadio,
                        enabled: !isOffline,
                        onTap: () {
                          final useCase = ref.read(startRadioUseCaseProvider);
                          final feedback = ref.read(
                            actionFeedbackProvider.notifier,
                          );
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
                        },
                      ),
                      ContextQuickAction(
                        icon: isDownloaded
                            ? LucideIcons.checkCircle
                            : LucideIcons.download,
                        label: isDownloaded ? l10n.downloaded : l10n.download,
                        isActive: isDownloaded,
                        enabled: !isOffline,
                        onTap: () {
                          enqueueSingleTrackDownload(
                            sheetContext: context,
                            notifier: ref.read(
                              activeDownloadsProvider.notifier,
                            ),
                            isDownloaded: isDownloaded,
                            videoId: videoId,
                            title: title,
                            artist: artist,
                            artistsJson:
                                artistsJson ??
                                encodeArtistsJson(resolvedArtists),
                            thumbnailUrl: thumbnailUrl,
                            isExplicit: isExplicit,
                            isVideo: isVideo,
                          );
                        },
                      ),
                      ContextQuickAction(
                        icon: LucideIcons.plus,
                        label: l10n.quickActionPlaylist,
                        tooltip: l10n.addToPlaylist,
                        onTap: () {
                          final rootCtx = Navigator.of(
                            context,
                            rootNavigator: true,
                          ).context;
                          Navigator.pop(context);
                          if (rootCtx.mounted) {
                            showPlaylistPicker(
                              rootCtx,
                              ref,
                              videoId,
                              title: title,
                              artist: artist,
                              artistsJson: resolvedArtistsJson,
                              thumbnailUrl: thumbnailUrl,
                              isExplicit: isExplicit,
                              duration: duration,
                            );
                          }
                        },
                      ),
                    ],
                  ),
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
                    ),
                  YtmSongContextActions(
                    videoId: videoId,
                    showDestructive: false,
                  ),
                  const ContextMenuSectionDivider(),
                  if (isLoadingArtists)
                    LoadingTile(icon: LucideIcons.user, label: l10n.goToArtist),
                  if (!isLoadingArtists && navigable.length == 1)
                    ActionTile(
                      icon: LucideIcons.user,
                      label: l10n.goToArtist,
                      onTap: () {
                        Navigator.pop(context);
                        onGoToArtist(navigable.first.artistId!);
                      },
                    ),
                  if (!isLoadingArtists && navigable.length > 1)
                    ActionTile(
                      icon: LucideIcons.users,
                      label: l10n.goToArtists,
                      onTap: () {
                        showArtistPicker(
                          context,
                          navigable,
                          onSelect: (id) {
                            Navigator.pop(context);
                            onGoToArtist(id);
                          },
                        );
                      },
                    ),
                  if (isLoadingAlbum)
                    LoadingTile(icon: LucideIcons.disc, label: l10n.goToAlbum),
                  if (resolvedAlbumId != null)
                    ActionTile(
                      icon: LucideIcons.disc,
                      label: l10n.goToAlbum,
                      onTap: () {
                        Navigator.pop(context);
                        onGoToAlbum(resolvedAlbumId);
                      },
                    ),
                  SongCreditsActionTile(
                    videoId: videoId,
                    title: title,
                    artist: artist,
                    thumbnailUrl: thumbnailUrl,
                    isExplicit: isExplicit,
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

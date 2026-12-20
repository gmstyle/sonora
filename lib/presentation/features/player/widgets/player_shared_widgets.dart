import 'dart:ui';

import 'package:audio_service/audio_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/link/sonora_link.dart';
import '../../../../core/theme/player_colors.dart';
import '../../../../domain/models/queue_track.dart';
import '../../../../domain/models/library_models.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../core/extensions/stat_format.dart';
import '../../../providers/action_feedback_provider.dart';
import '../../../providers/ask_llm_provider.dart';
import '../../../providers/library_notifier.dart';
import '../../../providers/player_insights_provider.dart';
import '../../../providers/player_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../providers/connectivity_provider.dart';
import '../../../providers/youtube_account_provider.dart';
import '../../../shared/widgets/ask_icon.dart';
import '../../../shared/widgets/detail_affinity_button.dart';
import '../../../shared/widgets/ytm_detail_action_button.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import '../../../shared/widgets/explicit_badge.dart';
import 'overflow_title.dart';
import 'progress_bar_widget.dart';
import 'cast_button.dart';
import '../../../providers/equalizer_provider.dart';
import 'equalizer_panel.dart';
import '../../../../core/constants/app_constants.dart';
import '../player_navigation.dart';
import 'lyrics_view.dart';
import 'player_insights_panel.dart';
import 'queue_sheet.dart';
import 'related_view.dart';
import 'show_notes_view.dart';

/// Blurred artwork + animated gradient overlay.
///
/// [dominantColor] and [isDark] come from [paletteNotifierProvider]; they
/// drive the gradient colour and opacity of Layer 2.
Widget buildPlayerBackground(
  String? artUrl,
  Color dominantColor,
  bool isDark,
  ColorScheme colorScheme, {
  BuildContext? context,
  bool reduceEffects = false,
  bool dimmed = false,
}) {
  final hsl = HSLColor.fromColor(dominantColor);
  final deepDominant = hsl
      .withLightness(hsl.lightness.clamp(0.08, 0.24))
      .withSaturation((hsl.saturation * 0.85).clamp(0.0, 0.85))
      .toColor();
  final uniformTint = Color.lerp(
    colorScheme.surfaceContainerLowest,
    deepDominant,
    0.32,
  )!.withValues(alpha: isDark ? 0.82 : 0.88);

  return Stack(
    fit: StackFit.expand,
    children: [
      // Layer 1 — heavily blurred artwork fills the entire background.
      if (artUrl != null && !reduceEffects)
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          layoutBuilder: (currentChild, previousChildren) => Stack(
            fit: StackFit.expand,
            children: [...previousChildren, ?currentChild],
          ),
          child: ClipRect(
            key: ValueKey(artUrl),
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
              child: CachedNetworkImage(
                imageUrl: artUrl,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                alignment: Alignment.center,
                placeholder: (_, _) =>
                    ColoredBox(color: colorScheme.surfaceContainerLowest),
                errorWidget: (_, _, _) =>
                    ColoredBox(color: colorScheme.surfaceContainerLowest),
              ),
            ),
          ),
        )
      else
        ColoredBox(color: colorScheme.surfaceContainerLowest),

      // Layer 2 — uniform palette-tinted veil across the whole player (TopBar,
      // artwork stage, lyrics, and bottom bar share the exact same surface).
      if (reduceEffects)
        ColoredBox(color: uniformTint)
      else
        AnimatedContainer(
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeInOut,
          color: uniformTint,
        ),

      // Layer 3 — uniform reading veil when lyrics are open, keeping TopBar,
      // lyrics, and bottom controls on one continuous surface.
      if (reduceEffects)
        ColoredBox(color: Colors.black.withValues(alpha: dimmed ? 0.35 : 0.0))
      else
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          color: Colors.black.withValues(alpha: dimmed ? 0.35 : 0.0),
        ),
    ],
  );
}

/// Full-size artwork with dynamic box shadow driven by [dominantColor].
Widget buildArtwork(
  BuildContext context,
  String? artUrl,
  bool isSwitching,
  double size,
  Color dominantColor, {
  bool reduceEffects = false,
}) {
  final clampedSize = size.clamp(150.0, 600.0);
  Widget content;
  if (isSwitching) {
    content = const ShimmerLoading(variant: ShimmerVariant.artworkLarge);
  } else if (artUrl != null) {
    content = AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      layoutBuilder: (currentChild, previousChildren) => Stack(
        fit: StackFit.expand,
        alignment: Alignment.center,
        children: [...previousChildren, ?currentChild],
      ),
      child: CachedNetworkImage(
        key: ValueKey(artUrl),
        imageUrl: artUrl,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        placeholder: (_, _) => Container(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
        ),
        errorWidget: (_, _, _) => Icon(
          LucideIcons.music,
          size: 80,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  } else {
    content = Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Icon(
        LucideIcons.music,
        size: 80,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
  return Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        if (!reduceEffects)
          BoxShadow(
            color: dominantColor.withValues(alpha: 0.55),
            blurRadius: 32,
            spreadRadius: 4,
            offset: const Offset(0, 8),
          ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(width: clampedSize, height: clampedSize, child: content),
    ),
  );
}

/// Like-button with animated scale+fade transition.
Widget buildLikeButton(BuildContext context, WidgetRef ref, MediaItem song) {
  final track = QueueTrack.fromMediaItem(song);
  final videoId = track.videoId;
  final title = song.title;
  final artist = song.artist ?? AppLocalizations.of(context)!.unknownArtist;
  final thumbnailUrl = song.artUri?.toString();

  if (track.isEpisode) {
    final likedAsync = ref.watch(likedEpisodeProvider(videoId));
    return likedAsync.when(
      loading: () => Icon(
        DetailAffinityButton.bookmarkIdle,
        size: 28,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      error: (_, _) => Icon(
        DetailAffinityButton.bookmarkIdle,
        size: 28,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      data: (liked) {
        final isLiked = liked != null;
        final scheme = Theme.of(context).colorScheme;
        return IconButton(
          icon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (child, anim) => ScaleTransition(
              scale: anim,
              child: FadeTransition(opacity: anim, child: child),
            ),
            child: Icon(
              isLiked
                  ? DetailAffinityButton.bookmarkActive
                  : DetailAffinityButton.bookmarkIdle,
              key: ValueKey(isLiked),
              size: 28,
              color: DetailAffinityButton.glyphColor(
                scheme,
                isActive: isLiked,
                activeColor: DetailAffinityButton.brandColor(scheme),
              ),
            ),
          ),
          onPressed: () {
            HapticFeedback.lightImpact();
            ref
                .read(libraryNotifierProvider.notifier)
                .toggleLikedEpisode(
                  LikedEpisodeModel(
                    videoId: videoId,
                    name: title,
                    podcastName: artist,
                    podcastBrowseId: track.podcastBrowseId,
                    thumbnailUrl: thumbnailUrl,
                    durationSec: song.duration?.inSeconds,
                    date: track.publishDate,
                    addedAt: DateTime.now(),
                  ),
                );
          },
        );
      },
    );
  }

  final likedAsync = ref.watch(likedSongProvider(videoId));
  return likedAsync.when(
    loading: () => const Icon(DetailAffinityButton.likeIdle, size: 28),
    error: (_, _) => const Icon(DetailAffinityButton.likeIdle, size: 28),
    data: (liked) {
      final isLiked = liked != null;
      final scheme = Theme.of(context).colorScheme;
      return IconButton(
        icon: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          transitionBuilder: (child, anim) => ScaleTransition(
            scale: anim,
            child: FadeTransition(opacity: anim, child: child),
          ),
          child: Icon(
            isLiked
                ? DetailAffinityButton.likeActive
                : DetailAffinityButton.likeIdle,
            key: ValueKey(isLiked),
            size: 28,
            color: DetailAffinityButton.glyphColor(
              scheme,
              isActive: isLiked,
              activeColor: DetailAffinityButton.likeColor(scheme),
            ),
          ),
        ),
        onPressed: () {
          HapticFeedback.lightImpact();
          ref
              .read(libraryNotifierProvider.notifier)
              .toggleLikedSong(
                LikedSongModel(
                  videoId: videoId,
                  title: title,
                  artist: artist,
                  artistsJson: track.artistsJson,
                  thumbnailUrl: thumbnailUrl,
                  addedAt: DateTime.now(),
                  duration: song.duration?.inSeconds,
                  isVideo: track.isVideo,
                  isExplicit: track.isExplicit,
                ),
              );
        },
      );
    },
  );
}

/// Track title (scrolls when it overflows), artist, MV badge and view-count stats.
Widget buildTrackInfoAndLikeRow(
  BuildContext context,
  WidgetRef ref,
  MediaItem song,
) {
  final theme = Theme.of(context);
  final track = QueueTrack.fromMediaItem(song);
  final viewCount = track.viewCount;
  final publishDate = track.publishDate;
  final statParts = <String>[];
  if (viewCount != null) {
    statParts.add(
      '${viewCount.toCompact()} ${AppLocalizations.of(context)!.views}',
    );
  }
  if (publishDate != null && publishDate.isNotEmpty) {
    statParts.add(publishDate);
  }

  // Colours from PlayerColors — always readable on the dark player background.
  final pc = PlayerColors.of(context);
  final reduceEffects = ref.watch(
    settingsProvider.select((s) => s.reduceEffects),
  );

  VoidCallback? onTitleTap;
  VoidCallback? onArtistTap;
  if (track.isEpisode) {
    onTitleTap = () =>
        closeFullPlayerAndNavigate(context, '/episode/${track.videoId}');
    final browseId = track.podcastBrowseId;
    if (browseId != null && browseId.isNotEmpty) {
      onArtistTap = () =>
          closeFullPlayerAndNavigate(context, '/podcast/$browseId');
    }
  } else {
    final artistId = track.artistId;
    if (artistId != null && artistId.isNotEmpty) {
      onArtistTap = () =>
          closeFullPlayerAndNavigate(context, '/artist/$artistId');
    }
  }

  Widget titleText(TextStyle? titleStyle) {
    return OverflowTitle(
      text: song.title,
      style: titleStyle,
      reduceEffects: reduceEffects,
    );
  }

  final titleStyle = theme.textTheme.titleLarge?.copyWith(
    fontWeight: FontWeight.bold,
    fontSize: 24,
    color: pc.titlePrimary,
  );

  return Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: onTitleTap != null
                      ? GestureDetector(
                          onTap: onTitleTap,
                          behavior: HitTestBehavior.opaque,
                          child: titleText(titleStyle),
                        )
                      : titleText(titleStyle),
                ),
                if (track.isExplicit) ...[
                  const SizedBox(width: 8),
                  const ExplicitBadge(),
                ],
                if (track.isVideo) ...[
                  const SizedBox(width: 8),
                  buildMvBadge(context),
                ],
              ],
            ),
            const SizedBox(height: 4),
            GestureDetector(
              onTap: onArtistTap,
              behavior: HitTestBehavior.opaque,
              child: Text(
                song.artist ?? '',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: pc.subtitle,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (statParts.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                statParts.join(' · '),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: pc.labelMuted,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
      const SizedBox(width: 12),
      if (!track.isEpisode && ref.watch(youtubeAccountProvider).signedIn) ...[
        YtmPlayerLikeButton(videoId: track.videoId, iconSize: 22),
        const SizedBox(width: 2),
      ],
      buildLikeButton(context, ref, song),
    ],
  );
}

/// Tiny "MV" badge for video content.
Widget buildMvBadge(BuildContext context) {
  final theme = Theme.of(context);
  final cs = theme.colorScheme;
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
    decoration: BoxDecoration(
      color: cs.tertiary.withValues(alpha: 0.15),
      border: Border.all(color: cs.tertiary.withValues(alpha: 0.3), width: 1),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(
      AppLocalizations.of(context)!.mv,
      style: theme.textTheme.labelSmall?.copyWith(
        color: cs.tertiary,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
}

/// Thin wrapper around [ProgressBarWidget].
Widget buildProgressBar(
  BuildContext context,
  WidgetRef ref,
  PlayerState playerState,
) {
  return ProgressBarWidget(
    position: playerState.position,
    duration: playerState.duration,
    disabled: playerState.isRestoring,
    isPlaying: playerState.isPlaying,
    density: ProgressBarDensity.expanded,
    onSeek: (pos) => ref.read(playerStateProvider.notifier).seek(pos),
  );
}

/// Lyrics / related / queue / show-notes panel for the full player.
Widget buildPlayerSubPanel({
  required PlayerSubView activeView,
  required String videoId,
  required Duration position,
}) {
  switch (activeView) {
    case PlayerSubView.lyrics:
      return LyricsView(
        key: const ValueKey('lyrics'),
        videoId: videoId,
        position: position,
      );
    case PlayerSubView.related:
      return RelatedView(key: const ValueKey('related'), videoId: videoId);
    case PlayerSubView.notes:
      return ShowNotesView(key: const ValueKey('notes'), videoId: videoId);
    case PlayerSubView.queue:
    case PlayerSubView.none:
      return const QueueSheet(key: ValueKey('queue'));
  }
}

bool _queueActionActive(
  WidgetRef ref,
  PlayerSubView activeView,
  bool queueOpensDrawer,
) {
  if (!queueOpensDrawer) return activeView == PlayerSubView.queue;
  return wideQueueOpen(
    drawer: ref.watch(playerQueueDrawerProvider),
    view: activeView,
  );
}

void _toggleQueue(
  WidgetRef ref,
  PlayerSubView activeView,
  bool queueOpensDrawer,
) {
  if (!queueOpensDrawer) {
    ref.read(playerInsightsProvider.notifier).dismiss();
    ref
        .read(playerSubViewProvider.notifier)
        .set(
          activeView == PlayerSubView.queue
              ? PlayerSubView.none
              : PlayerSubView.queue,
        );
    return;
  }
  final open = wideQueueOpen(
    drawer: ref.read(playerQueueDrawerProvider),
    view: activeView,
  );
  ref.read(playerQueueDrawerProvider.notifier).set(!open);
  if (activeView == PlayerSubView.queue) {
    ref.read(playerSubViewProvider.notifier).set(PlayerSubView.none);
  }
}

/// Clean segmented view-switcher bar for the mobile full player (A1).
///
/// Shows only tabs that swap the central stage (`Lyrics`/`Notes`, `Queue`,
/// `Related`, and `Ask` when enabled). Utility tools (`EQ`, `Timer`, `Share`)
/// live in `TopBar`'s overflow menu and `Cast` sits directly in `TopBar`.
class MobilePlayerViewBar extends ConsumerWidget {
  const MobilePlayerViewBar({super.key, required this.activeView});

  final PlayerSubView activeView;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final pc = PlayerColors.of(context);
    final isVideo = ref.watch(playerStateProvider.select((s) => s.isVideo));
    final current = ref.watch(playerStateProvider.select((s) => s.currentSong));
    final track = current != null ? QueueTrack.fromMediaItem(current) : null;
    final isEpisode = track?.isEpisode == true;
    final podcastBrowseId = track?.podcastBrowseId;
    final showRelated =
        !isEpisode || (podcastBrowseId != null && podcastBrowseId.isNotEmpty);
    final isOffline = ref.watch(isOfflineProvider);
    final askCaps = ref.watch(askCapabilitiesProvider).asData?.value;
    final insightsOpen = ref.watch(playerInsightsProvider).isOpen;
    final showPlayerAsk =
        !isEpisode && !isOffline && (askCaps?.canPlayerInsights ?? false);

    final tabs = <Widget>[
      if (!isVideo && !isEpisode)
        _PlayerViewTabButton(
          icon: LucideIcons.micVocal,
          label: l10n.lyrics,
          active: activeView == PlayerSubView.lyrics,
          accent: pc.accent,
          onTap: () {
            ref.read(playerInsightsProvider.notifier).dismiss();
            ref
                .read(playerSubViewProvider.notifier)
                .set(
                  activeView == PlayerSubView.lyrics
                      ? PlayerSubView.none
                      : PlayerSubView.lyrics,
                );
          },
        ),
      if (isEpisode)
        _PlayerViewTabButton(
          icon: LucideIcons.fileText,
          label: l10n.playerTabNotes,
          tooltip: l10n.showNotes,
          active: activeView == PlayerSubView.notes,
          accent: pc.accent,
          onTap: () {
            ref.read(playerInsightsProvider.notifier).dismiss();
            ref
                .read(playerSubViewProvider.notifier)
                .set(
                  activeView == PlayerSubView.notes
                      ? PlayerSubView.none
                      : PlayerSubView.notes,
                );
          },
        ),
      _PlayerViewTabButton(
        icon: LucideIcons.listMusic,
        label: l10n.queue,
        active: activeView == PlayerSubView.queue,
        accent: pc.accent,
        onTap: () {
          ref.read(playerInsightsProvider.notifier).dismiss();
          ref
              .read(playerSubViewProvider.notifier)
              .set(
                activeView == PlayerSubView.queue
                    ? PlayerSubView.none
                    : PlayerSubView.queue,
              );
        },
      ),
      if (showRelated)
        _PlayerViewTabButton(
          icon: LucideIcons.orbit,
          label: l10n.playerTabRelated,
          tooltip: l10n.related,
          active: activeView == PlayerSubView.related,
          enabled: !isOffline,
          accent: pc.accent,
          onTap: () {
            ref.read(playerInsightsProvider.notifier).dismiss();
            ref
                .read(playerSubViewProvider.notifier)
                .set(
                  activeView == PlayerSubView.related
                      ? PlayerSubView.none
                      : PlayerSubView.related,
                );
          },
        ),
      if (showPlayerAsk)
        _PlayerViewTabButton(
          customIcon: AskIcon(
            size: 16,
            color: insightsOpen ? pc.accent : pc.iconSecondary,
          ),
          label: l10n.playerTabAsk,
          tooltip: l10n.playerAskCuriosities,
          active: insightsOpen,
          accent: pc.accent,
          onTap: () {
            if (insightsOpen) {
              ref.read(playerInsightsProvider.notifier).dismiss();
            } else {
              PlayerInsightsOverlay.open(context, ref);
            }
          },
        ),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: pc.titlePrimary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: pc.titlePrimary.withValues(alpha: 0.10)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final iconOnly =
              constraints.maxWidth.isFinite &&
              tabs.isNotEmpty &&
              (constraints.maxWidth / tabs.length) < 78;
          return Row(
            children: [
              for (var i = 0; i < tabs.length; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                Expanded(
                  child: iconOnly
                      ? _wrapIconOnly(tabs[i] as _PlayerViewTabButton)
                      : tabs[i],
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _wrapIconOnly(_PlayerViewTabButton tab) => _PlayerViewTabButton(
    icon: tab.icon,
    customIcon: tab.customIcon,
    label: tab.label,
    tooltip: tab.tooltip,
    active: tab.active,
    enabled: tab.enabled,
    accent: tab.accent,
    showLabel: false,
    onTap: tab.onTap,
  );
}

class _PlayerViewTabButton extends StatelessWidget {
  const _PlayerViewTabButton({
    this.icon,
    this.customIcon,
    required this.label,
    this.tooltip,
    required this.active,
    this.enabled = true,
    required this.accent,
    this.showLabel = true,
    required this.onTap,
  });

  final IconData? icon;
  final Widget? customIcon;
  final String label;
  final String? tooltip;
  final bool active;
  final bool enabled;
  final Color accent;
  final bool showLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pc = PlayerColors.of(context);
    final fg = active ? accent : pc.iconSecondary;
    final button = Opacity(
      opacity: enabled ? 1.0 : 0.4,
      child: Material(
        color: active ? accent.withValues(alpha: 0.18) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 42),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: showLabel
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        customIcon ?? Icon(icon, size: 16, color: fg),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: fg,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                      ],
                    )
                  : Center(
                      child: customIcon ?? Icon(icon, size: 18, color: fg),
                    ),
            ),
          ),
        ),
      ),
    );
    final effectiveTooltip = showLabel ? tooltip : (tooltip ?? label);
    if (effectiveTooltip == null) return button;
    return Tooltip(message: effectiveTooltip, child: button);
  }
}

/// Row of actions: share, cast, lyrics/notes toggle, related, queue, sleep timer.
///
/// On compact/tablet bars (`compactActions: true`), keeps only the 4 primary
/// actions (`Lyrics`/`Notes`, `Ask`, `Queue`, `Cast`); `Share`, `Equalizer`,
/// and `Sleep Timer` live in `TopBar`'s overflow menu.
Widget buildBottomActionsRow(
  BuildContext context,
  WidgetRef ref,
  bool hasTimer,
  PlayerNotifier playerNotifier,
  PlayerSubView activeView, {
  bool queueOpensDrawer = false,
  bool showRelatedToggle = true,
  bool compactActions = false,
}) {
  final pc = PlayerColors.of(context);
  final l10n = AppLocalizations.of(context)!;
  final isVideo = ref.watch(playerStateProvider.select((s) => s.isVideo));
  final current = ref.watch(playerStateProvider.select((s) => s.currentSong));
  final eqEnabled = ref.watch(
    equalizerNotifierProvider.select((s) => s.enabled),
  );
  final track = current != null ? QueueTrack.fromMediaItem(current) : null;
  final isEpisode = track?.isEpisode == true;
  final podcastBrowseId = track?.podcastBrowseId;
  final showRelated =
      !isEpisode || (podcastBrowseId != null && podcastBrowseId.isNotEmpty);
  final isOffline = ref.watch(isOfflineProvider);
  final askCaps = ref.watch(askCapabilitiesProvider).asData?.value;
  final insightsOpen = ref.watch(playerInsightsProvider).isOpen;
  final showPlayerAsk =
      !isEpisode && !isOffline && (askCaps?.canPlayerInsights ?? false);

  // Tablet/landscape-split right column can be ~300px; compact keeps only the
  // 4 primary controls so icons never crowd.
  return LayoutBuilder(
    builder: (context, constraints) {
      final compact = compactActions || constraints.maxWidth < 360;
      final double iconSize = compact ? 20.0 : 22.0;
      final ButtonStyle? actionStyle = compact
          ? IconButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
              minimumSize: const Size(38, 38),
              padding: const EdgeInsets.all(6),
            )
          : null;

      final row = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (!compactActions)
            IconButton(
              style: actionStyle,
              icon: Icon(LucideIcons.share2, size: iconSize),
              onPressed: () async {
                final currentSong = ref.read(playerStateProvider).currentSong;
                if (currentSong == null) return;
                final track = QueueTrack.fromMediaItem(currentSong);
                final result = await shareSonoraLink(
                  SonoraLink(
                    kind: track.isEpisode
                        ? SonoraLinkKind.episode
                        : SonoraLinkKind.track,
                    id: track.videoId,
                  ),
                  title: currentSong.title,
                  subtitle: currentSong.artist,
                );
                if (result == SonoraShareResult.copied && context.mounted) {
                  ref
                      .read(actionFeedbackProvider.notifier)
                      .report(l10n.linkCopied);
                }
              },
              tooltip: l10n.share,
              color: pc.iconSecondary,
            ),
          if (!compactActions)
            CastButton(
              size: iconSize,
              color: pc.iconSecondary,
              style: actionStyle,
            ),
          if (!isVideo && !isEpisode)
            IconButton(
              style: actionStyle,
              icon: Icon(
                LucideIcons.micVocal,
                size: iconSize,
                color: activeView == PlayerSubView.lyrics
                    ? pc.accent
                    : pc.iconSecondary,
              ),
              onPressed: () {
                ref.read(playerInsightsProvider.notifier).dismiss();
                ref
                    .read(playerSubViewProvider.notifier)
                    .set(
                      activeView == PlayerSubView.lyrics
                          ? PlayerSubView.none
                          : PlayerSubView.lyrics,
                    );
              },
              tooltip: l10n.lyrics,
            ),
          if (isEpisode)
            IconButton(
              style: actionStyle,
              icon: Icon(
                LucideIcons.fileText,
                size: iconSize,
                color: activeView == PlayerSubView.notes
                    ? pc.accent
                    : pc.iconSecondary,
              ),
              onPressed: () {
                ref.read(playerInsightsProvider.notifier).dismiss();
                ref
                    .read(playerSubViewProvider.notifier)
                    .set(
                      activeView == PlayerSubView.notes
                          ? PlayerSubView.none
                          : PlayerSubView.notes,
                    );
              },
              tooltip: l10n.showNotes,
            ),
          if (showPlayerAsk)
            IconButton(
              style: actionStyle,
              icon: AskIcon(
                size: iconSize,
                color: insightsOpen ? pc.accent : pc.iconSecondary,
              ),
              onPressed: () {
                if (insightsOpen) {
                  ref.read(playerInsightsProvider.notifier).dismiss();
                } else {
                  PlayerInsightsOverlay.open(context, ref);
                }
              },
              tooltip: l10n.playerAskCuriosities,
            ),
          if (showRelated && showRelatedToggle)
            IconButton(
              style: actionStyle,
              icon: Icon(
                LucideIcons.orbit,
                size: iconSize,
                color: activeView == PlayerSubView.related
                    ? pc.accent
                    : pc.iconSecondary,
              ),
              onPressed: isOffline
                  ? null
                  : () {
                      ref.read(playerInsightsProvider.notifier).dismiss();
                      ref
                          .read(playerSubViewProvider.notifier)
                          .set(
                            activeView == PlayerSubView.related
                                ? PlayerSubView.none
                                : PlayerSubView.related,
                          );
                    },
              tooltip: l10n.related,
            ),
          IconButton(
            style: actionStyle,
            icon: Icon(
              LucideIcons.listMusic,
              size: iconSize,
              color: _queueActionActive(ref, activeView, queueOpensDrawer)
                  ? pc.accent
                  : pc.iconSecondary,
            ),
            onPressed: () => _toggleQueue(ref, activeView, queueOpensDrawer),
            tooltip: l10n.queue,
          ),
          if (compactActions)
            CastButton(
              size: iconSize,
              color: pc.iconSecondary,
              style: actionStyle,
            ),
          if (!compactActions)
            IconButton(
              style: actionStyle,
              icon: Icon(
                LucideIcons.sliders,
                size: iconSize,
                color: eqEnabled ? pc.accent : pc.iconSecondary,
              ),
              onPressed: () => EqualizerPanel.show(context),
              tooltip: l10n.equalizer,
            ),
          if (!compactActions)
            IconButton(
              style: actionStyle,
              icon: Icon(
                LucideIcons.timer,
                size: iconSize,
                color: hasTimer ? pc.accent : pc.iconSecondary,
              ),
              onPressed: () => showPlayerTimerDialog(context, playerNotifier),
              tooltip: hasTimer ? l10n.sleepTimerActive : l10n.sleepTimer,
            ),
        ],
      );

      return Align(
        alignment: Alignment.centerRight,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          child: row,
        ),
      );
    },
  );
}

/// Modal bottom sheet or dialog with sleep timer options.
void showPlayerTimerDialog(BuildContext context, PlayerNotifier notifier) {
  final options = [5, 10, 15, 30, 45, 60];
  final width = MediaQuery.of(context).size.width;
  final isWide = width >= kExpandedBreakpoint;

  Widget buildContent(BuildContext routeCtx) {
    final routeL10n = AppLocalizations.of(routeCtx)!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                routeL10n.sleepTimer,
                style: Theme.of(routeCtx).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              if (isWide)
                IconButton(
                  icon: const Icon(LucideIcons.x),
                  onPressed: () => Navigator.pop(routeCtx),
                  style: IconButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(36, 36),
                  ),
                ),
            ],
          ),
        ),
        ListTile(
          leading: const Icon(LucideIcons.circleStop),
          title: Text(routeL10n.sleepEndOfEpisode),
          onTap: () {
            notifier.setSleepUntilEndOfTrack();
            Navigator.pop(routeCtx);
          },
        ),
        ...options.map(
          (minutes) => ListTile(
            title: Text(
              minutes >= 60
                  ? routeL10n.hours(minutes ~/ 60)
                  : routeL10n.minutes(minutes),
            ),
            onTap: () {
              notifier.setSleepTimer(Duration(minutes: minutes));
              Navigator.pop(routeCtx);
            },
          ),
        ),
        ListTile(
          leading: Icon(
            LucideIcons.timerOff,
            color: Theme.of(routeCtx).colorScheme.error,
          ),
          title: Text(
            routeL10n.cancelTimer,
            style: TextStyle(color: Theme.of(routeCtx).colorScheme.error),
          ),
          onTap: () {
            notifier.cancelSleepTimer();
            Navigator.pop(routeCtx);
          },
        ),
      ],
    );
  }

  if (isWide) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        child: Container(
          width: 400,
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: SingleChildScrollView(child: buildContent(ctx)),
        ),
      ),
    );
  } else {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      builder: (ctx) {
        return SafeArea(child: SingleChildScrollView(child: buildContent(ctx)));
      },
    );
  }
}

/// Like or save-episode control for the mini player.
///
/// Songs use the Material heart. Episodes use the bookmark pair. Active
/// glyphs take [DetailAffinityButton.likeColor]; idle glyphs stay
/// [ColorScheme.onSurfaceVariant].
class MiniPlayerAffinityButton extends ConsumerWidget {
  final MediaItem song;
  final double iconSize;

  const MiniPlayerAffinityButton({
    super.key,
    required this.song,
    this.iconSize = 20,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final track = QueueTrack.fromMediaItem(song);
    final videoId = track.videoId;
    final title = track.title;
    final artist = track.artist ?? AppLocalizations.of(context)!.unknownArtist;
    final thumbnailUrl = track.artUri?.toString();

    if (track.isEpisode) {
      final likedAsync = ref.watch(likedEpisodeProvider(videoId));
      return likedAsync.when(
        loading: () => _idle(
          icon: DetailAffinityButton.bookmarkIdle,
          color: cs.onSurfaceVariant,
        ),
        error: (_, _) => _idle(
          icon: DetailAffinityButton.bookmarkIdle,
          color: cs.onSurfaceVariant,
        ),
        data: (liked) {
          final isLiked = liked != null;
          return IconButton(
            icon: _glyph(
              isLiked
                  ? DetailAffinityButton.bookmarkActive
                  : DetailAffinityButton.bookmarkIdle,
              isLiked ? cs.primary : cs.onSurfaceVariant,
              isLiked,
            ),
            color: isLiked ? cs.primary : cs.onSurfaceVariant,
            onPressed: () {
              HapticFeedback.lightImpact();
              ref
                  .read(libraryNotifierProvider.notifier)
                  .toggleLikedEpisode(
                    LikedEpisodeModel(
                      videoId: videoId,
                      name: title,
                      podcastName: artist,
                      podcastBrowseId: track.podcastBrowseId,
                      thumbnailUrl: thumbnailUrl,
                      durationSec: song.duration?.inSeconds,
                      date: track.publishDate,
                      addedAt: DateTime.now(),
                    ),
                  );
            },
            style: _style,
          );
        },
      );
    }

    final likedAsync = ref.watch(likedSongProvider(videoId));
    return likedAsync.when(
      loading: () => _idle(
        icon: DetailAffinityButton.likeIdle,
        color: cs.onSurfaceVariant,
      ),
      error: (_, _) => _idle(
        icon: DetailAffinityButton.likeIdle,
        color: cs.onSurfaceVariant,
      ),
      data: (liked) {
        final isLiked = liked != null;
        final color = DetailAffinityButton.glyphColor(
          cs,
          isActive: isLiked,
          activeColor: DetailAffinityButton.likeColor(cs),
        );
        return IconButton(
          icon: _glyph(
            isLiked
                ? DetailAffinityButton.likeActive
                : DetailAffinityButton.likeIdle,
            color,
            isLiked,
          ),
          color: color,
          onPressed: () {
            HapticFeedback.lightImpact();
            ref
                .read(libraryNotifierProvider.notifier)
                .toggleLikedSong(
                  LikedSongModel(
                    videoId: videoId,
                    title: title,
                    artist: artist,
                    artistsJson: track.artistsJson,
                    thumbnailUrl: thumbnailUrl,
                    addedAt: DateTime.now(),
                    duration: song.duration?.inSeconds,
                    isVideo: track.isVideo,
                    isExplicit: track.isExplicit,
                  ),
                );
          },
          style: _style,
        );
      },
    );
  }

  /// Compact 36x36 button style shared by mini-player affinity controls.
  static ButtonStyle get compactButtonStyle => IconButton.styleFrom(
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    visualDensity: VisualDensity.compact,
    minimumSize: const Size(36, 36),
    padding: EdgeInsets.zero,
  );

  ButtonStyle get _style => compactButtonStyle;

  Widget _idle({required IconData icon, required Color color}) {
    return IconButton(
      icon: Icon(icon, size: iconSize),
      color: color,
      onPressed: null,
      style: _style,
    );
  }

  Widget _glyph(IconData icon, Color color, bool isActive) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      transitionBuilder: (child, anim) => ScaleTransition(
        scale: anim,
        child: FadeTransition(opacity: anim, child: child),
      ),
      child: Icon(icon, key: ValueKey(isActive), color: color, size: iconSize),
    );
  }
}

import 'dart:math';

import 'package:audio_service/audio_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/player_colors.dart';
import '../../../../core/theme/sonora_pulse_tokens.dart';
import '../../../providers/settings_provider.dart';
import '../../../shared/widgets/explicit_badge.dart';
import '../../../shared/widgets/glass_app_bar_background.dart';
import '../../../../domain/models/queue_track.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../providers/connectivity_provider.dart';
import '../../../providers/player_insights_provider.dart';
import '../../../providers/player_provider.dart';
import '../../../providers/youtube_account_provider.dart';
import '../../../shared/widgets/ytm_detail_action_button.dart';
import '../widgets/player_controls.dart';
import '../widgets/player_insights_panel.dart';
import '../widgets/player_shared_widgets.dart';
import '../widgets/progress_bar_widget.dart';
import '../widgets/queue_sheet.dart';
import '../widgets/top_bar.dart';
import '../widgets/artwork.dart';
import '../widgets/up_next_companion.dart';
import '../widgets/wide_context_panels.dart';

/// Neighbor covers sit beside the current one, smaller, with a clear gap.
const _neighborScale = 0.62;
const _neighborGap = 0.22;

double get _artworkStageFactor => 1 + 2 * (_neighborScale + _neighborGap);

/// Queue drawer width and hero cap for the wide full player.
///
/// Below [kWideContentBreakpoint] the drawer is narrower and the disc caps
/// earlier, so the canvas stays readable beside the queue.
({double queue, double insights, double artMax}) widePlayerFrame(double width) {
  final roomy = width >= kWideContentBreakpoint;
  return (
    queue: roomy ? 380.0 : 320.0,
    insights: roomy ? 560.0 : 480.0,
    artMax: roomy ? 520.0 : 420.0,
  );
}

/// Tablet drawer widths. The queue stays narrow. Curiosities take half the
/// window, capped so the disc remains visible.
({double queue, double insights, double artMax}) tabletPlayerFrame(
  double width,
) {
  return (
    queue: 300.0,
    insights: (width * 0.5).clamp(320.0, 420.0),
    artMax: width < 900 ? 340.0 : 400.0,
  );
}

/// Height shared by the wide now-playing columns.
///
/// They sit under the pinned bar, so the frame is the canvas minus that bar.
/// A longer column scrolls inside the frame instead of growing the page.
double wideContextColumnHeight(double viewport) =>
    max(0, viewport - kToolbarHeight);

/// Wide full player in the shape of a desktop now-playing screen.
///
/// The canvas scrolls: the current disc fills the first screen and collapses
/// into a pinned glass bar, the same sliver header artist and album use.
/// Previous and next covers sit apart on either side. Each one carries the
/// title, artist, and explicit mark on a photo scrim. Below that, artist and
/// album share the left column and related is the right one. Both columns are
/// the height under the pinned bar, and the longer one scrolls on its own.
/// Lyrics and notes replace that scroll. Queue and curiosities share one
/// right-hand card that slides in from the edge. Track info, transport, and
/// the action row sit in the bottom bar, each in its own third.
class WidePlayerLayout extends ConsumerWidget {
  const WidePlayerLayout({
    super.key,
    required this.artworkKey,
    required this.currentSong,
    required this.videoId,
    required this.artUrl,
    required this.albumName,
    required this.playerState,
    required this.playerNotifier,
    required this.hasSleepTimer,
    required this.availHeight,
    required this.availWidth,
    required this.bottomInset,
    required this.activeView,
    this.tablet = false,
  });

  final GlobalKey artworkKey;
  final MediaItem currentSong;
  final String videoId;
  final String? artUrl;
  final String? albumName;
  final PlayerState playerState;
  final PlayerNotifier playerNotifier;
  final bool hasSleepTimer;
  final double availHeight;
  final double availWidth;
  final double bottomInset;
  final PlayerSubView activeView;

  /// Same page as wide, with neighbor covers, a single content column, and
  /// narrower drawers.
  final bool tablet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tight = availHeight < 720;
    final drawer = ref.watch(playerQueueDrawerProvider);
    final queueOpen = wideQueueOpen(drawer: drawer, view: activeView);
    final canvas = wideCanvasView(activeView);
    final insightsOpen = ref.watch(playerInsightsProvider).isOpen;
    final frame = tablet
        ? tabletPlayerFrame(availWidth)
        : widePlayerFrame(availWidth);

    ref.listen(playerSubViewProvider, (prev, next) {
      if (next != PlayerSubView.queue) return;
      ref.read(playerQueueDrawerProvider.notifier).set(true);
      ref.read(playerSubViewProvider.notifier).set(PlayerSubView.none);
    });
    ref.listen(playerInsightsProvider.select((state) => state.isOpen), (
      prev,
      open,
    ) {
      if (open) ref.read(playerQueueDrawerProvider.notifier).set(false);
    });
    ref.listen(playerQueueDrawerProvider, (prev, open) {
      if (open) ref.read(playerInsightsProvider.notifier).dismiss();
    });
    if (activeView == PlayerSubView.queue) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        ref.read(playerQueueDrawerProvider.notifier).set(true);
        if (ref.read(playerSubViewProvider) == PlayerSubView.queue) {
          ref.read(playerSubViewProvider.notifier).set(PlayerSubView.none);
        }
      });
    }

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(8, tight ? 4 : 8, 8, 0),
            child: TopBar(
              currentSong: currentSong,
              albumName: albumName,
              showUtilityBadge: tablet,
            ),
          ),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _canvas(
                    context,
                    ref,
                    canvas: canvas,
                    artMax: frame.artMax,
                    neighbors: true,
                    stackContext: tablet && availWidth < kMediumBreakpoint,
                  ),
                ),
                _PlayerSidePanel(
                  open: queueOpen && !insightsOpen,
                  width: frame.queue,
                  child: const _QueueDrawer(),
                ),
                _PlayerSidePanel(
                  open: insightsOpen,
                  width: frame.insights,
                  child: const _InsightsDrawer(),
                ),
              ],
            ),
          ),
          WidePlayerBottomBar(
            currentSong: currentSong,
            videoId: videoId,
            artUrl: artUrl,
            playerState: playerState,
            playerNotifier: playerNotifier,
            hasSleepTimer: hasSleepTimer,
            activeView: activeView,
            compactActions: tablet,
          ),
        ],
      ),
    );
  }

  Widget _canvas(
    BuildContext context,
    WidgetRef ref, {
    required PlayerSubView canvas,
    required double artMax,
    required bool neighbors,
    required bool stackContext,
  }) {
    if (canvas != PlayerSubView.none) {
      return buildPlayerSubPanel(
        activeView: canvas,
        videoId: videoId,
        position: playerState.position,
      );
    }
    final offline = ref.watch(isOfflineProvider);
    final track = QueueTrack.fromMediaItem(currentSong);
    final catalog = !offline && !track.isEpisode;
    return _NowPlayingPage(
      artworkKey: artworkKey,
      artUrl: artUrl,
      videoId: videoId,
      title: currentSong.title,
      playerState: playerState,
      artMax: artMax,
      artistId: catalog ? track.artistId : null,
      albumId: catalog ? track.albumId : null,
      showRelated: !offline,
      neighbors: neighbors,
      stackContext: stackContext,
    );
  }
}

class _NowPlayingPage extends ConsumerStatefulWidget {
  const _NowPlayingPage({
    required this.artworkKey,
    required this.artUrl,
    required this.videoId,
    required this.title,
    required this.playerState,
    required this.artMax,
    required this.artistId,
    required this.albumId,
    required this.showRelated,
    required this.neighbors,
    required this.stackContext,
  });

  final GlobalKey artworkKey;
  final String? artUrl;
  final String videoId;
  final String title;
  final PlayerState playerState;
  final double artMax;
  final String? artistId;
  final String? albumId;
  final bool showRelated;
  final bool neighbors;
  final bool stackContext;

  @override
  ConsumerState<_NowPlayingPage> createState() => _NowPlayingPageState();
}

class _NowPlayingPageState extends ConsumerState<_NowPlayingPage> {
  final ScrollController _scrollController = ScrollController();
  double _scrollProgress = 0;
  double _expandedHeight = 360;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!mounted || !_scrollController.hasClients) return;
    final delta = max(1.0, _expandedHeight - kToolbarHeight);
    final progress = (_scrollController.offset / delta).clamp(0.0, 1.0);
    if (progress == _scrollProgress) return;
    setState(() => _scrollProgress = progress);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final reduceEffects = ref.watch(
      settingsProvider.select((s) => s.reduceEffects),
    );
    final pc = PlayerColors.of(context);
    final titleOpacity = _scrollProgress > 0.8
        ? (_scrollProgress - 0.8) / 0.2
        : 0.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = constraints.maxHeight;
        if (viewport != _expandedHeight && viewport > kToolbarHeight) {
          _expandedHeight = viewport;
          WidgetsBinding.instance.addPostFrameCallback((_) => _onScroll());
        }
        final pad = widget.neighbors ? 48.0 : 32.0;
        final inner = max(72.0, constraints.maxWidth - pad * 2);
        final side =
            (widget.neighbors
                    ? min(inner / _artworkStageFactor, viewport * 0.62)
                    : min(inner * 0.72, viewport * 0.62))
                .clamp(widget.neighbors ? 72.0 : 120.0, widget.artMax);
        final blocked = widget.playerState.isBlocked;
        final previous = _previousTrack(widget.playerState);
        final upcoming = upcomingTracks(widget.playerState, limit: 1);
        final next = upcoming.isEmpty ? null : upcoming.first.item;
        final sectionLabel =
            widget.artistId != null && widget.artistId!.isNotEmpty
            ? l10n.aboutTheArtist
            : (widget.showRelated ? l10n.related : l10n.upNext);
        final headerFade = (1.0 - _scrollProgress * 1.5).clamp(0.0, 1.0);
        return CustomScrollView(
          controller: _scrollController,
          slivers: [
            SliverAppBar(
              primary: false,
              pinned: true,
              automaticallyImplyLeading: false,
              expandedHeight: _expandedHeight,
              toolbarHeight: kToolbarHeight,
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              title: AnimatedOpacity(
                opacity: titleOpacity,
                duration: const Duration(milliseconds: 150),
                child: Text(
                  widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: pc.titlePrimary,
                  ),
                ),
              ),
              flexibleSpace: Stack(
                fit: StackFit.expand,
                children: [
                  GlassAppBarBackground(
                    opacity: _scrollProgress,
                    color: SonoraPulseTokens.surface,
                    blur: !reduceEffects,
                  ),
                  FlexibleSpaceBar(
                    collapseMode: CollapseMode.parallax,
                    background: Opacity(
                      opacity: headerFade,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(pad, 8, pad, 28),
                        child: Column(
                          children: [
                            Expanded(
                              child: Center(
                                child: widget.neighbors
                                    ? _ArtworkStage(
                                        artworkKey: widget.artworkKey,
                                        artUrl: widget.artUrl,
                                        videoId: widget.videoId,
                                        size: side,
                                        isSwitching:
                                            widget.playerState.isSwitching,
                                        previous: previous,
                                        next: next,
                                        onPrevious: blocked
                                            ? null
                                            : () => ref
                                                  .read(
                                                    playerStateProvider
                                                        .notifier,
                                                  )
                                                  .skipToPrevious(),
                                        onNext: blocked
                                            ? null
                                            : () => ref
                                                  .read(
                                                    playerStateProvider
                                                        .notifier,
                                                  )
                                                  .skipToNext(),
                                      )
                                    : Artwork(
                                        key: widget.artworkKey,
                                        artUrl: widget.artUrl,
                                        size: side,
                                        minSize: min(side, 120),
                                        videoId: widget.videoId,
                                        isSwitching:
                                            widget.playerState.isSwitching,
                                      ),
                              ),
                            ),
                            Center(
                              child: Material(
                                color: Colors.white.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(
                                  SonoraPulseTokens.radiusPill,
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(
                                    SonoraPulseTokens.radiusPill,
                                  ),
                                  onTap: () {
                                    if (!_scrollController.hasClients) return;
                                    _scrollController.animateTo(
                                      max(0, _expandedHeight - kToolbarHeight),
                                      duration: const Duration(
                                        milliseconds: 350,
                                      ),
                                      curve: Curves.easeOutCubic,
                                    );
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 6,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          LucideIcons.chevronDown,
                                          size: 16,
                                          color: pc.titleSecondary,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          sectionLabel,
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelLarge
                                              ?.copyWith(
                                                color: pc.titleSecondary,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SliverToBoxAdapter(
              child: WideContextPanels(
                videoId: widget.videoId,
                artistId: widget.artistId,
                albumId: widget.albumId,
                showRelated: widget.showRelated,
                stacked: widget.stackContext,
                columnHeight: wideContextColumnHeight(viewport),
                pageScroll: _scrollController,
              ),
            ),
          ],
        );
      },
    );
  }
}

MediaItem? _previousTrack(PlayerState state) {
  final index = state.currentIndex - 1;
  if (index < 0 || index >= state.queue.length) return null;
  return state.queue[index];
}

/// Current cover, with the previous and next covers peeking behind it.
class _ArtworkStage extends StatelessWidget {
  const _ArtworkStage({
    required this.artworkKey,
    required this.artUrl,
    required this.videoId,
    required this.size,
    required this.isSwitching,
    required this.previous,
    required this.next,
    required this.onPrevious,
    required this.onNext,
  });

  final GlobalKey artworkKey;
  final String? artUrl;
  final String videoId;
  final double size;
  final bool isSwitching;
  final MediaItem? previous;
  final MediaItem? next;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final peek = size * _neighborScale;
    final wing = size * (_neighborScale + _neighborGap);
    final l10n = AppLocalizations.of(context)!;
    return SizedBox(
      width: size + wing * 2,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (previous != null)
            Positioned(
              left: 0,
              top: (size - peek) / 2,
              child: NeighborTrackCover(
                item: previous!,
                size: peek,
                semanticsLabel: l10n.previousTrackNamed(previous!.title),
                onTap: onPrevious,
              ),
            ),
          if (next != null)
            Positioned(
              right: 0,
              top: (size - peek) / 2,
              child: NeighborTrackCover(
                item: next!,
                size: peek,
                semanticsLabel: l10n.nextTrackNamed(next!.title),
                onTap: onNext,
              ),
            ),
          Artwork(
            key: artworkKey,
            artUrl: artUrl,
            size: size,
            minSize: min(size, 72),
            videoId: videoId,
            isSwitching: isSwitching,
          ),
        ],
      ),
    );
  }
}

/// Previous or next cover beside the current disc.
///
/// The picture keeps the artist-header wash: open in the middle, dark toward
/// the bottom, with the title, artist, and explicit mark set at the lower
/// left. [semanticsLabel] names the skip and the track. The tooltip is the
/// title, with the artist when one is present.
class NeighborTrackCover extends StatelessWidget {
  const NeighborTrackCover({
    super.key,
    required this.item,
    required this.size,
    required this.semanticsLabel,
    required this.onTap,
  });

  final MediaItem item;
  final double size;
  final String semanticsLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pc = PlayerColors.of(context);
    final track = QueueTrack.fromMediaItem(item);
    final art = item.artUri?.toString();
    final artist = item.artist?.trim();
    final hasArtist = artist != null && artist.isNotEmpty;
    final credited = hasArtist ? artist : null;
    final roomy = size >= 140;
    final pad = roomy ? 12.0 : 8.0;
    final radius = roomy ? SonoraPulseTokens.radiusMedia : 12.0;
    final textShadows = [
      Shadow(
        color: theme.colorScheme.scrim.withValues(alpha: 0.65),
        blurRadius: 8,
        offset: const Offset(0, 1),
      ),
    ];
    final titleStyle =
        (roomy ? theme.textTheme.titleLarge : theme.textTheme.titleSmall)
            ?.copyWith(
              fontWeight: FontWeight.w700,
              color: pc.titlePrimary,
              height: 1.05,
              shadows: textShadows,
            );
    final artistStyle =
        (roomy ? theme.textTheme.titleSmall : theme.textTheme.labelMedium)
            ?.copyWith(
              fontWeight: FontWeight.w600,
              color: pc.titleSecondary,
              shadows: textShadows,
            );
    final label = credited == null
        ? semanticsLabel
        : '$semanticsLabel, $credited';

    return Tooltip(
      message: credited == null ? item.title : '${item.title} · $credited',
      child: Semantics(
        button: onTap != null,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(radius),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: SizedBox(
              width: size,
              height: size,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  art == null
                      ? ColoredBox(
                          color: theme.colorScheme.surfaceContainerHigh,
                          child: Align(
                            alignment: const Alignment(0, -0.35),
                            child: Icon(
                              LucideIcons.music,
                              color: pc.iconSecondary,
                            ),
                          ),
                        )
                      : CachedNetworkImage(
                          imageUrl: art,
                          fit: BoxFit.cover,
                          errorWidget: (_, _, _) =>
                              Icon(LucideIcons.music, color: pc.iconSecondary),
                        ),
                  // Compact lower scrim keeps the top artwork clean and avoids
                  // heavy full-height dark bands at large fullscreen sizes.
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: size * 0.48,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0xA6000000)],
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomLeft,
                    child: Padding(
                      padding: EdgeInsets.all(pad),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text.rich(
                            TextSpan(
                              children: [
                                if (track.isExplicit)
                                  const WidgetSpan(
                                    alignment: PlaceholderAlignment.middle,
                                    child: Padding(
                                      padding: EdgeInsets.only(right: 6),
                                      child: ExplicitBadge(),
                                    ),
                                  ),
                                TextSpan(text: item.title),
                              ],
                            ),
                            style: titleStyle,
                            maxLines: roomy ? 2 : 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (credited != null) ...[
                            SizedBox(height: roomy ? 4 : 2),
                            Text(
                              credited,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: artistStyle,
                            ),
                          ],
                        ],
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
  }
}

/// Right-hand player panel. The slot width and the card slide together.
class _PlayerSidePanel extends ConsumerStatefulWidget {
  const _PlayerSidePanel({
    required this.open,
    required this.width,
    required this.child,
  });

  final bool open;
  final double width;
  final Widget child;

  @override
  ConsumerState<_PlayerSidePanel> createState() => _PlayerSidePanelState();
}

class _PlayerSidePanelState extends ConsumerState<_PlayerSidePanel>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 250);

  late final AnimationController _controller;
  late final CurvedAnimation _curve;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _duration,
      value: widget.open ? 1 : 0,
    );
    _curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeOutCubic,
    );
  }

  @override
  void didUpdateWidget(covariant _PlayerSidePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.open != widget.open) _sync();
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _sync() {
    final reduce = ref.read(settingsProvider).reduceEffects;
    _controller.duration = reduce ? Duration.zero : _duration;
    if (widget.open) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(settingsProvider.select((s) => s.reduceEffects), (prev, next) {
      _sync();
    });
    return AnimatedBuilder(
      animation: _curve,
      builder: (context, child) {
        final t = _curve.value;
        return ClipRect(
          child: Align(
            alignment: Alignment.centerRight,
            widthFactor: t,
            child: FractionalTranslation(
              translation: Offset(1 - t, 0),
              child: child,
            ),
          ),
        );
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final height = constraints.maxHeight;
          return SizedBox(
            width: widget.width,
            height: height.isFinite ? height : null,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 16, 12),
              child: PlayerSurfaceCard(
                padding: EdgeInsets.zero,
                child: widget.child,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _QueueDrawer extends ConsumerWidget {
  const _QueueDrawer();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 56,
          child: Row(
            children: [
              const SizedBox(width: 16),
              Expanded(
                child: Text(l10n.queue, style: theme.textTheme.titleMedium),
              ),
              IconButton(
                tooltip: l10n.close,
                onPressed: () {
                  ref.read(playerQueueDrawerProvider.notifier).set(false);
                  if (ref.read(playerSubViewProvider) == PlayerSubView.queue) {
                    ref
                        .read(playerSubViewProvider.notifier)
                        .set(PlayerSubView.none);
                  }
                },
                icon: Icon(
                  LucideIcons.x,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const Expanded(child: QueueSheet()),
      ],
    );
  }
}

class _InsightsDrawer extends StatelessWidget {
  const _InsightsDrawer();

  @override
  Widget build(BuildContext context) {
    return const SingleChildScrollView(child: PlayerInsightsCard());
  }
}

/// Bottom transport and identity bar for the wide/tablet full player.
@visibleForTesting
class WidePlayerBottomBar extends ConsumerWidget {
  const WidePlayerBottomBar({
    super.key,
    required this.currentSong,
    required this.videoId,
    required this.artUrl,
    required this.playerState,
    required this.playerNotifier,
    required this.hasSleepTimer,
    required this.activeView,
    required this.compactActions,
  });

  final MediaItem currentSong;
  final String videoId;
  final String? artUrl;
  final PlayerState playerState;
  final PlayerNotifier playerNotifier;
  final bool hasSleepTimer;
  final PlayerSubView activeView;
  final bool compactActions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final pc = PlayerColors.of(context);
    final isEpisode = QueueTrack.fromMediaItem(currentSong).isEpisode;
    final showYtmLike =
        !isEpisode && ref.watch(youtubeAccountProvider).signedIn;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.14),
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: SizedBox(
          height: 96,
          child: Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    SizedBox(
                      width: 56,
                      height: 56,
                      child: Artwork(
                        artUrl: artUrl,
                        size: 56,
                        minSize: 48,
                        mini: true,
                        videoId: videoId,
                        isSwitching: playerState.isSwitching,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            currentSong.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: pc.titlePrimary,
                            ),
                          ),
                          Text(
                            currentSong.artist ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: pc.subtitle,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (showYtmLike) ...[
                      YtmPlayerLikeButton(videoId: videoId, iconSize: 22),
                      const SizedBox(width: 2),
                    ],
                    buildLikeButton(context, ref, currentSong),
                    const SizedBox(width: 8),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ProgressBarWidget(
                      position: playerState.position,
                      duration: playerState.duration,
                      disabled: playerState.isRestoring,
                      isPlaying: playerState.isPlaying,
                      density: ProgressBarDensity.comfortable,
                      onSeek: (pos) =>
                          ref.read(playerStateProvider.notifier).seek(pos),
                    ),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: const PlayerControls(),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: buildBottomActionsRow(
                  context,
                  ref,
                  hasSleepTimer,
                  playerNotifier,
                  activeView,
                  queueOpensDrawer: true,
                  showRelatedToggle: false,
                  compactActions: compactActions,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

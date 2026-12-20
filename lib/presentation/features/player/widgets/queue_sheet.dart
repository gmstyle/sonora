import 'dart:ui';

import 'package:audio_service/audio_service.dart';
import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/queue_track.dart';
import '../../../../core/theme/player_colors.dart';
import '../../../../core/extensions/duration_ext.dart';
import '../../../../l10n/app_localizations.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/player_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../providers/connectivity_provider.dart';
import '../../../providers/action_feedback_provider.dart';
import '../../../providers/watch_queue_tuner_provider.dart';
import '../../../shared/widgets/explicit_badge.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import '../../../shared/widgets/video_badge.dart';

const double _kQueueTileHeight = 68;
const double _kAccentRailWidth = 3;
const double _kSectionHeaderExtent = 48;
const double _kTunerChipsExtent = 44;
const double _kHintExtent = 40;

class QueueSheet extends ConsumerStatefulWidget {
  const QueueSheet({super.key});

  @override
  ConsumerState<QueueSheet> createState() => _QueueSheetState();
}

class _QueueSheetState extends ConsumerState<QueueSheet> {
  final ScrollController _scrollController = ScrollController();

  bool _userHasScrolled = false;
  bool _isProgrammaticScroll = false;
  bool _didInitialCenter = false;
  bool _revealList = false;
  bool _showNowPlayingChip = false;
  bool _currentIsAbove = false;
  int _centerRetries = 0;
  String? _lastTrackId;
  int? _lastTrackIndex;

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
    if (_isProgrammaticScroll) return;
    _userHasScrolled = true;
    _updateCurrentVisibility();
  }

  void _markBrowsing() {
    _userHasScrolled = true;
  }

  void _scheduleCenterOnCurrent({required bool force}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _centerOnCurrent(force: force);
    });
  }

  void _scheduleUpdateCurrentVisibility() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _updateCurrentVisibility();
    });
  }

  /// Scroll offset that places [tileTop] at the vertical center of the viewport.
  double _centeredOffsetForTileTop(double tileTop) {
    final viewport = _scrollController.position.viewportDimension;
    return tileTop + (_kQueueTileHeight / 2) - (viewport / 2);
  }

  /// Estimate the Y of the current tile's top inside the scroll content.
  /// Fixed tile/header extents keep this reliable even before the tile is built
  /// (lazy slivers), which is why ensureVisible alone failed on reopen.
  double _estimateCurrentTileTop({
    required int currentIndex,
    required int userCount,
    required int? upNextStartIndex,
    required bool userEmpty,
    bool hasTunerChips = false,
  }) {
    var y = _kSectionHeaderExtent; // "In coda" header

    if (userEmpty) {
      y += _kHintExtent;
    } else if (currentIndex < userCount) {
      return y + currentIndex * _kQueueTileHeight;
    } else {
      y += userCount * _kQueueTileHeight;
    }

    y += _kSectionHeaderExtent; // "Up Next" header
    if (hasTunerChips) y += _kTunerChipsExtent;

    final start = upNextStartIndex ?? userCount;
    final localIndex = (currentIndex - start).clamp(0, 1 << 30);
    return y + localIndex * _kQueueTileHeight;
  }

  int _resolveCurrentIndex(PlayerState playerState) {
    final currentIndex = playerState.currentIndex;
    final currentSongId = playerState.currentSong?.id;
    if (currentSongId != null &&
        currentIndex >= 0 &&
        currentIndex < playerState.queue.length &&
        playerState.queue[currentIndex].id == currentSongId) {
      return currentIndex;
    }
    if (currentSongId != null) {
      final byId = playerState.queue.indexWhere((e) => e.id == currentSongId);
      if (byId >= 0) return byId;
    }
    return currentIndex.clamp(
      0,
      (playerState.queue.length - 1).clamp(0, 1 << 30),
    );
  }

  void _updateCurrentVisibility() {
    if (!_scrollController.hasClients || !_revealList) {
      if (_showNowPlayingChip) {
        setState(() => _showNowPlayingChip = false);
      }
      return;
    }

    final playerState = ref.read(playerStateProvider);
    if (playerState.queue.isEmpty) {
      if (_showNowPlayingChip) {
        setState(() => _showNowPlayingChip = false);
      }
      return;
    }

    final index = _resolveCurrentIndex(playerState);
    final hasTunerChips =
        !ref.read(isOfflineProvider) &&
        ref.read(settingsProvider).autoPlayUpNext &&
        ref.read(watchQueueTunerProvider).hasChips;
    final tileTop = _estimateCurrentTileTop(
      currentIndex: index,
      userCount: playerState.userQueue.length,
      upNextStartIndex: playerState.upNextStartIndex,
      userEmpty: playerState.userQueue.isEmpty,
      hasTunerChips: hasTunerChips,
    );
    final tileBottom = tileTop + _kQueueTileHeight;
    final scrollOffset = _scrollController.offset;
    final viewport = _scrollController.position.viewportDimension;
    final margin = _kQueueTileHeight / 2;
    final visibleTop = scrollOffset + margin;
    final visibleBottom = scrollOffset + viewport - margin;

    final offscreen = tileBottom < visibleTop || tileTop > visibleBottom;
    final above = tileBottom < visibleTop;

    if (offscreen != _showNowPlayingChip ||
        (offscreen && above != _currentIsAbove)) {
      setState(() {
        _showNowPlayingChip = offscreen;
        _currentIsAbove = above;
      });
    }
  }

  Future<void> _centerOnCurrent({required bool force}) async {
    if (!force && _userHasScrolled) {
      _updateCurrentVisibility();
      return;
    }

    if (!_scrollController.hasClients) {
      if (_centerRetries < 12) {
        _centerRetries++;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _centerOnCurrent(force: force);
        });
      }
      return;
    }

    final playerState = ref.read(playerStateProvider);
    if (playerState.queue.isEmpty) {
      if (!_revealList || _showNowPlayingChip) {
        setState(() {
          _revealList = true;
          _showNowPlayingChip = false;
        });
      }
      return;
    }

    final index = _resolveCurrentIndex(playerState);
    final userCount = playerState.userQueue.length;
    final hasTunerChips =
        !ref.read(isOfflineProvider) &&
        ref.read(settingsProvider).autoPlayUpNext &&
        ref.read(watchQueueTunerProvider).hasChips;
    final tileTop = _estimateCurrentTileTop(
      currentIndex: index,
      userCount: userCount,
      upNextStartIndex: playerState.upNextStartIndex,
      userEmpty: playerState.userQueue.isEmpty,
      hasTunerChips: hasTunerChips,
    );

    final maxExtent = _scrollController.position.maxScrollExtent;
    // Content extent may not be ready on the very first frame after open.
    if (maxExtent <= 0 && index > 1 && _centerRetries < 12) {
      _centerRetries++;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _centerOnCurrent(force: force);
      });
      return;
    }

    final target = _centeredOffsetForTileTop(tileTop).clamp(0.0, maxExtent);

    _isProgrammaticScroll = true;
    _centerRetries = 0;
    try {
      // Offset estimate is enough: no GlobalKey/ensureVisible (those conflict
      // with SliverReorderableList's drag proxy — Duplicate GlobalKey).
      _scrollController.jumpTo(target);
    } finally {
      if (mounted) {
        _isProgrammaticScroll = false;
        setState(() {
          _revealList = true;
          _showNowPlayingChip = false;
        });
      }
    }
  }

  /// Open / reopen / chip tap: re-enable follow and force-center.
  void _resetAndCenterForOpen() {
    _userHasScrolled = false;
    _didInitialCenter = true;
    _centerRetries = 0;
    _showNowPlayingChip = false;
    _scheduleCenterOnCurrent(force: true);
  }

  void _onNowPlayingChipTap() {
    _resetAndCenterForOpen();
  }

  Future<void> _confirmClearQueue(
    BuildContext context,
    PlayerNotifier notifier,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.clearQueueConfirmTitle),
        content: Text(l10n.clearQueueConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.clearQueue),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await notifier.clearQueue();
    }
  }

  /// Track change while the queue is open: follow only if user is not browsing.
  void _onCurrentTrackChanged(String? songId, int index) {
    final changed = songId != _lastTrackId || index != _lastTrackIndex;
    if (!changed && _didInitialCenter) return;

    _lastTrackId = songId;
    _lastTrackIndex = index;

    if (!_didInitialCenter) {
      _resetAndCenterForOpen();
      return;
    }

    if (_userHasScrolled) {
      _scheduleUpdateCurrentVisibility();
    } else {
      _scheduleCenterOnCurrent(force: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final playerState = ref.watch(playerStateProvider);
    final notifier = ref.read(playerStateProvider.notifier);
    final pc = PlayerColors.of(context);
    final theme = Theme.of(context);

    final userQueue = playerState.userQueue;
    final upNextQueue = playerState.upNextQueue;
    final currentIndex = playerState.currentIndex;
    final currentSongId = playerState.currentSong?.id;
    final unplayableIds = playerState.unplayableVideoIds;
    final autoplayEnabled = ref.watch(
      settingsProvider.select((s) => s.autoPlayUpNext),
    );
    final isOffline = ref.watch(isOfflineProvider);
    final tunerState = ref.watch(watchQueueTunerProvider);
    final showTunerChips = !isOffline && autoplayEnabled && tunerState.hasChips;

    // Prefer index when it already points at currentSong; if index is stale
    // (e.g. cold-start queueIndex never published), fall back to identity so
    // the playing tile still matches the mini player.
    final indexPointsAtSong =
        currentSongId != null &&
        currentIndex >= 0 &&
        currentIndex < playerState.queue.length &&
        playerState.queue[currentIndex].id == currentSongId;
    bool isCurrentAt(int globalIndex, MediaItem item) {
      if (indexPointsAtSong) return globalIndex == currentIndex;
      if (currentSongId != null) return item.id == currentSongId;
      return globalIndex == currentIndex;
    }

    ref.listen(
      playerStateProvider.select(
        (s) =>
            (s.currentIndex, s.currentSong?.id, s.isQueueSynced, s.isRestoring),
      ),
      (prev, next) {
        final (index, songId, synced, restoring) = next;
        if (restoring || !synced) return;
        _onCurrentTrackChanged(songId, index);
      },
    );

    // Re-open of the queue sub-view (widget may be remounted; also covers
    // cases where state is preserved across toggles).
    ref.listen(playerSubViewProvider, (prev, next) {
      if (next == PlayerSubView.queue && prev != PlayerSubView.queue) {
        _revealList = false;
        _didInitialCenter = false;
        _resetAndCenterForOpen();
      }
    });

    if (playerState.isRestoring || !playerState.isQueueSynced) {
      _didInitialCenter = false;
      _revealList = false;
      _showNowPlayingChip = false;
      return const ShimmerLoading(variant: ShimmerVariant.queue);
    }
    if (userQueue.isEmpty && upNextQueue.isEmpty) {
      return _EmptyState(pc: pc);
    }

    // First ready frame: center even if listen didn't fire (same values).
    if (!_didInitialCenter) {
      final songId = currentSongId;
      final index = currentIndex;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _didInitialCenter) return;
        _onCurrentTrackChanged(songId, index);
      });
    }

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (_isProgrammaticScroll) return false;
        if (notification is UserScrollNotification ||
            (notification is ScrollUpdateNotification &&
                notification.dragDetails != null)) {
          _markBrowsing();
        }
        return false;
      },
      child: Stack(
        children: [
          Opacity(
            opacity: _revealList ? 1 : 0,
            child: CustomScrollView(
              controller: _scrollController,
              slivers: [
                // ── Header "In coda" (user queue) ──────────────────────────
                SliverToBoxAdapter(
                  child: _SectionHeader(
                    icon: LucideIcons.listMusic,
                    title: AppLocalizations.of(context)!.playingNext,
                    count: userQueue.length,
                    pc: pc,
                    theme: theme,
                    onClear: userQueue.isEmpty
                        ? null
                        : () => _confirmClearQueue(context, notifier),
                  ),
                ),
                if (userQueue.isNotEmpty)
                  SliverReorderableList(
                    itemCount: userQueue.length,
                    itemExtent: _kQueueTileHeight,
                    proxyDecorator: (child, index, animation) =>
                        Material(color: Colors.transparent, child: child),
                    onReorderItem: (oldIndex, newIndex) {
                      // Items in userQueue live at the head of the global queue
                      // (indices 0 .. upNextStartIndex-1, or the whole queue
                      // when upnext is empty).
                      final start =
                          playerState.upNextStartIndex ??
                          playerState.queue.length;
                      if (oldIndex < 0 || oldIndex >= start) return;
                      if (newIndex < 0 || newIndex > start) return;
                      if (oldIndex == newIndex) return;
                      _markBrowsing();
                      notifier.moveQueueItem(oldIndex, newIndex);
                    },
                    itemBuilder: (context, index) {
                      final item = userQueue[index];
                      final isCurrent = isCurrentAt(index, item);
                      final isUnplayable = unplayableIds.contains(item.id);
                      final queueId =
                          item.extras?['queueId'] as String? ?? item.id;
                      return ReorderableDelayedDragStartListener(
                        key: ValueKey('user_$queueId'),
                        index: index,
                        // Dragging the playing item used to clone a GlobalKey into
                        // the reorder proxy (Duplicate GlobalKey / layout crash).
                        // Keep the current row fixed; reorder only non-current.
                        enabled: !isCurrent && !isUnplayable,
                        child: _QueueItem(
                          item: item,
                          isCurrent: isCurrent && !isUnplayable,
                          isUnplayable: isUnplayable,
                          pc: pc,
                          onRemove: () => notifier.removeAt(index),
                          onTap: isUnplayable
                              ? () {
                                  final l10n = AppLocalizations.of(context);
                                  if (l10n != null) {
                                    ref
                                        .read(actionFeedbackProvider.notifier)
                                        .report(
                                          l10n.trackUnplayable(item.title),
                                          kind: FeedbackKind.error,
                                        );
                                  }
                                }
                              : () => notifier.skipToIndex(index),
                        ),
                      );
                    },
                  )
                else
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: _kHintExtent,
                      child: _Hint(
                        text: AppLocalizations.of(context)!.userQueueEmpty,
                        pc: pc,
                      ),
                    ),
                  ),

                // ── Header "Up Next" (autoplay) ────────────────────────────
                SliverToBoxAdapter(
                  child: _SectionHeader(
                    icon: LucideIcons.infinity,
                    title: AppLocalizations.of(context)!.upNext,
                    count: upNextQueue.length,
                    pc: pc,
                    theme: theme,
                    autoplayEnabled: autoplayEnabled,
                    onAutoplayToggle: isOffline
                        ? null
                        : () {
                            ref
                                .read(settingsProvider.notifier)
                                .setAutoPlayUpNext(!autoplayEnabled);
                          },
                  ),
                ),
                if (showTunerChips)
                  SliverToBoxAdapter(
                    child: _WatchTunerChipBar(
                      chips: tunerState.chips,
                      applyingChipKey: tunerState.applyingChipKey,
                      pc: pc,
                      onSelect: (chip) async {
                        final ok = await ref
                            .read(watchQueueTunerProvider.notifier)
                            .selectChip(chip);
                        if (!ok && context.mounted) {
                          ref
                              .read(actionFeedbackProvider.notifier)
                              .report(
                                AppLocalizations.of(context)!.failedToTuneQueue,
                                kind: FeedbackKind.error,
                              );
                        }
                      },
                    ),
                  ),
                if (upNextQueue.isNotEmpty)
                  SliverFixedExtentList(
                    itemExtent: _kQueueTileHeight,
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final item = upNextQueue[index];
                      final globalIndex =
                          (playerState.upNextStartIndex ?? 0) + index;
                      final isCurrent = isCurrentAt(globalIndex, item);
                      final isUnplayable = unplayableIds.contains(item.id);
                      return _QueueItem(
                        key: ValueKey(
                          'upnext_${item.extras?['queueId'] ?? item.id}',
                        ),
                        item: item,
                        isCurrent: isCurrent && !isUnplayable,
                        isUnplayable: isUnplayable,
                        pc: pc,
                        onRemove: null,
                        onTap: isUnplayable
                            ? () {
                                final l10n = AppLocalizations.of(context);
                                if (l10n != null) {
                                  ref
                                      .read(actionFeedbackProvider.notifier)
                                      .report(
                                        l10n.trackUnplayable(item.title),
                                        kind: FeedbackKind.error,
                                      );
                                }
                              }
                            : () => notifier.skipToIndex(globalIndex),
                      );
                    }, childCount: upNextQueue.length),
                  )
                else
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: _kHintExtent,
                      child: _Hint(
                        text: autoplayEnabled
                            ? AppLocalizations.of(context)!.upNextWillPopulate
                            : AppLocalizations.of(context)!.autoplayDisabled,
                        pc: pc,
                      ),
                    ),
                  ),

                const SliverToBoxAdapter(child: SizedBox(height: 80)),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 24,
            child: IgnorePointer(
              ignoring: !_showNowPlayingChip,
              child: Center(
                child: AnimatedSlide(
                  offset: _showNowPlayingChip
                      ? Offset.zero
                      : const Offset(0, 0.35),
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  child: AnimatedOpacity(
                    opacity: _showNowPlayingChip ? 1 : 0,
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut,
                    child: _NowPlayingChip(
                      pc: pc,
                      label: AppLocalizations.of(context)!.queueNowPlayingChip,
                      currentIsAbove: _currentIsAbove,
                      onTap: _onNowPlayingChipTap,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Now playing chip ────────────────────────────────────────────────────────

class _NowPlayingChip extends StatelessWidget {
  final PlayerColors pc;
  final String label;
  final bool currentIsAbove;
  final VoidCallback onTap;

  const _NowPlayingChip({
    required this.pc,
    required this.label,
    required this.currentIsAbove,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Ink(
          decoration: BoxDecoration(
            color: const Color(0xB3000000),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    currentIsAbove
                        ? LucideIcons.arrowUpToLine
                        : LucideIcons.arrowDownToLine,
                    size: 16,
                    color: pc.iconPrimary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: TextStyle(
                      color: pc.titlePrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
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

// ── Section header ──────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final int count;
  final PlayerColors pc;
  final ThemeData theme;
  final bool? autoplayEnabled;
  final VoidCallback? onAutoplayToggle;
  final VoidCallback? onClear;

  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.count,
    required this.pc,
    required this.theme,
    this.autoplayEnabled,
    this.onAutoplayToggle,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _kSectionHeaderExtent,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
        child: Row(
          children: [
            Icon(icon, size: 18, color: pc.labelMuted),
            const SizedBox(width: 8),
            Text(
              title.toUpperCase(),
              style: theme.textTheme.labelSmall?.copyWith(
                color: pc.labelMuted,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: pc.labelMuted.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: pc.labelMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const Spacer(),
            if (onClear != null && count > 0)
              TextButton(
                onPressed: onClear,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(AppLocalizations.of(context)!.clearQueue),
              ),
            if (autoplayEnabled != null && onAutoplayToggle != null)
              IconButton(
                tooltip: autoplayEnabled!
                    ? AppLocalizations.of(context)!.autoplayDisable
                    : AppLocalizations.of(context)!.autoplayEnable,
                icon: Icon(
                  autoplayEnabled!
                      ? LucideIcons.toggleRight
                      : LucideIcons.toggleLeft,
                  size: 22,
                  color: autoplayEnabled! ? pc.iconPrimary : pc.iconSecondary,
                ),
                onPressed: onAutoplayToggle,
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
      ),
    );
  }
}

// ── Queue item ─────────────────────────────────────────────────────────────

class _QueueItem extends StatelessWidget {
  final MediaItem item;
  final bool isCurrent;
  final bool isUnplayable;
  final PlayerColors pc;
  final VoidCallback? onRemove;
  final VoidCallback? onTap;

  const _QueueItem({
    super.key,
    required this.item,
    required this.isCurrent,
    this.isUnplayable = false,
    required this.pc,
    this.onRemove,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final track = QueueTrack.fromMediaItem(item);
    final isUpNext = item.extras?['section'] == 'upnext';
    final opacity = isUnplayable
        ? 0.5
        : isCurrent
        ? 1.0
        : isUpNext
        ? 0.7
        : 0.9;
    final duration = item.duration;
    final durationLabel = duration != null && duration > Duration.zero
        ? duration.format()
        : null;
    final artist = item.artist ?? '';
    final subtitle = [
      if (artist.isNotEmpty) artist,
      ?durationLabel,
    ].join(' · ');

    return Opacity(
      opacity: opacity,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isCurrent ? null : onTap,
          child: SizedBox(
            height: _kQueueTileHeight,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  // Accent rail — reserved width so cover aligns for all rows
                  SizedBox(
                    width: _kAccentRailWidth,
                    child: isCurrent
                        ? DecoratedBox(
                            decoration: BoxDecoration(
                              color: pc.iconPrimary,
                              borderRadius: BorderRadius.circular(2),
                            ),
                            child: const SizedBox.expand(),
                          )
                        : null,
                  ),
                  const SizedBox(width: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          item.artUri != null
                              ? CachedNetworkImage(
                                  imageUrl: item.artUri!.toString(),
                                  fit: BoxFit.cover,
                                  errorWidget: (_, _, _) => Icon(
                                    LucideIcons.music,
                                    color: pc.iconSecondary,
                                  ),
                                )
                              : Icon(
                                  LucideIcons.music,
                                  color: pc.iconSecondary,
                                ),
                          if (track.isVideo)
                            const Positioned(
                              bottom: 0,
                              right: 0,
                              child: VideoBadge(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 3,
                                  vertical: 1,
                                ),
                                borderRadius: 3,
                              ),
                            ),
                          if (track.isEpisode)
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: _EpisodeQueueBadge(
                                label: AppLocalizations.of(context)!
                                    .episodeShort,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DefaultTextStyle(
                          style: TextStyle(
                            fontWeight: isCurrent
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isCurrent
                                ? pc.titlePrimary
                                : pc.titleSecondary,
                            fontSize: 15,
                          ),
                          child: Text.rich(
                            TextSpan(
                              children: [
                                if (track.isExplicit)
                                  const WidgetSpan(
                                    alignment: PlaceholderAlignment.middle,
                                    child: Padding(
                                      padding: EdgeInsets.only(right: 4),
                                      child: ExplicitBadge(),
                                    ),
                                  ),
                                TextSpan(text: item.title),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (subtitle.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: pc.subtitle, fontSize: 13),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (isUnplayable)
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: Icon(
                        LucideIcons.ban,
                        size: 18,
                        color: pc.iconSecondary,
                      ),
                    ),
                  // Remove only on user-queue items; up-next is section-scoped
                  // (header ∞ + opacity) so per-tile infinity icons are omitted.
                  if (!isCurrent && onRemove != null)
                    IconButton(
                      icon: Icon(
                        LucideIcons.x,
                        size: 18,
                        color: pc.iconSecondary,
                      ),
                      onPressed: onRemove,
                      visualDensity: VisualDensity.compact,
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

class _EpisodeQueueBadge extends StatelessWidget {
  final String label;

  const _EpisodeQueueBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSecondaryContainer,
          fontWeight: FontWeight.bold,
          fontSize: 9,
        ),
      ),
    );
  }
}

// ── Empty state ────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final PlayerColors pc;
  const _EmptyState({required this.pc});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.listMusic, size: 40, color: pc.labelMuted),
          const SizedBox(height: 12),
          Text(
            AppLocalizations.of(context)!.queueIsEmpty,
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: pc.subtitle),
          ),
        ],
      ),
    );
  }
}

// ── Watch queue tuner chips ─────────────────────────────────────────────────

class _WatchTunerChipBar extends StatelessWidget {
  final List<WatchQueueChip> chips;
  final String? applyingChipKey;
  final PlayerColors pc;
  final ValueChanged<WatchQueueChip> onSelect;

  const _WatchTunerChipBar({
    required this.chips,
    required this.applyingChipKey,
    required this.pc,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Semantics(
      label: l10n.queueTuneLabel,
      child: SizedBox(
        height: _kTunerChipsExtent,
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(
            dragDevices: {
              PointerDeviceKind.touch,
              PointerDeviceKind.mouse,
              PointerDeviceKind.trackpad,
            },
          ),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            itemCount: chips.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final chip = chips[index];
              final key = watchQueueChipKey(chip);
              final isApplying = applyingChipKey == key;
              final selected = chip.isSelected;
              return Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: isApplying ? null : () => onSelect(chip),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? pc.accent.withValues(alpha: 0.22)
                          : Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: selected
                            ? pc.accent.withValues(alpha: 0.65)
                            : Colors.white.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isApplying) ...[
                          SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(
                              strokeWidth: 1.8,
                              color: pc.accent,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Text(
                          chip.title,
                          style: TextStyle(
                            color: selected
                                ? pc.titlePrimary
                                : pc.titleSecondary,
                            fontSize: 13,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

// ── Hint text under an empty section ───────────────────────────────────────

class _Hint extends StatelessWidget {
  final String text;
  final PlayerColors pc;
  const _Hint({required this.text, required this.pc});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      child: Text(text, style: TextStyle(color: pc.subtitle, fontSize: 13)),
    );
  }
}

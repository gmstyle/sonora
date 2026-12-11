import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' as intl;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/library_models.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../shared/utils/history_actions.dart';
import '../../../shared/widgets/collection_shimmer.dart';
import '../../../shared/widgets/context_menu_sheet.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/error_retry_widget.dart';
import '../../../shared/widgets/song_tile.dart';
import '../../../shared/widgets/thumbnail_widget.dart';
import '../providers/library_provider.dart';

sealed class _HistoryListItem {
  const _HistoryListItem();
}

final class _HistorySummaryItem extends _HistoryListItem {
  final int shown;
  final int total;
  final bool hasMore;

  const _HistorySummaryItem({
    required this.shown,
    required this.total,
    required this.hasMore,
  });
}

final class _HistoryDateHeader extends _HistoryListItem {
  final String label;

  const _HistoryDateHeader(this.label);
}

final class _HistoryTrackItem extends _HistoryListItem {
  final HistoryModel entry;

  const _HistoryTrackItem(this.entry);
}

final class _HistoryLoadMoreItem extends _HistoryListItem {
  final bool isLoadingMore;

  const _HistoryLoadMoreItem({required this.isLoadingMore});
}

class HistoryTab extends ConsumerWidget {
  const HistoryTab({super.key});

  String _dateBucketLabel(
    DateTime playedAt,
    DateTime now,
    AppLocalizations l10n,
  ) {
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(playedAt.year, playedAt.month, playedAt.day);
    final diffDays = today.difference(day).inDays;

    if (diffDays <= 0) return l10n.historyToday;
    if (diffDays == 1) return l10n.historyYesterday;
    if (diffDays < 7) return l10n.historyLast7Days;
    if (playedAt.year == now.year && playedAt.month == now.month) {
      return l10n.historyThisMonth;
    }
    try {
      final formatted = intl.DateFormat.yMMMM(l10n.localeName).format(playedAt);
      if (formatted.isEmpty) return '${playedAt.month}/${playedAt.year}';
      return formatted[0].toUpperCase() + formatted.substring(1);
    } catch (_) {
      return '${playedAt.month}/${playedAt.year}';
    }
  }

  List<_HistoryListItem> _buildItems({
    required List<HistoryModel> history,
    required int totalCount,
    required bool hasMore,
    required bool isLoadingMore,
    required bool groupByDate,
    required DateTime now,
    required AppLocalizations l10n,
  }) {
    final items = <_HistoryListItem>[
      _HistorySummaryItem(
        shown: history.length,
        total: totalCount,
        hasMore: hasMore,
      ),
    ];

    String? lastBucket;
    for (final entry in history) {
      if (groupByDate) {
        final bucket = _dateBucketLabel(entry.playedAt, now, l10n);
        if (bucket != lastBucket) {
          items.add(_HistoryDateHeader(bucket));
          lastBucket = bucket;
        }
      }
      items.add(_HistoryTrackItem(entry));
    }

    if (hasMore) {
      items.add(_HistoryLoadMoreItem(isLoadingMore: isLoadingMore));
    }
    return items;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(sortedHistoryProvider);
    final totalCountAsync = ref.watch(historyTotalCountProvider);
    final sortType = ref.watch(librarySortTypeProvider);
    final selection = ref.watch(historySelectionProvider);
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return async.when(
      skipLoadingOnReload: true,
      skipLoadingOnRefresh: true,
      loading: () => const LibraryCollectionShimmer(grid: false),
      error: (e, _) => ErrorRetryWidget(
        message: l10n.failedToLoadHistory,
        onRetry: () => ref.invalidate(libraryHistoryProvider),
      ),
      data: (history) {
        if (history.isEmpty) {
          return EmptyStateWidget(
            icon: LucideIcons.history,
            title: l10n.noListeningHistory,
            body: l10n.noListeningHistoryHint,
            buttonLabel: l10n.goToSearch,
            onButtonPressed: () => context.go('/search'),
          );
        }

        final totalCount = totalCountAsync.asData?.value ?? history.length;
        final effectiveTotal = totalCount < history.length
            ? history.length
            : totalCount;
        final hasMore = history.length < effectiveTotal;
        final isLoadingMore = async.isLoading && async.hasValue;
        final groupByDate =
            sortType == LibrarySortType.recentlyAdded ||
            sortType == LibrarySortType.leastRecentlyAdded;
        final now = DateTime.now();

        final items = _buildItems(
          history: history,
          totalCount: effectiveTotal,
          hasMore: hasMore,
          isLoadingMore: isLoadingMore,
          groupByDate: groupByDate,
          now: now,
          l10n: l10n,
        );

        return RefreshIndicator(
          onRefresh: () => ref.refresh(libraryHistoryProvider.future),
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (notification is ScrollUpdateNotification &&
                  notification.metrics.extentAfter < 300 &&
                  hasMore &&
                  !isLoadingMore) {
                ref.read(historyPageLimitProvider.notifier).loadMore();
              }
              return false;
            },
            child: ListView.builder(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).padding.bottom + 16,
              ),
              itemCount: items.length,
              itemBuilder: (_, i) {
                final item = items[i];
                switch (item) {
                  case _HistorySummaryItem(
                    :final shown,
                    :final total,
                    :final hasMore,
                  ):
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Text(
                        hasMore
                            ? l10n.historyShowingOf(shown, total)
                            : l10n.historyCountTotal(total),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  case _HistoryDateHeader(:final label):
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Text(
                        label,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    );
                  case _HistoryLoadMoreItem(:final isLoadingMore):
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: isLoadingMore
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : OutlinedButton(
                                onPressed: () => ref
                                    .read(historyPageLimitProvider.notifier)
                                    .loadMore(),
                                child: Text(l10n.loadMore),
                              ),
                      ),
                    );
                  case _HistoryTrackItem(entry: final h):
                    final isEpisode = h.contentType == 'episode';
                    final isSelecting = selection.isSelecting;
                    final isSelected = selection.selectedIds.contains(
                      h.videoId,
                    );

                    void removeSingle() {
                      unawaited(
                        removeHistoryEntriesWithFeedback(ref, l10n, [h]),
                      );
                    }

                    final tile = SongTile(
                      videoId: h.videoId,
                      title: h.title,
                      artist: isEpisode
                          ? '${l10n.episode} · ${h.artist}'
                          : h.artist,
                      thumbnailUrl: h.thumbnailUrl,
                      duration: h.duration,
                      isVideo: h.isVideo,
                      isExplicit: h.isExplicit,
                      leadingOverride: isSelecting
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Checkbox(
                                  value: isSelected,
                                  visualDensity: VisualDensity.compact,
                                  onChanged: (_) => ref
                                      .read(historySelectionProvider.notifier)
                                      .toggle(h.videoId),
                                ),
                                const SizedBox(width: 4),
                                ThumbnailWidget(
                                  imageUrl: h.thumbnailUrl,
                                  size: 48,
                                  shape: ThumbnailShape.rounded,
                                ),
                              ],
                            )
                          : null,
                      trailingActions: isSelecting
                          ? null
                          : [
                              IconButton(
                                icon: const Icon(LucideIcons.x, size: 18),
                                onPressed: removeSingle,
                                visualDensity: VisualDensity.compact,
                                color: colorScheme.onSurfaceVariant,
                                tooltip: l10n.removeFromHistory,
                              ),
                            ],
                      onRemoveFromHistory: isSelecting ? null : removeSingle,
                      onTap: isSelecting
                          ? () => ref
                                .read(historySelectionProvider.notifier)
                                .toggle(h.videoId)
                          : (isEpisode
                                ? () => context.push('/episode/${h.videoId}')
                                : null),
                      onLongPress: isSelecting
                          ? () {}
                          : (isEpisode
                                ? () => ContextMenuSheet.showForEpisode(
                                    context,
                                    videoId: h.videoId,
                                    name: h.title,
                                    podcastName: h.artist,
                                    podcastBrowseId: h.podcastBrowseId,
                                    thumbnailUrl: h.thumbnailUrl,
                                    onRemoveFromHistory: removeSingle,
                                  )
                                : null),
                    );

                    if (!isSelecting) return tile;
                    return Material(
                      color: isSelected
                          ? colorScheme.secondaryContainer.withValues(
                              alpha: 0.35,
                            )
                          : Colors.transparent,
                      child: tile,
                    );
                }
              },
            ),
          ),
        );
      },
    );
  }
}

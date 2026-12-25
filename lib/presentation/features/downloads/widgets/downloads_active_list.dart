import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/extensions/duration_ext.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../providers/connectivity_provider.dart';
import '../../../providers/download_provider.dart';
import '../../../shared/widgets/thumbnail_widget.dart';
import 'download_group_actions.dart';

/// Scrollable list of in-flight, queued, completed, and failed downloads.
class ActiveDownloadsView extends ConsumerWidget {
  final double horizontalPadding;

  const ActiveDownloadsView({super.key, required this.horizontalPadding});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeDownloads = ref.watch(activeDownloadsProvider);
    final activeItems = [
      for (final d in activeDownloads.values)
        if (d.status == DownloadStatus.downloading) d,
      for (final d in activeDownloads.values)
        if (d.status == DownloadStatus.pending) d,
      for (final d in activeDownloads.values)
        if (d.status == DownloadStatus.completed ||
            d.status == DownloadStatus.error)
          d,
    ];

    return CustomScrollView(
      slivers: [
        _ActiveDownloadsSection(
          activeDownloads: activeItems,
          horizontalPadding: horizontalPadding,
          ref: ref,
        ),
        SliverPadding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).padding.bottom + 24,
          ),
        ),
      ],
    );
  }
}

class _ActiveDownloadsSection extends StatelessWidget {
  final List<ActiveDownload> activeDownloads;
  final double horizontalPadding;
  final WidgetRef ref;

  const _ActiveDownloadsSection({
    required this.activeDownloads,
    required this.horizontalPadding,
    required this.ref,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isOffline = ref.watch(isOfflineProvider);
    final batches = ref.watch(downloadBatchesProvider);
    final groups = _groupActive(activeDownloads, batches);
    final showCancelAll = groups.length > 1;
    final hasFailed = activeDownloads.any(
      (d) => d.status == DownloadStatus.error,
    );

    return SliverMainAxisGroup(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(horizontalPadding, 16, 8, 8),
          sliver: SliverToBoxAdapter(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.activeDownloads,
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                if (hasFailed)
                  TextButton(
                    onPressed: isOffline
                        ? null
                        : () => ref
                              .read(activeDownloadsProvider.notifier)
                              .retryAllFailed(),
                    child: Text(l10n.retryFailedDownloads),
                  ),
                if (showCancelAll)
                  TextButton(
                    onPressed: () =>
                        ref.read(activeDownloadsProvider.notifier).cancelAll(),
                    child: Text(l10n.cancelAllDownloads),
                  ),
              ],
            ),
          ),
        ),
        for (final group in groups) ...[
          if (group.batchId != null)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(horizontalPadding, 8, 8, 4),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        group.title,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    if (group.items.any(
                      (d) => d.status == DownloadStatus.error,
                    ))
                      TextButton(
                        onPressed: isOffline
                            ? null
                            : () => ref
                                  .read(activeDownloadsProvider.notifier)
                                  .retryBatchFailed(group.batchId!),
                        child: Text(l10n.retryFailedDownloads),
                      ),
                    TextButton(
                      onPressed: () => ref
                          .read(activeDownloadsProvider.notifier)
                          .cancelBatch(group.batchId!),
                      child: Text(l10n.cancelBatchDownload),
                    ),
                  ],
                ),
              ),
            ),
          SliverList(
            delegate: SliverChildBuilderDelegate((context, index) {
              final d = group.items[index];
              return _ActiveDownloadTile(
                download: d,
                horizontalPadding: horizontalPadding,
                ref: ref,
              );
            }, childCount: group.items.length),
          ),
        ],
      ],
    );
  }

  List<_ActiveGroup> _groupActive(
    List<ActiveDownload> items,
    Map<String, DownloadBatchProgress> batches,
  ) {
    final ordered = <_ActiveGroup>[];
    final indexByKey = <String, int>{};

    for (final item in items) {
      final key = item.batchId ?? 'single:${item.videoId}';
      final existingIndex = indexByKey[key];
      if (existingIndex != null) {
        ordered[existingIndex].items.add(item);
        continue;
      }

      final String title;
      if (item.batchId != null) {
        final batch = batches[item.batchId!];
        final name = batch?.name ?? item.batchName ?? '';
        final done = batch?.completed ?? 0;
        final total = batch?.total ?? item.batchTotal ?? 0;
        title = '$name · $done/$total';
      } else {
        title = item.title;
      }

      indexByKey[key] = ordered.length;
      ordered.add(
        _ActiveGroup(
          key: key,
          batchId: item.batchId,
          title: title,
          items: [item],
        ),
      );
    }

    for (final group in ordered) {
      if (group.batchId == null) continue;
      if (group.items.every((d) => d.collectionIndex == null)) continue;
      group.items.sort((a, b) {
        final aIndex = a.collectionIndex;
        final bIndex = b.collectionIndex;
        if (aIndex != null && bIndex != null) {
          return aIndex.compareTo(bIndex);
        }
        if (aIndex != null) return -1;
        if (bIndex != null) return 1;
        return 0;
      });
    }
    return ordered;
  }
}

class _ActiveGroup {
  final String key;
  final String? batchId;
  final String title;
  final List<ActiveDownload> items;

  _ActiveGroup({
    required this.key,
    required this.batchId,
    required this.title,
    required this.items,
  });
}

class _ActiveDownloadTile extends StatelessWidget {
  final ActiveDownload download;
  final double horizontalPadding;
  final WidgetRef ref;

  const _ActiveDownloadTile({
    required this.download,
    required this.horizontalPadding,
    required this.ref,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 4),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _buildThumbnail(context),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      download.title,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      download.artist,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    _buildStatusBlock(context, l10n, theme),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: _buildTrailing(context, l10n, theme),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThumbnail(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      children: [
        ThumbnailWidget(
          imageUrl: download.thumbnailUrl,
          size: 48,
          shape: ThumbnailShape.rounded,
        ),
        if (download.status == DownloadStatus.pending)
          _ThumbnailOverlay(
            icon: LucideIcons.clock,
            iconColor: theme.colorScheme.onInverseSurface,
          )
        else if (download.status == DownloadStatus.error)
          _ThumbnailOverlay(
            icon: LucideIcons.alertCircle,
            iconColor: theme.colorScheme.onError,
            scrim: theme.colorScheme.error.withValues(alpha: 0.75),
          )
        else if (download.status == DownloadStatus.completed)
          _ThumbnailOverlay(
            icon: LucideIcons.check,
            iconColor: theme.colorScheme.onPrimary,
            scrim: theme.colorScheme.primary.withValues(alpha: 0.75),
          ),
      ],
    );
  }

  Widget _buildStatusBlock(
    BuildContext context,
    AppLocalizations l10n,
    ThemeData theme,
  ) {
    switch (download.status) {
      case DownloadStatus.downloading:
        final remaining = download.remaining;
        final speed = download.speedBytesPerSec;
        final metaParts = [
          if (speed != null && speed > 0)
            '${formatDownloadBytes(speed.round())}/s',
          if (remaining != null) l10n.downloadTimeLeft(remaining.format()),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: download.progress),
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOut,
                    builder: (context, value, _) =>
                        LinearProgressIndicator(value: value),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${(download.progress * 100).round()}%',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            if (metaParts.isNotEmpty || download.totalBytes > 0) ...[
              const SizedBox(height: 4),
              Text(
                [
                  ...metaParts,
                  if (download.totalBytes > 0)
                    '${formatDownloadBytes(download.receivedBytes)}/${formatDownloadBytes(download.totalBytes)}',
                ].join(' · '),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        );
      case DownloadStatus.pending:
        return Text(
          l10n.downloadQueued,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        );
      case DownloadStatus.completed:
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 300),
          builder: (context, value, _) => LinearProgressIndicator(value: value),
        );
      case DownloadStatus.error:
        return Text(
          _errorMessage(context, download.error),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.error,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );
    }
  }

  Widget _buildTrailing(
    BuildContext context,
    AppLocalizations l10n,
    ThemeData theme,
  ) {
    switch (download.status) {
      case DownloadStatus.downloading:
      case DownloadStatus.pending:
        return IconButton(
          key: const ValueKey('cancel'),
          tooltip: l10n.cancelDownload,
          icon: Icon(LucideIcons.x, color: theme.colorScheme.onSurfaceVariant),
          onPressed: () => ref
              .read(activeDownloadsProvider.notifier)
              .cancelDownload(download.videoId),
          visualDensity: VisualDensity.compact,
        );
      case DownloadStatus.completed:
        return Icon(
          LucideIcons.checkCircle,
          key: const ValueKey('completed'),
          color: theme.colorScheme.primary,
          size: 24,
        );
      case DownloadStatus.error:
        final isOffline = ref.watch(isOfflineProvider);
        return IconButton(
          key: const ValueKey('retry'),
          icon: Icon(
            LucideIcons.refreshCw,
            color: isOffline
                ? theme.colorScheme.onSurfaceVariant
                : theme.colorScheme.error,
          ),
          onPressed: isOffline
              ? null
              : () => ref
                    .read(activeDownloadsProvider.notifier)
                    .retry(download.videoId),
          visualDensity: VisualDensity.compact,
        );
    }
  }

  String _errorMessage(BuildContext context, DownloadError? error) {
    final l10n = AppLocalizations.of(context)!;
    return switch (error) {
      DownloadError.wifiRestricted => l10n.downloadErrorWifi,
      DownloadError.network => l10n.downloadErrorNetwork,
      DownloadError.storage => l10n.downloadErrorStorage,
      DownloadError.unknown || null => l10n.downloadFailed,
    };
  }
}

class _ThumbnailOverlay extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color? scrim;

  const _ThumbnailOverlay({
    required this.icon,
    required this.iconColor,
    this.scrim,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: ColoredBox(
          color: scrim ?? Colors.black.withValues(alpha: 0.55),
          child: Icon(icon, size: 20, color: iconColor),
        ),
      ),
    );
  }
}

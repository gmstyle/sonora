// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/utils/layout_breakpoints.dart';
import '../../../../domain/models/library_models.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../providers/action_feedback_provider.dart';
import '../../../providers/library_notifier.dart';
import '../../../providers/settings_provider.dart';
import '../../../shared/utils/history_actions.dart';
import '../providers/library_provider.dart';

enum _ClearHistoryRange { lastHour, last24Hours, last7Days, all }

class LibraryHeaderControls extends ConsumerStatefulWidget {
  final bool showViewSwitcher;

  const LibraryHeaderControls({super.key, this.showViewSwitcher = false});

  @override
  ConsumerState<LibraryHeaderControls> createState() =>
      _LibraryHeaderControlsState();
}

class _LibraryHeaderControlsState extends ConsumerState<LibraryHeaderControls> {
  @override
  Widget build(BuildContext context) {
    final isGridView = ref.watch(settingsProvider).isLibraryGridView;
    final activeTab = ref.watch(libraryActiveTabProvider);
    final l10n = AppLocalizations.of(context)!;

    if (activeTab == LibraryTab.history) {
      final selection = ref.watch(historySelectionProvider);
      final history =
          ref.watch(libraryHistoryProvider).asData?.value ??
          const <HistoryModel>[];
      final totalCount =
          ref.watch(historyTotalCountProvider).asData?.value ?? history.length;
      if (selection.isSelecting) {
        final validIds = history.map((h) => h.videoId).toSet();
        final selectedInHistory = selection.selectedIds.intersection(validIds);
        final allSelected =
            validIds.isNotEmpty && selectedInHistory.length == validIds.length;
        final colorScheme = Theme.of(context).colorScheme;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: SizedBox(
            height: 48,
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(LucideIcons.x),
                  tooltip: l10n.cancel,
                  onPressed: () => ref
                      .read(historySelectionProvider.notifier)
                      .exitSelection(),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    l10n.selectedCount(selectedInHistory.length),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton(
                  icon: Icon(
                    allSelected
                        ? LucideIcons.squareMinus
                        : LucideIcons.checkCheck,
                  ),
                  tooltip: allSelected ? l10n.deselectAll : l10n.selectAll,
                  onPressed: validIds.isEmpty
                      ? null
                      : () {
                          final notifier = ref.read(
                            historySelectionProvider.notifier,
                          );
                          if (allSelected) {
                            notifier.clearSelection();
                          } else {
                            notifier.selectAll(validIds);
                          }
                        },
                ),
                IconButton(
                  icon: const Icon(LucideIcons.trash2),
                  color: selectedInHistory.isNotEmpty
                      ? colorScheme.error
                      : null,
                  tooltip: l10n.delete,
                  onPressed: selectedInHistory.isEmpty
                      ? null
                      : () => _deleteSelectedHistory(
                          context,
                          history,
                          selectedInHistory,
                        ),
                ),
              ],
            ),
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: SizedBox(
          height: 48,
          child: Row(
            children: [
              _buildSortButton(context),
              const Spacer(),
              IconButton(
                onPressed: history.isEmpty
                    ? null
                    : () => ref
                          .read(historySelectionProvider.notifier)
                          .enterSelection(),
                icon: const Icon(LucideIcons.listChecks),
                tooltip: l10n.selectItems,
              ),
              IconButton(
                onPressed: history.isEmpty
                    ? null
                    : () => _clearHistory(context, totalCount),
                icon: const Icon(LucideIcons.trash),
                tooltip: l10n.clear,
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            _buildSortButton(context),
            const Spacer(),
            if (widget.showViewSwitcher)
              IconButton(
                icon: Icon(
                  isGridView ? LucideIcons.list : LucideIcons.layoutGrid,
                ),
                tooltip: isGridView ? l10n.viewList : l10n.viewGrid,
                onPressed: () {
                  ref
                      .read(settingsProvider.notifier)
                      .setLibraryGridView(!isGridView);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _deleteSelectedHistory(
    BuildContext context,
    List<HistoryModel> history,
    Set<String> selectedIds,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final toDelete = history
        .where((h) => selectedIds.contains(h.videoId))
        .toList();
    ref.read(historySelectionProvider.notifier).exitSelection();
    unawaited(removeHistoryEntriesWithFeedback(ref, l10n, toDelete));
  }

  Future<void> _clearHistory(BuildContext context, int totalCount) async {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    var selected = _ClearHistoryRange.lastHour;

    final chosen = await showDialog<_ClearHistoryRange>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          Widget optionTile(_ClearHistoryRange value, String label) {
            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Radio<_ClearHistoryRange>(
                value: value,
                groupValue: selected,
                onChanged: (next) {
                  if (next != null) setDialogState(() => selected = next);
                },
              ),
              title: Text(label),
              onTap: () => setDialogState(() => selected = value),
            );
          }

          return AlertDialog(
            title: Text(l10n.clearHistory),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                optionTile(
                  _ClearHistoryRange.lastHour,
                  l10n.clearHistoryLastHour,
                ),
                optionTile(
                  _ClearHistoryRange.last24Hours,
                  l10n.clearHistoryLast24Hours,
                ),
                optionTile(
                  _ClearHistoryRange.last7Days,
                  l10n.clearHistoryLast7Days,
                ),
                optionTile(
                  _ClearHistoryRange.all,
                  l10n.clearHistoryAll(totalCount),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                style: selected == _ClearHistoryRange.all
                    ? FilledButton.styleFrom(
                        backgroundColor: colorScheme.error,
                        foregroundColor: colorScheme.onError,
                      )
                    : null,
                onPressed: () => Navigator.pop(ctx, selected),
                child: Text(l10n.clear),
              ),
            ],
          );
        },
      ),
    );
    if (chosen == null) return;

    final notifier = ref.read(libraryNotifierProvider.notifier);
    final feedback = ref.read(actionFeedbackProvider.notifier);
    switch (chosen) {
      case _ClearHistoryRange.lastHour:
        await notifier.deleteHistorySince(
          DateTime.now().subtract(const Duration(hours: 1)),
        );
      case _ClearHistoryRange.last24Hours:
        await notifier.deleteHistorySince(
          DateTime.now().subtract(const Duration(hours: 24)),
        );
      case _ClearHistoryRange.last7Days:
        await notifier.deleteHistorySince(
          DateTime.now().subtract(const Duration(days: 7)),
        );
      case _ClearHistoryRange.all:
        await notifier.clearHistory();
        ref.read(historyPageLimitProvider.notifier).reset();
    }
    feedback.report(l10n.listeningHistoryCleared);
  }

  Widget _buildSortButton(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final activeSort = ref.watch(librarySortTypeProvider);
    final isMobile = isCompactShell(MediaQuery.sizeOf(context));

    String label = '';
    switch (activeSort) {
      case LibrarySortType.recentlyAdded:
        label = l10n.recentlyAdded;
      case LibrarySortType.leastRecentlyAdded:
        label = l10n.leastRecentlyAdded;
      case LibrarySortType.alphabetical:
        label = l10n.alphabetical;
      case LibrarySortType.alphabeticalReverse:
        label = l10n.alphabeticalReverse;
    }

    if (isMobile) {
      return TextButton.icon(
        onPressed: () => _showSortBottomSheet(context),
        icon: const Icon(LucideIcons.arrowUpDown, size: 16),
        label: Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    } else {
      return PopupMenuButton<LibrarySortType>(
        initialValue: activeSort,
        onSelected: (value) {
          ref.read(librarySortTypeProvider.notifier).update(value);
        },
        itemBuilder: (context) => [
          PopupMenuItem(
            value: LibrarySortType.recentlyAdded,
            child: Text(l10n.recentlyAdded),
          ),
          PopupMenuItem(
            value: LibrarySortType.leastRecentlyAdded,
            child: Text(l10n.leastRecentlyAdded),
          ),
          PopupMenuItem(
            value: LibrarySortType.alphabetical,
            child: Text(l10n.alphabetical),
          ),
          PopupMenuItem(
            value: LibrarySortType.alphabeticalReverse,
            child: Text(l10n.alphabeticalReverse),
          ),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(LucideIcons.arrowUpDown, size: 16),
              const SizedBox(width: 8),
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  void _showSortBottomSheet(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final activeSort = ref.read(librarySortTypeProvider);

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  l10n.sortBy,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              const Divider(height: 1),
              _buildSortOptionTile(
                context,
                LibrarySortType.recentlyAdded,
                l10n.recentlyAdded,
                activeSort,
              ),
              _buildSortOptionTile(
                context,
                LibrarySortType.leastRecentlyAdded,
                l10n.leastRecentlyAdded,
                activeSort,
              ),
              _buildSortOptionTile(
                context,
                LibrarySortType.alphabetical,
                l10n.alphabetical,
                activeSort,
              ),
              _buildSortOptionTile(
                context,
                LibrarySortType.alphabeticalReverse,
                l10n.alphabeticalReverse,
                activeSort,
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSortOptionTile(
    BuildContext context,
    LibrarySortType value,
    String label,
    LibrarySortType activeSort,
  ) {
    final isSelected = value == activeSort;
    return ListTile(
      leading: Icon(
        isSelected ? LucideIcons.check : null,
        color: Theme.of(context).colorScheme.primary,
      ),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? Theme.of(context).colorScheme.primary : null,
        ),
      ),
      trailing: Radio<LibrarySortType>(
        value: value,
        groupValue: activeSort,
        onChanged: (newValue) {
          if (newValue != null) {
            ref.read(librarySortTypeProvider.notifier).update(newValue);
          }
          Navigator.pop(context);
        },
      ),
      onTap: () {
        ref.read(librarySortTypeProvider.notifier).update(value);
        Navigator.pop(context);
      },
    );
  }
}

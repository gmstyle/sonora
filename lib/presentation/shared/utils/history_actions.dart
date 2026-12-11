import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/library_models.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/action_feedback_provider.dart';
import '../../providers/android_tv_provider.dart';
import '../../providers/library_notifier.dart';

/// Removes [entries] from listening history and reports an action feedback toast.
/// On touch/desktop surfaces, includes an Undo action that restores the exact
/// removed rows (preserving `playedAt`, `playCount`, and episode metadata).
Future<void> removeHistoryEntriesWithFeedback(
  WidgetRef ref,
  AppLocalizations l10n,
  List<HistoryModel> entries,
) async {
  if (entries.isEmpty) return;

  // Capture notifiers and flags before awaiting so the Undo callback never
  // accesses a potentially disposed WidgetRef.
  final notifier = ref.read(libraryNotifierProvider.notifier);
  final feedback = ref.read(actionFeedbackProvider.notifier);
  final isTv = ref.read(isAndroidTvProvider);
  final snapshot = List<HistoryModel>.unmodifiable(entries);

  if (snapshot.length == 1) {
    await notifier.deleteHistoryEntry(snapshot.first.videoId);
  } else {
    await notifier.deleteHistoryEntries(
      snapshot.map((e) => e.videoId).toList(),
    );
  }

  final message = snapshot.length == 1
      ? l10n.removedFromHistory
      : l10n.removedItemsFromHistory(snapshot.length);

  feedback.report(
    message,
    actionLabel: isTv ? null : l10n.undo,
    onAction: isTv
        ? null
        : () => unawaited(notifier.restoreHistoryEntries(snapshot)),
  );
}

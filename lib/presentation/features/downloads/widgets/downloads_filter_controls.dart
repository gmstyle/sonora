import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/download_group.dart';
import '../../../../domain/utils/download_grouping.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../providers/download_provider.dart';

/// Localized label for a [DownloadFilterCategory] chip or summary row.
String downloadFilterCategoryLabel(
  AppLocalizations l10n,
  DownloadFilterCategory category,
) {
  return switch (category) {
    DownloadFilterCategory.all => l10n.all,
    DownloadFilterCategory.albums => l10n.albums,
    DownloadFilterCategory.playlists => l10n.playlists,
    DownloadFilterCategory.podcasts => l10n.podcasts,
    DownloadFilterCategory.singles => l10n.downloadSingles,
  };
}

/// Localized label for a [DownloadsNavTab] item.
String downloadsNavTabLabel(AppLocalizations l10n, DownloadsNavTab tab) {
  return switch (tab) {
    DownloadsNavTab.all => l10n.all,
    DownloadsNavTab.albums => l10n.albums,
    DownloadsNavTab.playlists => l10n.playlists,
    DownloadsNavTab.podcasts => l10n.podcasts,
    DownloadsNavTab.singles => l10n.downloadSingles,
    DownloadsNavTab.active => l10n.activeDownloads,
  };
}

/// Pill-styled search field backed by [downloadsSearchQueryProvider].
class DownloadsSearchField extends ConsumerStatefulWidget {
  final bool dense;
  final EdgeInsetsGeometry padding;

  const DownloadsSearchField({
    super.key,
    this.dense = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
  });

  @override
  ConsumerState<DownloadsSearchField> createState() =>
      _DownloadsSearchFieldState();
}

class _DownloadsSearchFieldState extends ConsumerState<DownloadsSearchField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: ref.read(downloadsSearchQueryProvider),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String>(downloadsSearchQueryProvider, (prev, next) {
      if (_controller.text != next) {
        _controller.value = TextEditingValue(
          text: next,
          selection: TextSelection.collapsed(offset: next.length),
        );
      }
    });

    final query = ref.watch(downloadsSearchQueryProvider);
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    return Padding(
      padding: widget.padding,
      child: TextField(
        controller: _controller,
        onChanged: (value) =>
            ref.read(downloadsSearchQueryProvider.notifier).update(value),
        textInputAction: TextInputAction.search,
        style: Theme.of(context).textTheme.bodyMedium,
        decoration: InputDecoration(
          hintText: l10n.searchDownloadsHint,
          isDense: true,
          filled: true,
          fillColor: cs.surfaceContainerHigh,
          contentPadding: EdgeInsets.symmetric(
            horizontal: widget.dense ? 12 : 16,
            vertical: widget.dense ? 8 : 10,
          ),
          prefixIcon: const Icon(LucideIcons.search, size: 16),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 36,
            minHeight: 36,
          ),
          suffixIcon: query.isNotEmpty
              ? IconButton(
                  icon: const Icon(LucideIcons.x, size: 16),
                  tooltip: l10n.clear,
                  onPressed: () {
                    _controller.clear();
                    ref.read(downloadsSearchQueryProvider.notifier).clear();
                  },
                )
              : null,
          suffixIconConstraints: const BoxConstraints(
            minWidth: 36,
            minHeight: 36,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(999),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}

/// Horizontal scrollable row of [ChoiceChip] category tabs for mobile.
class DownloadsCategoryChips extends ConsumerWidget {
  final List<DownloadGroup> groups;
  final DownloadsNavTab selectedTab;
  final int activeCount;
  final int failedCount;
  final bool dense;
  final EdgeInsetsGeometry padding;

  const DownloadsCategoryChips({
    super.key,
    required this.groups,
    required this.selectedTab,
    this.activeCount = 0,
    this.failedCount = 0,
    this.dense = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final present = <DownloadFilterCategory>{
      for (final g in groups) downloadFilterCategoryForKind(g.kind),
    };
    final tabs = <DownloadsNavTab>[
      if (groups.isNotEmpty) DownloadsNavTab.all,
      if (present.contains(DownloadFilterCategory.albums))
        DownloadsNavTab.albums,
      if (present.contains(DownloadFilterCategory.playlists))
        DownloadsNavTab.playlists,
      if (present.contains(DownloadFilterCategory.podcasts))
        DownloadsNavTab.podcasts,
      if (present.contains(DownloadFilterCategory.singles))
        DownloadsNavTab.singles,
      if (activeCount > 0) DownloadsNavTab.active,
    ];
    if (tabs.length < 2) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        children: [
          for (var i = 0; i < tabs.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            ChoiceChip(
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(downloadsNavTabLabel(l10n, tabs[i])),
                  if (tabs[i] == DownloadsNavTab.active) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: failedCount > 0 ? cs.error : cs.primary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$activeCount',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: failedCount > 0 ? cs.onError : cs.onPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              selected: selectedTab == tabs[i],
              visualDensity: dense ? VisualDensity.compact : null,
              onSelected: (isSelected) {
                if (!isSelected) return;
                ref.read(openDownloadGroupKeyProvider.notifier).close();
                ref.read(downloadsNavTabProvider.notifier).update(tabs[i]);
              },
            ),
          ],
        ],
      ),
    );
  }
}

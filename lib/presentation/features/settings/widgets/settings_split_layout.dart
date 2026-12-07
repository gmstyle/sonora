import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/platform_utils.dart';
import '../../../shared/widgets/facet_wide_scaffold.dart';
import '../providers/settings_category_provider.dart';
import '../settings_screen_content.dart';
import '../settings_shared.dart';
import 'settings_category_rail.dart';

/// Wide (edge-to-edge facet) and tablet (full-bleed) Settings split,
/// matching [LibrarySplitLayout] and [YtmLibrarySplitLayout].
class SettingsSplitLayout extends ConsumerWidget {
  const SettingsSplitLayout({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final size = MediaQuery.sizeOf(context);
    final isWide = size.width >= kExpandedBreakpoint;
    final category = ref.watch(settingsCategoryProvider);
    final lineColor = theme.colorScheme.outlineVariant.withValues(alpha: 0.4);

    final detail = SettingsSectionStyleScope(
      style: isWide ? SettingsSectionStyle.flat : SettingsSectionStyle.card,
      child: SettingsCategoryContent(
        category: category,
        header: SettingsCategoryHeader(
          category: category,
          showBadge: isAndroid && category == SettingsCategory.background,
        ),
        contentMaxWidth: isWide ? kSettingsFormMaxWidth : null,
        padding: isWide
            ? const EdgeInsets.fromLTRB(0, 24, 0, 48)
            : const EdgeInsets.fromLTRB(
                kTabletContentPadding,
                20,
                kTabletContentPadding,
                40,
              ),
        sectionSpacing: 26,
      ),
    );

    final Widget body;
    if (!isWide) {
      body = Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(
            width: kFacetFilterRailWidth,
            child: SettingsCategoryRail(),
          ),
          VerticalDivider(width: 1, thickness: 1, color: lineColor),
          Expanded(child: detail),
        ],
      );
    } else {
      body = FacetWideScaffold(
        filterRail: const SettingsCategoryRail(),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: kWideContentPadding,
        ),
        child: detail,
      );
    }

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(bottom: false, child: body),
    );
  }
}

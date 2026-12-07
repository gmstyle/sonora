import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../shared/layouts/shell_destinations.dart';
import '../../../shared/widgets/mobile_shared_top_bar.dart';
import '../settings_screen_content.dart';
import '../settings_shared.dart';

class SettingsMobileLayout extends ConsumerStatefulWidget {
  const SettingsMobileLayout({super.key, this.initialCategory});

  final SettingsCategory? initialCategory;

  @override
  ConsumerState<SettingsMobileLayout> createState() =>
      _SettingsMobileLayoutState();
}

class _SettingsMobileLayoutState extends ConsumerState<SettingsMobileLayout> {
  bool _openedInitial = false;

  @override
  void initState() {
    super.initState();
    final category = widget.initialCategory;
    if (category == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _openedInitial) return;
      _openedInitial = true;
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => SettingsCategoryScreen(category: category),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final useSharedBar = MobileTopBarScope.hasSharedTopBar(context);
    final navShell = StatefulNavigationShell.maybeOf(context);
    final canSystemPop = navShell == null;

    final scaffold = Scaffold(
      appBar: useSharedBar
          ? null
          : AppBar(
              automaticallyImplyLeading: false,
              titleSpacing: kCompactContentPadding,
              title: Row(
                children: [
                  Icon(
                    LucideIcons.settings,
                    size: 22,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      AppLocalizations.of(context)!.settingsLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              centerTitle: false,
            ),
      body: const SettingsScreenContent(),
    );

    if (canSystemPop) return scaffold;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final target = ref.read(mobileLastNonAskBranchProvider);
        navShell.goBranch(
          target == kAskBranchIndex || target == kSettingsBranchIndex
              ? kHomeBranchIndex
              : target,
        );
      },
      child: scaffold,
    );
  }
}

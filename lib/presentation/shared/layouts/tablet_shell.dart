import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../l10n/app_localizations.dart';
import '../../features/ask/providers/ask_chat_provider.dart';
import '../../features/player/player_sheet.dart';
import '../widgets/action_feedback_listener.dart';
import '../widgets/branch_fade_transition.dart';
import '../widgets/dock_status_banners.dart';
import '../widgets/playlist_import_job_host.dart';
import '../widgets/player_error_listener.dart';
import '../widgets/sonora_logo.dart';
import '../widgets/youtube_account_button.dart';
import 'shell_destinations.dart';

class TabletShell extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const TabletShell({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Bound rail width (Row leaves non-flex children unbounded horizontally).
    final railWidth = NavigationRailTheme.of(context).minWidth ?? 72.0;
    final l10n = AppLocalizations.of(context)!;
    final hasYtmBranch =
        navigationShell.route.branches.length > kYtmLibraryBranchIndex;
    final destinations = railAndDrawerDestinations(hasYtmBranch: hasYtmBranch);
    final rawSelectedIndex = destinations.indexWhere(
      (d) => d.branchIndex == navigationShell.currentIndex,
    );
    final selectedIndex = rawSelectedIndex >= 0 ? rawSelectedIndex : null;
    final unreadDrops = ref.watch(askUnreadDropsCountProvider);

    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: Row(
              children: [
                ColoredBox(
                  color: Theme.of(context).colorScheme.surface,
                  child: SizedBox(
                    width: railWidth,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, railConstraints) {
                              // Short windows (split-screen / short tablet): drop
                              // logo + labels so destinations fit without overflow.
                              final compactRail =
                                  railConstraints.maxHeight < 280;
                              return NavigationRail(
                                selectedIndex: selectedIndex,
                                onDestinationSelected: (index) =>
                                    navigationShell.goBranch(
                                      destinations[index].branchIndex,
                                    ),
                                labelType: compactRail
                                    ? NavigationRailLabelType.none
                                    : NavigationRailLabelType.selected,
                                leading: compactRail
                                    ? null
                                    : const Padding(
                                        padding: EdgeInsets.symmetric(
                                          vertical: 16,
                                        ),
                                        child: SonoraLogo.icon(36),
                                      ),
                                destinations: [
                                  for (final dest in destinations)
                                    NavigationRailDestination(
                                      icon:
                                          dest.supportsUnreadDropsBadge &&
                                              unreadDrops > 0
                                          ? Badge(
                                              child: dest.iconBuilder(
                                                context,
                                                selected: false,
                                              ),
                                            )
                                          : dest.iconBuilder(
                                              context,
                                              selected: false,
                                            ),
                                      selectedIcon:
                                          dest.supportsUnreadDropsBadge &&
                                              unreadDrops > 0
                                          ? Badge(
                                              child: dest.iconBuilder(
                                                context,
                                                selected: true,
                                              ),
                                            )
                                          : dest.iconBuilder(
                                              context,
                                              selected: true,
                                            ),
                                      label: Text(dest.label(l10n)),
                                    ),
                                ],
                              );
                            },
                          ),
                        ),
                        const YoutubeAccountRailButton(
                          buttonKey: Key('tablet-account-button'),
                        ),
                        const _TabletSettingsEntry(),
                      ],
                    ),
                  ),
                ),
                VerticalDivider(
                  width: 1,
                  color: Theme.of(context).colorScheme.outlineVariant
                      .withValues(alpha: 0.4),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      BranchFadeTransition(navigationShell: navigationShell),
                      const PlayerErrorListener(),
                      const ActionFeedbackListener(),
                      const PlaylistImportJobHost(),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const DockStatusBanners(),
          const PlayerSheet(),
        ],
      ),
    );
  }
}

class _TabletSettingsEntry extends StatelessWidget {
  const _TabletSettingsEntry();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final label = AppLocalizations.of(context)!.settingsLabel;
    final isSelected = GoRouterState.of(context).uri.path == '/settings';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: Tooltip(
        message: label,
        child: SizedBox(
          height: 48,
          width: double.infinity,
          child: TextButton(
            style: TextButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              backgroundColor: isSelected
                  ? colorScheme.secondaryContainer.withValues(alpha: 0.5)
                  : null,
              foregroundColor: isSelected
                  ? colorScheme.primary
                  : colorScheme.onSurface,
              padding: EdgeInsets.zero,
            ),
            onPressed: () => context.go('/settings'),
            child: const Icon(LucideIcons.settings),
          ),
        ),
      ),
    );
  }
}

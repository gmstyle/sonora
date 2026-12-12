import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../features/ask/providers/ask_chat_provider.dart';
import '../../features/player/player_sheet.dart';
import '../../providers/stats_provider.dart';
import '../widgets/action_feedback_listener.dart';
import '../widgets/branch_fade_transition.dart';
import '../widgets/dock_status_banners.dart';
import '../widgets/player_error_listener.dart';
import '../widgets/playlist_import_job_host.dart';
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
    final branchCount = navigationShell.route.branches.length;
    final hasStatsBranch = branchCount > kStatsBranchIndex;
    final hasAskBranch = branchCount > kAskBranchIndex;
    final destinations = primaryShellDestinations(
      hasStatsBranch: hasStatsBranch,
      hasAskBranch: hasAskBranch,
    );
    final rawSelectedIndex = destinations.indexWhere(
      (d) => d.branchIndex == navigationShell.currentIndex,
    );
    final selectedIndex = rawSelectedIndex >= 0 ? rawSelectedIndex : null;
    final unreadDrops = ref.watch(askUnreadDropsCountProvider);
    final hasWrappedBadge = ref.watch(statsWrappedBadgeProvider);
    final isOnSettings =
        navigationShell.currentIndex == kSettingsBranchIndex ||
        GoRouterState.of(context).uri.path == '/settings';

    Widget buildIcon(ShellDestination dest, {required bool selected}) {
      final icon = dest.iconBuilder(context, selected: selected);
      final showBadge = dest.hasBadge(
        unreadDrops: unreadDrops,
        hasWrappedBadge: hasWrappedBadge,
      );
      return showBadge ? Badge(child: icon) : icon;
    }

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
                                      icon: buildIcon(dest, selected: false),
                                      selectedIcon: buildIcon(
                                        dest,
                                        selected: true,
                                      ),
                                      label: Text(dest.label(l10n)),
                                    ),
                                ],
                              );
                            },
                          ),
                        ),
                        YoutubeAccountRailButton(
                          buttonKey: const Key('tablet-account-button'),
                          isSelected: isOnSettings,
                        ),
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

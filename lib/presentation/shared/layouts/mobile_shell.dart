import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_constants.dart';
import '../../../l10n/app_localizations.dart';
import '../../features/ask/providers/ask_chat_provider.dart';
import '../../features/player/player_sheet_mobile.dart';
import '../../providers/player_provider.dart';
import '../../providers/playlist_import_job_provider.dart';
import '../../providers/settings_provider.dart';
import '../widgets/action_feedback_listener.dart';
import '../widgets/branch_fade_transition.dart';
import '../widgets/dock_status_banners.dart';
import '../widgets/playlist_import_job_host.dart';
import '../widgets/player_error_listener.dart';
import 'shell_destinations.dart';

class MobileShell extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const MobileShell({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final isPlayerActive = ref.watch(playerStateProvider).currentSong != null;
    final isKeyboardVisible = MediaQuery.of(context).viewInsets.bottom > 100;
    final showPlayer = isPlayerActive && !isKeyboardVisible;
    final branchCount = navigationShell.route.branches.length;
    final hasYtmBranch = branchCount > kYtmLibraryBranchIndex;
    final hasAskBranch = branchCount > kAskBranchIndex;
    final destinations = mobilePrimaryDestinations(hasYtmBranch: hasYtmBranch);
    final isOnAsk = navigationShell.currentIndex == kAskBranchIndex;

    const double navBarIntrinsic = 64.0;

    final reduceEffects = ref.watch(
      settingsProvider.select((s) => s.reduceEffects),
    );
    final cs = Theme.of(context).colorScheme;
    final unreadDrops = ref.watch(askUnreadDropsCountProvider);
    final rawSelectedIndex = destinations.indexWhere(
      (d) => d.branchIndex == navigationShell.currentIndex,
    );
    final selectedIndex = rawSelectedIndex >= 0 ? rawSelectedIndex : 0;

    final navBar = NavigationBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      height: navBarIntrinsic,
      selectedIndex: selectedIndex,
      labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
      onDestinationSelected: (index) {
        final targetBranch = destinations[index].branchIndex;
        ref.read(mobileLastNonAskBranchProvider.notifier).record(targetBranch);
        navigationShell.goBranch(targetBranch);
      },
      destinations: [
        for (var i = 0; i < destinations.length; i++)
          NavigationDestination(
            icon: destinations[i].iconBuilder(context, selected: false),
            selectedIcon: destinations[i].iconBuilder(context, selected: true),
            label: destinations[i].label(l10n),
          ),
      ],
    );

    final hasDockBanners = ref.watch(dockBannersVisibleProvider);

    final navChrome = ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: reduceEffects
          ? ColoredBox(color: cs.surfaceContainerHigh, child: navBar)
          : BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: ColoredBox(
                color: cs.surfaceContainerHigh.withValues(alpha: 0.88),
                child: navBar,
              ),
            ),
    );

    final dock = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasDockBanners) const DockStatusBanners(),
        if (showPlayer)
          const Padding(
            padding: EdgeInsets.fromLTRB(
              kCompactContentPadding,
              0,
              kCompactContentPadding,
              PlayerSheetMobile.dockGap,
            ),
            child: PlayerSheetMobile(),
          ),
        if (!isOnAsk) navChrome,
      ],
    );

    final showAskFab = hasAskBranch && !isOnAsk && !isKeyboardVisible;
    final hasAnyDockWidget = hasDockBanners || showPlayer || !isOnAsk;

    return Scaffold(
      extendBody: true,
      body: Builder(
        builder: (bodyContext) {
          // Scaffold reports the measured dock height (nav bar, mini player,
          // and dock banners) as the body's bottom padding. Reserve it once
          // here and clear it for the page so screens that already add
          // MediaQuery.padding.bottom keep a single, consistent inset.
          final bodyMq = MediaQuery.of(bodyContext);
          final dockHeight = bodyMq.padding.bottom;
          final pageMq = bodyMq.copyWith(
            padding: bodyMq.padding.copyWith(bottom: 0),
            viewPadding: bodyMq.viewPadding.copyWith(bottom: 0),
          );
          return Stack(
            children: [
              Padding(
                padding: EdgeInsets.only(bottom: dockHeight),
                child: MediaQuery(
                  data: pageMq,
                  child: BranchFadeTransition(navigationShell: navigationShell),
                ),
              ),
              if (showAskFab)
                Positioned(
                  right: kCompactContentPadding,
                  bottom: dockHeight + 12,
                  child: _MobileAskMiniFab(
                    unreadDrops: unreadDrops,
                    tooltip: l10n.askNavLabel,
                    onPressed: () {
                      ref
                          .read(mobileLastNonAskBranchProvider.notifier)
                          .record(navigationShell.currentIndex);
                      navigationShell.goBranch(kAskBranchIndex);
                    },
                  ),
                ),
              const PlayerErrorListener(),
              const ActionFeedbackListener(),
              const PlaylistImportJobHost(),
            ],
          );
        },
      ),
      bottomNavigationBar: isKeyboardVisible || !hasAnyDockWidget ? null : dock,
    );
  }
}

class _MobileAskMiniFab extends StatelessWidget {
  final int unreadDrops;
  final String tooltip;
  final VoidCallback onPressed;

  const _MobileAskMiniFab({
    required this.unreadDrops,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final icon = Icon(
      LucideIcons.sparkles,
      size: 20,
      color: cs.onPrimaryContainer,
    );
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: 48,
        height: 48,
        child: FloatingActionButton.small(
          key: const Key('mobile-ask-fab'),
          heroTag: null,
          elevation: 3,
          backgroundColor: cs.primaryContainer,
          foregroundColor: cs.onPrimaryContainer,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          onPressed: onPressed,
          child: unreadDrops > 0 ? Badge(child: icon) : icon,
        ),
      ),
    );
  }
}

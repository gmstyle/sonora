import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../l10n/app_localizations.dart';
import '../../features/ask/providers/ask_chat_provider.dart';
import '../../features/player/player_sheet_mobile.dart';
import '../../providers/player_provider.dart';
import '../../providers/playlist_import_job_provider.dart';
import '../../providers/settings_provider.dart';
import '../widgets/action_feedback_listener.dart';
import '../widgets/ask_icon.dart';
import '../widgets/branch_fade_transition.dart';
import '../widgets/dock_status_banners.dart';
import '../widgets/mobile_shared_top_bar.dart';
import '../widgets/playlist_import_job_host.dart';
import '../widgets/player_error_listener.dart';
import 'shell_destinations.dart';

class MobileShell extends ConsumerStatefulWidget {
  final StatefulNavigationShell navigationShell;

  const MobileShell({super.key, required this.navigationShell});

  @override
  ConsumerState<MobileShell> createState() => _MobileShellState();
}

class _MobileShellState extends ConsumerState<MobileShell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _collapseController;
  final ValueNotifier<double> _glassOpacity = ValueNotifier<double>(0.0);
  final Map<int, double> _branchGlassOpacity = <int, double>{};

  @override
  void initState() {
    super.initState();
    _collapseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
  }

  @override
  void didUpdateWidget(covariant MobileShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextIndex = widget.navigationShell.currentIndex;
    if (nextIndex != oldWidget.navigationShell.currentIndex) {
      _collapseController.animateTo(0.0, curve: Curves.easeOutCubic);
      _glassOpacity.value = _branchGlassOpacity[nextIndex] ?? 0.0;
    }
  }

  @override
  void dispose() {
    _collapseController.dispose();
    _glassOpacity.dispose();
    super.dispose();
  }

  void _expandTopBar() {
    _collapseController.animateTo(0.0, curve: Curves.easeOutCubic);
    _glassOpacity.value = 0.0;
    _branchGlassOpacity[widget.navigationShell.currentIndex] = 0.0;
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;

    final branchIndex = widget.navigationShell.currentIndex;
    if (branchIndex == kAskBranchIndex) return false;
    final branchHasSubRoute = ref
        .read(branchCanPopProvider)
        .contains(branchIndex);
    if (branchHasSubRoute) return false;

    final pixels = notification.metrics.pixels;
    final nextOpacity = pixels <= 0 ? 0.0 : (pixels / 20.0).clamp(0.0, 1.0);
    _branchGlassOpacity[branchIndex] = nextOpacity;
    if (_glassOpacity.value != nextOpacity) {
      _glassOpacity.value = nextOpacity;
    }

    if (notification.metrics.maxScrollExtent <= kToolbarHeight) {
      if (_collapseController.value != 0.0) {
        _collapseController.value = 0.0;
      }
      return false;
    }

    if (notification is ScrollUpdateNotification) {
      if (pixels <= 0) {
        if (_collapseController.value != 0.0) {
          _collapseController.value = 0.0;
        }
      } else if (notification.scrollDelta != null) {
        final next =
            (_collapseController.value +
                    notification.scrollDelta! / kToolbarHeight)
                .clamp(0.0, 1.0);
        if (next != _collapseController.value) {
          _collapseController.value = next;
        }
      }
    } else if (notification is ScrollEndNotification) {
      final shouldCollapse =
          _collapseController.value >= 0.5 && pixels > kToolbarHeight;
      _collapseController.animateTo(
        shouldCollapse ? 1.0 : 0.0,
        curve: Curves.easeOutCubic,
      );
    }

    return false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final navigationShell = widget.navigationShell;
    final isPlayerActive = ref.watch(playerStateProvider).currentSong != null;
    final isKeyboardVisible = MediaQuery.of(context).viewInsets.bottom > 100;
    final showPlayer = isPlayerActive && !isKeyboardVisible;
    final branchCount = navigationShell.route.branches.length;
    final hasYtmBranch = branchCount > kYtmLibraryBranchIndex;
    final hasAskBranch = branchCount > kAskBranchIndex;
    final destinations = mobilePrimaryDestinations(hasYtmBranch: hasYtmBranch);
    final isOnAsk = navigationShell.currentIndex == kAskBranchIndex;
    final isOnSettings = navigationShell.currentIndex == kSettingsBranchIndex;
    final branchHasSubRoute = ref.watch(
      branchCanPopProvider.select(
        (s) => s.contains(navigationShell.currentIndex),
      ),
    );
    final showSharedTopBar = !isOnAsk && !branchHasSubRoute;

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

    final Widget navBarWidget = NavigationBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      height: navBarIntrinsic,
      selectedIndex: selectedIndex,
      labelBehavior: isOnSettings
          ? NavigationDestinationLabelBehavior.alwaysHide
          : NavigationDestinationLabelBehavior.onlyShowSelected,
      onDestinationSelected: (index) {
        final targetBranch = destinations[index].branchIndex;
        ref.read(mobileLastNonAskBranchProvider.notifier).record(targetBranch);
        navigationShell.goBranch(targetBranch);
      },
      destinations: [
        for (var i = 0; i < destinations.length; i++)
          NavigationDestination(
            icon: destinations[i].iconBuilder(context, selected: false),
            selectedIcon: destinations[i].iconBuilder(
              context,
              selected: !isOnSettings,
            ),
            label: destinations[i].label(l10n),
          ),
      ],
    );

    final Widget navBar = isOnSettings
        ? NavigationBarTheme(
            data: NavigationBarTheme.of(context).copyWith(
              indicatorColor: Colors.transparent,
              iconTheme: WidgetStatePropertyAll(
                IconThemeData(color: cs.onSurfaceVariant),
              ),
            ),
            child: navBarWidget,
          )
        : navBarWidget;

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

    final showAskFab =
        hasAskBranch && !isOnAsk && !isOnSettings && !isKeyboardVisible;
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
          final statusBarTop = bodyMq.padding.top;
          final pageMq = bodyMq.copyWith(
            padding: bodyMq.padding.copyWith(bottom: 0),
            viewPadding: bodyMq.viewPadding.copyWith(bottom: 0),
          );
          return MobileTopBarScope(
            hasSharedBar: showSharedTopBar,
            statusBarTop: statusBarTop,
            collapseProgress: _collapseController,
            onExpand: _expandTopBar,
            child: Stack(
              children: [
                Padding(
                  padding: EdgeInsets.only(bottom: dockHeight),
                  child: MediaQuery(
                    data: pageMq,
                    child: NotificationListener<ScrollNotification>(
                      onNotification: _handleScrollNotification,
                      child: BranchFadeTransition(
                        navigationShell: navigationShell,
                      ),
                    ),
                  ),
                ),
                if (showSharedTopBar)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: MobileSharedTopBar(
                      statusBarTop: statusBarTop,
                      collapseProgress: _collapseController,
                      glassOpacity: _glassOpacity,
                      isOnSettings: isOnSettings,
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
            ),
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
    final icon = AskIcon(size: 20, color: cs.onPrimaryContainer);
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

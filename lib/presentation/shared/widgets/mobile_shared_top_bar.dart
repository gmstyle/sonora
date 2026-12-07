import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/app_lifecycle_provider.dart';
import '../../providers/settings_provider.dart';
import 'glass_app_bar_background.dart';
import 'sonora_logo.dart';
import 'youtube_account_button.dart';

/// Tracks which `StatefulShellBranch` indices currently have pushed sub-routes
/// so `MobileShell` hides the shared root top bar on detail/sub-pages.
class BranchCanPopNotifier extends Notifier<Set<int>> {
  @override
  Set<int> build() => const <int>{};

  void setCanPop(int branchIndex, bool canPop) {
    final has = state.contains(branchIndex);
    if (has == canPop) return;
    final next = Set<int>.from(state);
    if (canPop) {
      next.add(branchIndex);
    } else {
      next.remove(branchIndex);
    }
    state = next;
  }
}

final branchCanPopProvider = NotifierProvider<BranchCanPopNotifier, Set<int>>(
  BranchCanPopNotifier.new,
);

/// Observes a single [StatefulShellBranch]'s navigator stack and notifies
/// [onCanPopChanged] whenever routes are pushed or popped.
class BranchRouteObserver extends NavigatorObserver {
  BranchRouteObserver(this.onCanPopChanged);

  final void Function(bool canPop) onCanPopChanged;

  void _sync() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      onCanPopChanged(navigator?.canPop() ?? false);
    });
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _sync();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _sync();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didRemove(route, previousRoute);
    _sync();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    _sync();
  }
}

/// Returns the time-of-day greeting for [now] (defaults to [DateTime.now]).
String greetingForNow(AppLocalizations l10n, [DateTime? now]) {
  final hour = (now ?? DateTime.now()).hour;
  if (hour >= 5 && hour < 12) return l10n.goodMorning;
  if (hour >= 12 && hour < 18) return l10n.goodAfternoon;
  return l10n.goodEvening;
}

/// Exposes [MobileShell]'s persistent collapsing top bar metrics to root tabs.
class MobileTopBarScope extends InheritedWidget {
  const MobileTopBarScope({
    super.key,
    required this.hasSharedBar,
    required this.statusBarTop,
    required this.collapseProgress,
    this.onExpand,
    required super.child,
  });

  final bool hasSharedBar;
  final double statusBarTop;
  final ValueListenable<double> collapseProgress;
  final VoidCallback? onExpand;

  static MobileTopBarScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MobileTopBarScope>();

  static bool hasSharedTopBar(BuildContext context) =>
      maybeOf(context)?.hasSharedBar ?? false;

  static void expand(BuildContext context) =>
      maybeOf(context)?.onExpand?.call();

  static double fullTopInset(BuildContext context) {
    final scope = maybeOf(context);
    if (scope == null || !scope.hasSharedBar) {
      return MediaQuery.paddingOf(context).top;
    }
    return scope.statusBarTop + kToolbarHeight;
  }

  @override
  bool updateShouldNotify(MobileTopBarScope oldWidget) =>
      hasSharedBar != oldWidget.hasSharedBar ||
      statusBarTop != oldWidget.statusBarTop ||
      collapseProgress != oldWidget.collapseProgress ||
      onExpand != oldWidget.onExpand;
}

/// Dynamic top spacer that tracks [MobileTopBarScope.collapseProgress] for
/// `Column`-based root screens (`Home`, `Search`, `Library`, `YTM`).
class MobileTopBarInset extends StatelessWidget {
  const MobileTopBarInset({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = MobileTopBarScope.maybeOf(context);
    if (scope == null || !scope.hasSharedBar) {
      return const SizedBox.shrink();
    }
    return ValueListenableBuilder<double>(
      valueListenable: scope.collapseProgress,
      builder: (context, collapse, _) {
        final height =
            scope.statusBarTop +
            kToolbarHeight * (1.0 - collapse.clamp(0.0, 1.0));
        return SizedBox(height: height);
      },
    );
  }
}

/// Single persistent, scroll-collapsible top AppBar rendered by `MobileShell`
/// across the 6 root mobile destinations.
class MobileSharedTopBar extends ConsumerWidget {
  const MobileSharedTopBar({
    super.key,
    required this.statusBarTop,
    required this.collapseProgress,
    required this.glassOpacity,
    required this.isOnSettings,
  });

  final double statusBarTop;
  final ValueListenable<double> collapseProgress;
  final ValueListenable<double> glassOpacity;
  final bool isOnSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(appLifecycleProvider);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final reduceEffects = ref.watch(
      settingsProvider.select((s) => s.reduceEffects),
    );

    return AnimatedBuilder(
      animation: Listenable.merge([collapseProgress, glassOpacity]),
      builder: (context, _) {
        final collapse = collapseProgress.value.clamp(0.0, 1.0);
        final opacity = glassOpacity.value.clamp(0.0, 1.0);
        final toolbarVisibleHeight = kToolbarHeight * (1.0 - collapse);
        final totalHeight = statusBarTop + toolbarVisibleHeight;

        return SizedBox(
          height: totalHeight,
          width: double.infinity,
          child: ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                GlassAppBarBackground(
                  opacity: opacity > 0 ? opacity : (collapse > 0 ? 0.9 : 0.0),
                  blur: !reduceEffects,
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: statusBarTop - kToolbarHeight * collapse,
                  height: kToolbarHeight,
                  child: IgnorePointer(
                    ignoring: collapse > 0.5,
                    child: Opacity(
                      opacity: (1.0 - collapse * 1.4).clamp(0.0, 1.0),
                      child: Padding(
                        padding: const EdgeInsets.only(
                          left: kCompactContentPadding,
                          right: 4,
                        ),
                        child: Row(
                          children: [
                            const SonoraLogo.icon(22),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                greetingForNow(l10n),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.headlineSmall,
                              ),
                            ),
                            const YoutubeAccountIconButton(),
                            IconButton(
                              icon: Icon(
                                LucideIcons.settings,
                                color: isOnSettings ? cs.primary : null,
                              ),
                              style: isOnSettings
                                  ? IconButton.styleFrom(
                                      backgroundColor: cs.secondaryContainer
                                          .withValues(alpha: 0.5),
                                    )
                                  : null,
                              tooltip: l10n.settingsLabel,
                              onPressed: () {
                                if (!isOnSettings) context.go('/settings');
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

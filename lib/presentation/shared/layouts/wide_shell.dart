import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../l10n/app_localizations.dart';
import '../../features/ask/providers/ask_chat_provider.dart';
import '../../features/player/player_sheet.dart';
import '../../providers/settings_provider.dart';
import '../../providers/youtube_account_provider.dart';
import '../widgets/action_feedback_listener.dart';
import '../widgets/branch_fade_transition.dart';
import '../widgets/dock_status_banners.dart';
import '../widgets/playlist_import_job_host.dart';
import '../widgets/player_error_listener.dart';
import '../widgets/sonora_logo.dart';
import '../widgets/scale_button.dart';
import '../widgets/youtube_account_button.dart';
import 'shell_destinations.dart';

class WideShell extends ConsumerStatefulWidget {
  final StatefulNavigationShell navigationShell;

  const WideShell({super.key, required this.navigationShell});

  @override
  ConsumerState<WideShell> createState() => _WideShellState();
}

class _WideShellState extends ConsumerState<WideShell> {
  @override
  Widget build(BuildContext context) {
    final isCollapsed = ref.watch(sidebarCollapsedProvider);
    final colorScheme = Theme.of(context).colorScheme;
    final targetWidth = isCollapsed ? 72.0 : 240.0;

    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOut,
                  width: targetWidth,
                  child: Material(
                    color: colorScheme.surfaceContainerLow,
                    child: ClipRect(
                      child: OverflowBox(
                        alignment: Alignment.topLeft,
                        minWidth: targetWidth,
                        maxWidth: targetWidth,
                        child: SizedBox(
                          width: targetWidth,
                          child: Column(
                            children: [
                              Container(
                                height: 80,
                                padding: EdgeInsets.symmetric(
                                  horizontal: isCollapsed ? 12 : 24,
                                ),
                                alignment: Alignment.centerLeft,
                                child: Row(
                                  mainAxisAlignment: isCollapsed
                                      ? MainAxisAlignment.center
                                      : MainAxisAlignment.spaceBetween,
                                  children: [
                                    if (!isCollapsed)
                                      Expanded(
                                        child: Row(
                                          children: [
                                            const SonoraLogo.icon(32),
                                            const SizedBox(width: 8),
                                            Flexible(
                                              child: Text(
                                                'SONORA',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleMedium
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      letterSpacing: 2,
                                                      color:
                                                          colorScheme.primary,
                                                    ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      icon: Icon(
                                        isCollapsed
                                            ? LucideIcons.menu
                                            : LucideIcons.chevronLeft,
                                      ),
                                      onPressed: () {
                                        ref
                                            .read(
                                              sidebarCollapsedProvider.notifier,
                                            )
                                            .toggle();
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: ListView(
                                  padding: EdgeInsets.zero,
                                  children: [
                                    for (final dest
                                        in railAndDrawerDestinations(
                                          hasYtmBranch:
                                              widget
                                                  .navigationShell
                                                  .route
                                                  .branches
                                                  .length >
                                              kYtmLibraryBranchIndex,
                                        ))
                                      _buildNavItem(dest, context),
                                  ],
                                ),
                              ),
                              _buildAccountEntry(context, isCollapsed),
                              _buildSettingsEntry(context, isCollapsed),
                            ],
                          ),
                        ),
                      ),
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
                      BranchFadeTransition(
                        navigationShell: widget.navigationShell,
                      ),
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

  Widget _buildAccountEntry(BuildContext context, bool isCollapsed) {
    if (isCollapsed) {
      return const YoutubeAccountRailButton(
        buttonKey: Key('wide-account-button'),
      );
    }

    final colorScheme = Theme.of(context).colorScheme;
    final signedIn = ref.watch(youtubeAccountProvider).signedIn;
    final label = resolveYoutubeAccountLabel(context, ref);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
      child: ScaleButton(
        key: const Key('wide-account-button'),
        onTap: () => handleYoutubeAccountTap(context, ref),
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              YoutubeAccountAvatar(
                size: 24,
                iconColor: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: signedIn ? FontWeight.w600 : FontWeight.normal,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsEntry(BuildContext context, bool isCollapsed) {
    final colorScheme = Theme.of(context).colorScheme;
    final label = AppLocalizations.of(context)!.settingsLabel;
    final isSelected = GoRouterState.of(context).uri.path == '/settings';

    if (isCollapsed) {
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
              onPressed: () => context.push('/settings'),
              child: const Icon(LucideIcons.settings),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
      child: ScaleButton(
        onTap: () => context.push('/settings'),
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            color: isSelected
                ? colorScheme.secondaryContainer.withValues(alpha: 0.4)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(
                LucideIcons.settings,
                color: isSelected
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: isSelected
                        ? FontWeight.w600
                        : FontWeight.normal,
                    color: isSelected
                        ? colorScheme.primary
                        : colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(ShellDestination dest, BuildContext context) {
    final isCollapsed = ref.watch(sidebarCollapsedProvider);
    final isSelected = widget.navigationShell.currentIndex == dest.branchIndex;
    final colorScheme = Theme.of(context).colorScheme;
    final label = dest.label(AppLocalizations.of(context)!);
    final hasUnreadDrop =
        dest.supportsUnreadDropsBadge &&
        ref.watch(askUnreadDropsCountProvider) > 0;

    if (isCollapsed) {
      final iconWidget = dest.iconBuilder(context, selected: isSelected);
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
              onPressed: () =>
                  widget.navigationShell.goBranch(dest.branchIndex),
              child: hasUnreadDrop ? Badge(child: iconWidget) : iconWidget,
            ),
          ),
        ),
      );
    }

    final expandedIcon = dest.iconBuilder(
      context,
      selected: isSelected,
      color: isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
      child: Stack(
        children: [
          ScaleButton(
            onTap: () => widget.navigationShell.goBranch(dest.branchIndex),
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: isSelected
                    ? colorScheme.secondaryContainer.withValues(alpha: 0.4)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  hasUnreadDrop ? Badge(child: expandedIcon) : expandedIcon,
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.normal,
                        color: isSelected
                            ? colorScheme.primary
                            : colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isSelected)
            Positioned(
              left: 0,
              top: 14,
              bottom: 14,
              width: 3.5,
              child: Container(
                decoration: BoxDecoration(
                  color: colorScheme.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

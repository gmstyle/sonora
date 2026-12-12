import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../features/ask/providers/ask_chat_provider.dart';
import '../../features/library/providers/library_provider.dart';
import '../../features/player/player_sheet.dart';
import '../../providers/settings_provider.dart';
import '../../providers/stats_provider.dart';
import '../../providers/youtube_account_provider.dart';
import '../widgets/action_feedback_listener.dart';
import '../widgets/branch_fade_transition.dart';
import '../widgets/dock_status_banners.dart';
import '../widgets/player_error_listener.dart';
import '../widgets/playlist_import_job_host.dart';
import '../widgets/scale_button.dart';
import '../widgets/sonora_logo.dart';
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
    final branchCount = widget.navigationShell.route.branches.length;
    final destinations = primaryShellDestinations(
      hasStatsBranch: branchCount > kStatsBranchIndex,
      hasAskBranch: branchCount > kAskBranchIndex,
    );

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
                                    for (final dest in destinations) ...[
                                      _buildNavItem(dest, context),
                                      if (!isCollapsed &&
                                          dest.branchIndex ==
                                              kLibraryBranchIndex)
                                        _buildLibraryQuickSources(context),
                                    ],
                                  ],
                                ),
                              ),
                              _buildProfileFooter(context, isCollapsed),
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

  Widget _buildLibraryQuickSources(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final isOnLibrary =
        widget.navigationShell.currentIndex == kLibraryBranchIndex;
    final currentSource = ref.watch(librarySourceProvider);

    Widget subItem({
      required Key key,
      required LibrarySource source,
      required String label,
    }) {
      final selected = isOnLibrary && currentSource == source;
      return InkWell(
        key: key,
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          ref.read(librarySourceProvider.notifier).update(source);
          widget.navigationShell.goBranch(kLibraryBranchIndex);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? cs.primary : cs.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(36, 0, 16, 6),
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(
              color: cs.outlineVariant.withValues(alpha: 0.45),
              width: 1.5,
            ),
          ),
        ),
        padding: const EdgeInsets.only(left: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            subItem(
              key: const Key('wide-library-source-local'),
              source: LibrarySource.local,
              label: l10n.librarySourceLocal,
            ),
            subItem(
              key: const Key('wide-library-source-ytmusic'),
              source: LibrarySource.ytMusic,
              label: l10n.navYtMusic,
            ),
            subItem(
              key: const Key('wide-library-source-downloads'),
              source: LibrarySource.downloads,
              label: l10n.downloads,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileFooter(BuildContext context, bool isCollapsed) {
    final isOnSettings =
        widget.navigationShell.currentIndex == kSettingsBranchIndex ||
        GoRouterState.of(context).uri.path == '/settings';

    if (isCollapsed) {
      return YoutubeAccountRailButton(
        buttonKey: const Key('wide-account-button'),
        isSelected: isOnSettings,
      );
    }

    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final signedIn = ref.watch(youtubeAccountProvider).signedIn;
    final label = signedIn
        ? resolveYoutubeAccountLabel(context, ref)
        : l10n.profileGuestLabel;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: ScaleButton(
        key: const Key('wide-account-button'),
        onTap: () => unawaited(YoutubeAccountSheet.show(context)),
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            color: isOnSettings
                ? colorScheme.secondaryContainer.withValues(alpha: 0.4)
                : colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              YoutubeAccountAvatar(
                size: 28,
                iconColor: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isOnSettings
                            ? colorScheme.primary
                            : colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      l10n.profileAndSettings,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall
                          ?.copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                LucideIcons.settings,
                size: 18,
                color: isOnSettings
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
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
    final showBadge = dest.hasBadge(
      unreadDrops: dest.supportsUnreadDropsBadge
          ? ref.watch(askUnreadDropsCountProvider)
          : 0,
      hasWrappedBadge: dest.supportsWrappedBadge
          ? ref.watch(statsWrappedBadgeProvider)
          : false,
    );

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
              child: showBadge ? Badge(child: iconWidget) : iconWidget,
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
                  showBadge ? Badge(child: expandedIcon) : expandedIcon,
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

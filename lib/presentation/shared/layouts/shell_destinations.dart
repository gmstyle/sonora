import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../widgets/ask_icon.dart';
import '../widgets/ytm_logo_icon.dart';

const int kHomeBranchIndex = 0;
const int kSearchBranchIndex = 1;
const int kLibraryBranchIndex = 2;
const int kDownloadsBranchIndex = 3;
const int kAskBranchIndex = 4;
const int kYtmLibraryBranchIndex = 5;
const int kSettingsBranchIndex = 6;
const int kStatsBranchIndex = 7;

/// Descriptor for a top-level shell destination mapped to a GoRouter branch.
class ShellDestination {
  final int branchIndex;
  final String Function(AppLocalizations l10n) label;
  final IconData? fallbackIconData;
  final Widget Function(
    BuildContext context, {
    required bool selected,
    Color? color,
    double size,
  })
  iconBuilder;

  const ShellDestination({
    required this.branchIndex,
    required this.label,
    required this.iconBuilder,
    this.fallbackIconData,
  });

  bool get supportsUnreadDropsBadge => branchIndex == kAskBranchIndex;

  bool get supportsWrappedBadge => branchIndex == kStatsBranchIndex;

  bool hasBadge({required int unreadDrops, required bool hasWrappedBadge}) =>
      (supportsUnreadDropsBadge && unreadDrops > 0) ||
      (supportsWrappedBadge && hasWrappedBadge);
}

class MobileLastPrimaryBranchNotifier extends Notifier<int> {
  @override
  int build() => kHomeBranchIndex;

  void record(int branchIndex) {
    if (branchIndex == kSettingsBranchIndex) {
      return;
    }
    if (state != branchIndex) {
      state = branchIndex;
    }
  }
}

/// Tracks the last primary (non-Settings) branch visited on mobile so Settings
/// Back returns there.
final mobileLastPrimaryBranchProvider =
    NotifierProvider<MobileLastPrimaryBranchNotifier, int>(
      MobileLastPrimaryBranchNotifier.new,
    );

final ShellDestination _homeDest = ShellDestination(
  branchIndex: kHomeBranchIndex,
  label: (l) => l.home,
  fallbackIconData: LucideIcons.home,
  iconBuilder: (_, {required selected, color, size = 24}) =>
      Icon(LucideIcons.home, size: size, color: color),
);

final ShellDestination _searchDest = ShellDestination(
  branchIndex: kSearchBranchIndex,
  label: (l) => l.search,
  fallbackIconData: LucideIcons.search,
  iconBuilder: (_, {required selected, color, size = 24}) =>
      Icon(LucideIcons.search, size: size, color: color),
);

final ShellDestination _libraryDest = ShellDestination(
  branchIndex: kLibraryBranchIndex,
  label: (l) => l.library,
  fallbackIconData: LucideIcons.library,
  iconBuilder: (_, {required selected, color, size = 24}) =>
      Icon(LucideIcons.library, size: size, color: color),
);

final ShellDestination _ytMusicDest = ShellDestination(
  branchIndex: kYtmLibraryBranchIndex,
  label: (l) => l.navYtMusic,
  iconBuilder: (_, {required selected, color, size = 24}) =>
      YtmLogoIcon(size: size, color: color, filled: selected),
);

final ShellDestination _downloadsDest = ShellDestination(
  branchIndex: kDownloadsBranchIndex,
  label: (l) => l.downloads,
  fallbackIconData: LucideIcons.download,
  iconBuilder: (_, {required selected, color, size = 24}) =>
      Icon(LucideIcons.download, size: size, color: color),
);

final ShellDestination _statsDest = ShellDestination(
  branchIndex: kStatsBranchIndex,
  label: (l) => l.stats,
  fallbackIconData: LucideIcons.barChart2,
  iconBuilder: (_, {required selected, color, size = 24}) =>
      Icon(LucideIcons.barChart2, size: size, color: color),
);

final ShellDestination _askDest = ShellDestination(
  branchIndex: kAskBranchIndex,
  label: (l) => l.askNavLabel,
  iconBuilder: (_, {required selected, color, size = 24}) =>
      AskIcon(size: size, color: color),
);

/// Primary shell destinations shared across Mobile, Tablet, and Wide (5 tabs).
List<ShellDestination> primaryShellDestinations({
  bool hasStatsBranch = true,
  bool hasAskBranch = true,
}) {
  return [
    _homeDest,
    _searchDest,
    _libraryDest,
    if (hasStatsBranch) _statsDest,
    if (hasAskBranch) _askDest,
  ];
}

/// Android TV sidebar destinations (Ask is hidden on TV).
List<ShellDestination> tvDestinations({required bool hasYtmBranch}) {
  return [
    _homeDest,
    _searchDest,
    _libraryDest,
    if (hasYtmBranch) _ytMusicDest,
    _downloadsDest,
  ];
}

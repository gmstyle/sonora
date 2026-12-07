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
}

class MobileLastNonAskBranchNotifier extends Notifier<int> {
  @override
  int build() => kHomeBranchIndex;

  void record(int branchIndex) {
    if (branchIndex == kAskBranchIndex || branchIndex == kSettingsBranchIndex) {
      return;
    }
    if (state != branchIndex) {
      state = branchIndex;
    }
  }
}

/// Tracks the last non-Ask branch visited on mobile so Ask Back returns there.
final mobileLastNonAskBranchProvider =
    NotifierProvider<MobileLastNonAskBranchNotifier, int>(
      MobileLastNonAskBranchNotifier.new,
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

final ShellDestination _askDest = ShellDestination(
  branchIndex: kAskBranchIndex,
  label: (l) => l.askNavLabel,
  iconBuilder: (_, {required selected, color, size = 24}) =>
      AskIcon(size: size, color: color),
);

/// Mobile bottom NavigationBar destinations (capped at 5; Ask lives in a FAB).
List<ShellDestination> mobilePrimaryDestinations({required bool hasYtmBranch}) {
  return [
    _homeDest,
    _searchDest,
    _libraryDest,
    if (hasYtmBranch) _ytMusicDest,
    _downloadsDest,
  ];
}

/// Tablet NavigationRail and Wide NavigationDrawer destinations.
List<ShellDestination> railAndDrawerDestinations({required bool hasYtmBranch}) {
  return [
    _homeDest,
    _searchDest,
    _libraryDest,
    if (hasYtmBranch) _ytMusicDest,
    _downloadsDest,
    _askDest,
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

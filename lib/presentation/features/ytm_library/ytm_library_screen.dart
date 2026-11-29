import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/layout_breakpoints.dart';
import '../../providers/android_tv_provider.dart';
import '../../providers/youtube_account_provider.dart';
import '../tv/screens/tv_ytm_library_screen.dart';
import 'layouts/ytm_library_mobile_layout.dart';
import 'layouts/ytm_library_tablet_layout.dart';
import 'layouts/ytm_library_wide_layout.dart';
import 'widgets/ytm_signed_out_view.dart';

/// Root entry for `/ytmusic`, dispatching to TV, guest prompt, or width shell.
class YtmLibraryScreen extends ConsumerWidget {
  const YtmLibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(isAndroidTvProvider)) {
      return const TvYtmLibraryScreen();
    }
    if (!ref.watch(youtubeAccountProvider).signedIn) {
      return const YtmSignedOutView();
    }

    final size = MediaQuery.sizeOf(context);
    if (isCompactShell(size)) {
      return const YtmLibraryMobileLayout();
    }
    if (size.width >= kExpandedBreakpoint) {
      return const YtmLibraryWideLayout();
    }
    return const YtmLibraryTabletLayout();
  }
}

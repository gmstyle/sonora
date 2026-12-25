import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/layout_breakpoints.dart';
import '../../providers/android_tv_provider.dart';
import '../../providers/youtube_account_provider.dart';
import '../tv/screens/tv_ytm_library_screen.dart';
import 'layouts/ytm_library_mobile_layout.dart';
import 'widgets/ytm_library_split_layout.dart';
import 'widgets/ytm_signed_out_view.dart';

/// Root entry for `/ytmusic`, dispatching to TV, guest prompt, or width shell.
class YtmLibraryScreen extends ConsumerWidget {
  const YtmLibraryScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(isAndroidTvProvider)) {
      return TvYtmLibraryScreen(embedded: embedded);
    }
    if (!ref.watch(youtubeAccountProvider).signedIn) {
      return YtmSignedOutView(embedded: embedded);
    }

    final size = MediaQuery.sizeOf(context);
    if (isCompactShell(size)) {
      return YtmLibraryMobileLayout(embedded: embedded);
    }
    return YtmLibrarySplitLayout(embedded: embedded);
  }
}

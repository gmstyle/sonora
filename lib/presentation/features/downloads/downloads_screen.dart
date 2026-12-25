import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/layout_breakpoints.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/android_tv_provider.dart';
import '../../providers/download_provider.dart';
import '../../shared/widgets/empty_state_widget.dart';
import '../../shared/widgets/error_retry_widget.dart';
import '../../shared/widgets/mobile_shared_top_bar.dart';
import '../../shared/widgets/shimmer_loading.dart';
import '../tv/screens/tv_downloads_screen.dart';
import 'widgets/completed_downloads_view.dart';

class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(isAndroidTvProvider)) {
      return TvDownloadsScreen(embedded: embedded);
    }
    final activeDownloads = ref.watch(activeDownloadsProvider);
    final allDownloadsAsync = ref.watch(allDownloadsProvider);

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = MediaQuery.sizeOf(context);
        final isCompact = isCompactShell(size);
        final useSharedBar =
            !embedded &&
            isCompact &&
            MobileTopBarScope.hasSharedTopBar(context);
        final sharedTopInset = useSharedBar
            ? MobileTopBarScope.fullTopInset(context)
            : 0.0;

        Widget contentWidget() {
          return allDownloadsAsync.when(
            loading: () => ListView.builder(
              itemCount: 6,
              padding: EdgeInsets.only(top: sharedTopInset + 8),
              itemBuilder: (_, _) =>
                  const ShimmerLoading(variant: ShimmerVariant.tile),
            ),
            error: (e, _) => Padding(
              padding: EdgeInsets.only(top: sharedTopInset),
              child: ErrorRetryWidget(
                message: AppLocalizations.of(context)!.failedToLoadDownloads,
                onRetry: () => ref.invalidate(allDownloadsProvider),
              ),
            ),
            data: (completed) {
              if (activeDownloads.isEmpty && completed.isEmpty) {
                final l10n = AppLocalizations.of(context)!;
                return Padding(
                  padding: EdgeInsets.only(top: sharedTopInset),
                  child: EmptyStateWidget(
                    icon: LucideIcons.download,
                    title: l10n.noDownloadsYet,
                    body: l10n.noDownloadsHint,
                    buttonLabel: l10n.goToSearch,
                    onButtonPressed: () => context.go('/search'),
                  ),
                );
              }
              return Padding(
                padding: EdgeInsets.only(top: sharedTopInset),
                child: CompletedDownloadsView(isCompact: isCompact),
              );
            },
          );
        }

        if (isCompact) {
          if (embedded) return contentWidget();
          return Scaffold(
            appBar: useSharedBar
                ? null
                : AppBar(title: Text(AppLocalizations.of(context)!.downloads)),
            body: contentWidget(),
          );
        }

        final theme = Theme.of(context);
        final body = contentWidget();
        if (embedded) return body;

        return Scaffold(
          backgroundColor: theme.colorScheme.surface,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                child: Text(
                  AppLocalizations.of(context)!.downloads,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Expanded(child: body),
            ],
          ),
        );
      },
    );
  }
}

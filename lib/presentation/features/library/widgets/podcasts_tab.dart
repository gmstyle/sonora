import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/utils/layout_breakpoints.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../providers/settings_provider.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/error_retry_widget.dart';
import '../../../shared/widgets/collection_shimmer.dart';
import '../../../shared/widgets/podcast_card.dart';
import '../../../shared/widgets/podcast_tile.dart';
import '../providers/library_provider.dart';

class PodcastsTab extends ConsumerWidget {
  const PodcastsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(sortedLikedPodcastsProvider);
    final isGridView = ref.watch(settingsProvider).isLibraryGridView;
    final isMobile = isCompactShell(MediaQuery.sizeOf(context));

    return async.when(
      loading: () => LibraryCollectionShimmer(grid: isGridView),
      error: (e, _) => ErrorRetryWidget(
        message: AppLocalizations.of(context)!.noLikedPodcasts,
        onRetry: () => ref.invalidate(likedPodcastsProvider),
      ),
      data: (podcasts) {
        if (podcasts.isEmpty) {
          final l10n = AppLocalizations.of(context)!;
          return EmptyStateWidget(
            icon: LucideIcons.mic,
            title: l10n.noLikedPodcasts,
            body: l10n.noLikedPodcastsHint,
            buttonLabel: l10n.goToSearch,
            onButtonPressed: () => context.go('/search'),
          );
        }
        return RefreshIndicator(
          onRefresh: () => ref.refresh(likedPodcastsProvider.future),
          child: isGridView
              ? GridView.builder(
                  padding: EdgeInsets.only(
                    left: 16,
                    right: 16,
                    top: 16,
                    bottom: MediaQuery.of(context).padding.bottom + 16,
                  ),
                  gridDelegate: libraryCollectionGridDelegate(
                    compact: isMobile,
                    style: LibraryCollectionStyle.media,
                  ),
                  itemCount: podcasts.length,
                  itemBuilder: (context, i) {
                    final p = podcasts[i];
                    return PodcastCard(
                      browseId: p.browseId,
                      name: p.name,
                      author: p.authorName,
                      thumbnailUrl: p.thumbnailUrl,
                      heroTag: 'library_podcast_${p.browseId}',
                    );
                  },
                )
              : ListView.builder(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.of(context).padding.bottom + 16,
                  ),
                  itemCount: podcasts.length,
                  itemBuilder: (_, i) {
                    final p = podcasts[i];
                    return PodcastTile(
                      browseId: p.browseId,
                      name: p.name,
                      author: p.authorName,
                      thumbnailUrl: p.thumbnailUrl,
                      showMenuButton: true,
                    );
                  },
                ),
        );
      },
    );
  }
}

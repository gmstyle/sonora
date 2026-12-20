import 'dart:async';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../providers/android_tv_provider.dart';
import '../../../providers/connectivity_provider.dart';
import '../../../providers/song_credits_provider.dart';
import '../empty_state_widget.dart';
import '../error_retry_widget.dart';
import '../explicit_badge.dart';
import '../shimmer_loading.dart';
import '../thumbnail_widget.dart';
import 'action_tiles.dart';
import 'context_menu_presenter.dart';

/// Context menu tile that checks credits availability and disables itself when
/// offline or when YouTube Music returns no credits for [videoId].
class SongCreditsActionTile extends ConsumerWidget {
  final String videoId;
  final String title;
  final String artist;
  final String? thumbnailUrl;
  final bool isExplicit;

  const SongCreditsActionTile({
    super.key,
    required this.videoId,
    required this.title,
    required this.artist,
    this.thumbnailUrl,
    this.isExplicit = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final isOffline = ref.watch(isOfflineProvider);
    if (isOffline) {
      return ActionTile(
        icon: LucideIcons.info,
        label: l10n.viewSongCredits,
        enabled: false,
        onTap: () {},
      );
    }

    final creditsAsync = ref.watch(songCreditsProvider(videoId));
    if (creditsAsync.isLoading) {
      return LoadingTile(icon: LucideIcons.info, label: l10n.viewSongCredits);
    }

    final hasCredits = creditsAsync.asData?.value?.hasCredits ?? false;
    return ActionTile(
      icon: LucideIcons.info,
      label: l10n.viewSongCredits,
      enabled: hasCredits,
      onTap: () {
        final hostContext = Navigator.of(context, rootNavigator: true).context;
        Navigator.pop(context);
        if (!hostContext.mounted) return;
        unawaited(
          showSongCreditsSheet(
            hostContext,
            videoId: videoId,
            title: title,
            artist: artist,
            thumbnailUrl: thumbnailUrl,
            isExplicit: isExplicit,
          ),
        );
      },
    );
  }
}

/// Opens the song credits sheet (dialog on wide / Android TV, bottom sheet
/// otherwise).
Future<void> showSongCreditsSheet(
  BuildContext context, {
  required String videoId,
  required String title,
  required String artist,
  String? thumbnailUrl,
  bool isExplicit = false,
}) {
  return presentContextMenu(
    context,
    SongCreditsSheet(
      videoId: videoId,
      title: title,
      artist: artist,
      thumbnailUrl: thumbnailUrl,
      isExplicit: isExplicit,
    ),
  );
}

class SongCreditsSheet extends ConsumerWidget {
  final String videoId;
  final String title;
  final String artist;
  final String? thumbnailUrl;
  final bool isExplicit;

  const SongCreditsSheet({
    super.key,
    required this.videoId,
    required this.title,
    required this.artist,
    this.thumbnailUrl,
    this.isExplicit = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final creditsAsync = ref.watch(songCreditsProvider(videoId));
    final isTv = ref.watch(isAndroidTvProvider);
    final showDesktopClose =
        !isTv && MediaQuery.sizeOf(context).width >= kExpandedBreakpoint;

    final loaded = creditsAsync.asData?.value;
    final resolvedThumb = (loaded != null && loaded.thumbnails.isNotEmpty)
        ? loaded.thumbnails.last.url
        : thumbnailUrl;
    final resolvedTitle = (loaded != null && loaded.title.isNotEmpty)
        ? loaded.title
        : title;
    final resolvedSubtitle = loaded?.year != null
        ? '$artist • ${loaded!.year}'
        : artist;

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
            child: Row(
              children: [
                ThumbnailWidget(
                  imageUrl: resolvedThumb,
                  size: 48,
                  shape: ThumbnailShape.rounded,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            if (isExplicit)
                              const WidgetSpan(
                                alignment: PlaceholderAlignment.middle,
                                child: Padding(
                                  padding: EdgeInsets.only(right: 4),
                                  child: ExplicitBadge(),
                                ),
                              ),
                            TextSpan(
                              text: resolvedTitle,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        resolvedSubtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (showDesktopClose)
                  IconButton(
                    icon: const Icon(LucideIcons.x),
                    tooltip: l10n.close,
                    onPressed: () => Navigator.pop(context),
                  )
                else
                  const SizedBox(width: 8),
              ],
            ),
          ),
          const Divider(),
          creditsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ShimmerLoading(variant: ShimmerVariant.tile),
                  SizedBox(height: 8),
                  ShimmerLoading(variant: ShimmerVariant.tile),
                  SizedBox(height: 8),
                  ShimmerLoading(variant: ShimmerVariant.tile),
                ],
              ),
            ),
            error: (e, _) {
              debugPrint('Failed to load song credits for $videoId: $e');
              return ErrorRetryWidget(
                message: l10n.songCreditsLoadFailed,
                shrinkWrap: true,
                onRetry: () => ref.invalidate(songCreditsProvider(videoId)),
              );
            },
            data: (credits) {
              if (credits == null || !credits.hasCredits) {
                return EmptyStateWidget(
                  icon: LucideIcons.info,
                  title: l10n.songCreditsUnavailable,
                  shrinkWrap: true,
                );
              }
              return Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < credits.sections.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        _CreditSectionCard(section: credits.sections[i]),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CreditSectionCard extends StatelessWidget {
  final SongCreditSection section;

  const _CreditSectionCard({required this.section});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (section.title.isNotEmpty)
            Text(
              section.title,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          if (section.title.isNotEmpty && section.entries.isNotEmpty)
            const SizedBox(height: 6),
          for (var i = 0; i < section.entries.length; i++) ...[
            if (i > 0) const SizedBox(height: 2),
            Text(section.entries[i], style: theme.textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }
}

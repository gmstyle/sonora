import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shimmer/shimmer.dart';

import '../../../../domain/models/library_models.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../features/tv/tv_metrics.dart';
import '../../../features/tv/widgets/tv_focusable.dart';
import '../../../providers/android_tv_provider.dart';
import '../../../providers/library_notifier.dart';
import '../detail_affinity_button.dart';

/// Shared pill row used by context menu tiles when rendered on Android TV.
class TvContextMenuTile extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final String label;
  final VoidCallback? onTap;
  final bool enabled;
  final bool destructive;

  const TvContextMenuTile({
    super.key,
    required this.icon,
    this.iconColor,
    required this.label,
    this.onTap,
    this.enabled = true,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final errorColor = Theme.of(context).colorScheme.error;
    final fg = enabled
        ? (destructive ? errorColor : TvColors.textPrimary)
        : TvColors.textSecondary.withValues(alpha: 0.45);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      child: TvFocusable(
        onSelect: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: enabled ? 0.06 : 0.02),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: TvColors.borderFaint),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: enabled
                    ? (iconColor ??
                          (destructive ? errorColor : TvColors.textSecondary))
                    : fg,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(color: fg, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ActionTile extends ConsumerWidget {
  /// Material icon for the touch list and the TV pill.
  final IconData? icon;

  /// Custom leading mark for the touch list; wins over [icon].
  final Widget? leading;
  final String label;
  final VoidCallback onTap;
  final bool enabled;
  final bool destructive;

  const ActionTile({
    super.key,
    this.icon,
    this.leading,
    required this.label,
    required this.onTap,
    this.enabled = true,
    this.destructive = false,
  }) : assert(icon != null || leading != null, 'ActionTile needs an icon');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final iconData = icon;
    if (ref.watch(isAndroidTvProvider)) {
      // Custom marks (the Ask icon) have no IconData pill; the Ask actions are
      // filtered out on TV by their callers.
      if (iconData == null) return const SizedBox.shrink();
      return TvContextMenuTile(
        icon: iconData,
        label: label,
        onTap: onTap,
        enabled: enabled,
        destructive: destructive,
      );
    }
    final errorColor = Theme.of(context).colorScheme.error;
    final useError = destructive && enabled;
    return ListTile(
      leading: leading ?? Icon(iconData, color: useError ? errorColor : null),
      title: Text(label, style: useError ? TextStyle(color: errorColor) : null),
      onTap: enabled ? onTap : null,
      enabled: enabled,
      dense: true,
    );
  }
}

/// Configuration for a pill button inside [ContextQuickActionRow].
class ContextQuickAction {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool enabled;
  final bool isActive;
  final bool isPrimary;
  final String? tooltip;

  const ContextQuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.enabled = true,
    this.isActive = false,
    this.isPrimary = false,
    this.tooltip,
  });
}

/// Horizontal row of compact quick-action pills at the top of a context menu.
class ContextQuickActionRow extends ConsumerWidget {
  final List<ContextQuickAction> actions;
  final EdgeInsetsGeometry padding;

  const ContextQuickActionRow({
    super.key,
    required this.actions,
    this.padding = const EdgeInsets.fromLTRB(12, 10, 12, 6),
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (actions.isEmpty) return const SizedBox.shrink();
    final isTv = ref.watch(isAndroidTvProvider);
    final cs = Theme.of(context).colorScheme;
    final labelStyle = Theme.of(context).textTheme.labelSmall
        ?.copyWith(fontWeight: FontWeight.w600);

    return Padding(
      padding: padding,
      child: Row(
        children: [
          for (var i = 0; i < actions.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: isTv
                  ? _buildTvPill(context, cs, labelStyle, actions[i])
                  : _buildTouchPill(context, cs, labelStyle, actions[i]),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTouchPill(
    BuildContext context,
    ColorScheme cs,
    TextStyle? labelStyle,
    ContextQuickAction action,
  ) {
    final bg = action.isActive
        ? cs.primary.withValues(alpha: 0.14)
        : cs.surfaceContainerHigh;
    final borderColor = action.isActive
        ? cs.primary
        : cs.outlineVariant.withValues(alpha: 0.35);
    final fg = action.isActive ? cs.primary : cs.onSurface;

    final pill = Opacity(
      opacity: action.enabled ? 1.0 : 0.42,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: borderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: action.enabled ? action.onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(action.icon, size: 19, color: fg),
                const SizedBox(height: 5),
                Text(
                  action.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: labelStyle?.copyWith(color: fg),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (action.tooltip == null) return pill;
    return Tooltip(message: action.tooltip!, child: pill);
  }

  Widget _buildTvPill(
    BuildContext context,
    ColorScheme cs,
    TextStyle? labelStyle,
    ContextQuickAction action,
  ) {
    final bg = action.isPrimary
        ? cs.primary
        : (action.isActive
              ? cs.primary.withValues(alpha: 0.16)
              : TvColors.surfaceCard);
    final borderColor = action.isActive ? cs.primary : TvColors.borderFaint;
    final fg = action.isPrimary
        ? cs.onPrimary
        : (action.isActive ? cs.primary : TvColors.textPrimary);

    return Opacity(
      opacity: action.enabled ? 1.0 : 0.42,
      child: TvFocusable(
        onSelect: action.enabled ? action.onTap : null,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(action.icon, size: 18, color: fg),
              const SizedBox(height: 4),
              Text(
                action.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: labelStyle?.copyWith(color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact circular local-like toggle button for context menu headers.
class ContextHeaderLikeButton extends ConsumerWidget {
  final String videoId;
  final String title;
  final String artist;
  final String? thumbnailUrl;
  final String? artistId;
  final String? albumId;
  final String? artistsJson;
  final bool isVideo;
  final bool isExplicit;
  final int? duration;
  final bool isPlayable;

  const ContextHeaderLikeButton({
    super.key,
    required this.videoId,
    required this.title,
    required this.artist,
    this.thumbnailUrl,
    this.artistId,
    this.albumId,
    this.artistsJson,
    this.isVideo = false,
    this.isExplicit = false,
    this.duration,
    this.isPlayable = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final likedAsync = ref.watch(likedSongProvider(videoId));

    return likedAsync.when(
      loading: () => isPlayable
          ? IconButton(
              icon: const Icon(DetailAffinityButton.likeIdle, size: 18),
              tooltip: l10n.like,
              onPressed: null,
              style: IconButton.styleFrom(
                minimumSize: const Size(36, 36),
                fixedSize: const Size(36, 36),
                padding: EdgeInsets.zero,
                backgroundColor: cs.surfaceContainer,
              ),
            )
          : const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (liked) {
        final isLiked = liked != null;
        if (!isPlayable && !isLiked) return const SizedBox.shrink();
        final color = DetailAffinityButton.glyphColor(
          cs,
          isActive: isLiked,
          activeColor: DetailAffinityButton.likeColor(cs),
        );
        return IconButton(
          icon: Icon(
            isLiked
                ? DetailAffinityButton.likeActive
                : DetailAffinityButton.likeIdle,
            size: 18,
            color: color,
          ),
          tooltip: isLiked ? l10n.unlike : l10n.like,
          onPressed: () {
            ref
                .read(libraryNotifierProvider.notifier)
                .toggleLikedSong(
                  LikedSongModel(
                    videoId: videoId,
                    title: title,
                    artist: artist,
                    thumbnailUrl: thumbnailUrl,
                    artistId: artistId,
                    albumId: albumId,
                    artistsJson: artistsJson,
                    addedAt: DateTime.now(),
                    isVideo: isVideo,
                    isExplicit: isExplicit,
                    duration: duration,
                  ),
                );
          },
          style: IconButton.styleFrom(
            minimumSize: const Size(36, 36),
            fixedSize: const Size(36, 36),
            padding: EdgeInsets.zero,
            backgroundColor: isLiked
                ? cs.primary.withValues(alpha: 0.14)
                : cs.surfaceContainer,
          ),
        );
      },
    );
  }
}

/// Subtle inset divider separating logical groups inside a context menu.
class ContextMenuSectionDivider extends ConsumerWidget {
  const ContextMenuSectionDivider({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isTv = ref.watch(isAndroidTvProvider);
    final cs = Theme.of(context).colorScheme;
    return Divider(
      height: 12,
      indent: 16,
      endIndent: 16,
      color: isTv ? TvColors.border : cs.outlineVariant.withValues(alpha: 0.4),
    );
  }
}

class LoadingTile extends StatelessWidget {
  final IconData icon;
  final String label;

  const LoadingTile({super.key, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final baseColor = cs.surfaceContainerHighest;
    final highlightColor = cs.surfaceContainerLow;
    return Shimmer.fromColors(
      baseColor: baseColor,
      highlightColor: highlightColor,
      child: ListTile(
        leading: SizedBox(
          width: 24,
          height: 24,
          child: ColoredBox(color: cs.onSurface.withAlpha(40)),
        ),
        title: SizedBox(
          height: 14,
          child: ColoredBox(color: cs.onSurface.withAlpha(30)),
        ),
        enabled: false,
        dense: true,
      ),
    );
  }
}

class LikeActionTile extends ConsumerWidget {
  final String videoId;
  final String title;
  final String artist;
  final String? thumbnailUrl;
  final String? artistId;
  final String? albumId;
  final String? artistsJson;
  final bool isVideo;
  final bool isExplicit;
  final int? duration;
  final bool isPlayable;

  const LikeActionTile({
    super.key,
    required this.videoId,
    required this.title,
    required this.artist,
    this.thumbnailUrl,
    this.artistId,
    this.albumId,
    this.artistsJson,
    this.isVideo = false,
    this.isExplicit = false,
    this.duration,
    this.isPlayable = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isTv = ref.watch(isAndroidTvProvider);
    final likedAsync = ref.watch(likedSongProvider(videoId));
    return likedAsync.when(
      loading: () => isPlayable
          ? (isTv
                ? TvContextMenuTile(
                    icon: DetailAffinityButton.likeIdle,
                    label: AppLocalizations.of(context)!.like,
                    enabled: false,
                  )
                : ListTile(
                    leading: const Icon(DetailAffinityButton.likeIdle),
                    title: Text(AppLocalizations.of(context)!.like),
                    enabled: false,
                    dense: true,
                  ))
          : const SizedBox.shrink(),
      error: (e, _) => const SizedBox.shrink(),
      data: (liked) {
        final isLiked = liked != null;
        // Unplayable tracks cannot be newly liked; keep unlike for rows
        // already saved before this gate existed.
        if (!isPlayable && !isLiked) return const SizedBox.shrink();
        final icon = isLiked
            ? DetailAffinityButton.likeActive
            : DetailAffinityButton.likeIdle;
        final color = DetailAffinityButton.glyphColor(
          Theme.of(context).colorScheme,
          isActive: isLiked,
          activeColor: DetailAffinityButton.likeColor(
            Theme.of(context).colorScheme,
          ),
        );
        final label = isLiked
            ? AppLocalizations.of(context)!.unlike
            : AppLocalizations.of(context)!.like;
        void toggle() {
          ref
              .read(libraryNotifierProvider.notifier)
              .toggleLikedSong(
                LikedSongModel(
                  videoId: videoId,
                  title: title,
                  artist: artist,
                  thumbnailUrl: thumbnailUrl,
                  artistId: artistId,
                  albumId: albumId,
                  artistsJson: artistsJson,
                  addedAt: DateTime.now(),
                  isVideo: isVideo,
                  isExplicit: isExplicit,
                  duration: duration,
                ),
              );
        }

        if (isTv) {
          return TvContextMenuTile(
            icon: icon,
            iconColor: color,
            label: label,
            onTap: toggle,
          );
        }
        return ListTile(
          leading: Icon(icon, color: color),
          title: Text(label),
          onTap: toggle,
          dense: true,
        );
      },
    );
  }
}

class FollowArtistActionTile extends ConsumerWidget {
  final String artistId;
  final String name;
  final String? thumbnailUrl;

  const FollowArtistActionTile({
    super.key,
    required this.artistId,
    required this.name,
    this.thumbnailUrl,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isTv = ref.watch(isAndroidTvProvider);
    final followedAsync = ref.watch(followedArtistProvider(artistId));
    return followedAsync.when(
      loading: () => isTv
          ? TvContextMenuTile(
              icon: LucideIcons.userPlus,
              label: AppLocalizations.of(context)!.follow,
              enabled: false,
            )
          : ListTile(
              leading: Icon(LucideIcons.userPlus),
              title: Text(AppLocalizations.of(context)!.follow),
              enabled: false,
              dense: true,
            ),
      error: (e, _) => const SizedBox.shrink(),
      data: (followed) {
        final isFollowing = followed != null;
        final icon = isFollowing
            ? DetailAffinityButton.followActive
            : DetailAffinityButton.followIdle;
        final color = DetailAffinityButton.glyphColor(
          Theme.of(context).colorScheme,
          isActive: isFollowing,
          activeColor: DetailAffinityButton.brandColor(
            Theme.of(context).colorScheme,
          ),
        );
        final label = isFollowing
            ? AppLocalizations.of(context)!.following
            : AppLocalizations.of(context)!.follow;
        void toggle() {
          ref
              .read(libraryNotifierProvider.notifier)
              .toggleFollowedArtist(
                FollowedArtistModel(
                  artistId: artistId,
                  name: name,
                  thumbnailUrl: thumbnailUrl,
                  addedAt: DateTime.now(),
                ),
              );
        }

        if (isTv) {
          return TvContextMenuTile(
            icon: icon,
            iconColor: color,
            label: label,
            onTap: toggle,
          );
        }
        return ListTile(
          leading: Icon(icon, color: color),
          title: Text(label),
          onTap: toggle,
          dense: true,
        );
      },
    );
  }
}

class LikeAlbumActionTile extends ConsumerWidget {
  final String albumId;
  final String name;
  final String artistName;
  final String? artistId;
  final String? thumbnailUrl;
  final int? year;

  const LikeAlbumActionTile({
    super.key,
    required this.albumId,
    required this.name,
    required this.artistName,
    this.artistId,
    this.thumbnailUrl,
    this.year,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isTv = ref.watch(isAndroidTvProvider);
    final likedAsync = ref.watch(likedAlbumProvider(albumId));
    return likedAsync.when(
      loading: () => isTv
          ? TvContextMenuTile(
              icon: DetailAffinityButton.likeIdle,
              label: AppLocalizations.of(context)!.like,
              enabled: false,
            )
          : ListTile(
              leading: const Icon(DetailAffinityButton.likeIdle),
              title: Text(AppLocalizations.of(context)!.like),
              enabled: false,
              dense: true,
            ),
      error: (e, _) => const SizedBox.shrink(),
      data: (liked) {
        final isLiked = liked != null;
        final icon = isLiked
            ? DetailAffinityButton.likeActive
            : DetailAffinityButton.likeIdle;
        final color = DetailAffinityButton.glyphColor(
          Theme.of(context).colorScheme,
          isActive: isLiked,
          activeColor: DetailAffinityButton.likeColor(
            Theme.of(context).colorScheme,
          ),
        );
        final label = isLiked
            ? AppLocalizations.of(context)!.unlike
            : AppLocalizations.of(context)!.like;
        void toggle() {
          ref
              .read(libraryNotifierProvider.notifier)
              .toggleLikedAlbum(
                LikedAlbumModel(
                  albumId: albumId,
                  name: name,
                  artistName: artistName,
                  artistId: artistId,
                  thumbnailUrl: thumbnailUrl,
                  year: year,
                  addedAt: DateTime.now(),
                ),
              );
        }

        if (isTv) {
          return TvContextMenuTile(
            icon: icon,
            iconColor: color,
            label: label,
            onTap: toggle,
          );
        }
        return ListTile(
          leading: Icon(icon, color: color),
          title: Text(label),
          onTap: toggle,
          dense: true,
        );
      },
    );
  }
}

class LikePlaylistActionTile extends ConsumerWidget {
  final String playlistId;
  final String name;
  final String? thumbnailUrl;

  const LikePlaylistActionTile({
    super.key,
    required this.playlistId,
    required this.name,
    this.thumbnailUrl,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isTv = ref.watch(isAndroidTvProvider);
    final likedAsync = ref.watch(likedPlaylistProvider(playlistId));
    return likedAsync.when(
      loading: () => isTv
          ? TvContextMenuTile(
              icon: DetailAffinityButton.likeIdle,
              label: AppLocalizations.of(context)!.like,
              enabled: false,
            )
          : ListTile(
              leading: const Icon(DetailAffinityButton.likeIdle),
              title: Text(AppLocalizations.of(context)!.like),
              enabled: false,
              dense: true,
            ),
      error: (e, _) => const SizedBox.shrink(),
      data: (liked) {
        final isLiked = liked != null;
        final icon = isLiked
            ? DetailAffinityButton.likeActive
            : DetailAffinityButton.likeIdle;
        final color = DetailAffinityButton.glyphColor(
          Theme.of(context).colorScheme,
          isActive: isLiked,
          activeColor: DetailAffinityButton.likeColor(
            Theme.of(context).colorScheme,
          ),
        );
        final label = isLiked
            ? AppLocalizations.of(context)!.unlike
            : AppLocalizations.of(context)!.like;
        void toggle() {
          ref
              .read(libraryNotifierProvider.notifier)
              .toggleLikedPlaylist(
                LikedPlaylistModel(
                  playlistId: playlistId,
                  name: name,
                  thumbnailUrl: thumbnailUrl,
                  addedAt: DateTime.now(),
                ),
              );
        }

        if (isTv) {
          return TvContextMenuTile(
            icon: icon,
            iconColor: color,
            label: label,
            onTap: toggle,
          );
        }
        return ListTile(
          leading: Icon(icon, color: color),
          title: Text(label),
          onTap: toggle,
          dense: true,
        );
      },
    );
  }
}

import 'dart:async';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/extensions/duration_ext.dart';
import '../../../core/extensions/stat_format.dart';
import '../../../core/theme/sonora_pulse_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/player_provider.dart';
import '../../providers/connectivity_provider.dart';
import '../../providers/download_provider.dart';
import '../../providers/action_feedback_provider.dart';
import '../../providers/youtube_account_provider.dart';
import '../../providers/ytm_library_notifier.dart';
import 'context_menu_sheet.dart';
import 'thumbnail_widget.dart';
import 'video_badge.dart';
import 'explicit_badge.dart';

class SongTile extends ConsumerStatefulWidget {
  final String videoId;
  final String title;
  final String artist;
  final String? thumbnailUrl;
  final int? duration;
  final bool isVideo;
  final String? albumName;
  final String? artistId;
  final String? albumId;
  final List<ArtistBasic>? artists;
  final String? artistsJson;
  final String? playCount;
  final int? viewCount;
  final bool isExplicit;
  final bool isPlayable;
  final int? index;
  final Widget? leadingOverride;
  final List<Widget>? trailingActions;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onRemoveFromHistory;
  final String? ytmPlaylistId;
  final String? ytmSetVideoId;
  final String? ytmHistoryFeedbackToken;
  final bool showMenuButton;

  /// Pulse track-row card (Stitch continue-listening): white/surface fill,
  /// radius 12, light shadow. Flat [ListTile] when false (album/playlist lists).
  final bool elevated;

  const SongTile({
    super.key,
    required this.videoId,
    required this.title,
    required this.artist,
    this.thumbnailUrl,
    this.duration,
    this.isVideo = false,
    this.albumName,
    this.artistId,
    this.albumId,
    this.artists,
    this.artistsJson,
    this.playCount,
    this.viewCount,
    this.isExplicit = false,
    this.isPlayable = true,
    this.index,
    this.leadingOverride,
    this.trailingActions,
    this.onTap,
    this.onLongPress,
    this.onRemoveFromHistory,
    this.ytmPlaylistId,
    this.ytmSetVideoId,
    this.ytmHistoryFeedbackToken,
    this.showMenuButton = false,
    this.elevated = false,
  });

  @override
  ConsumerState<SongTile> createState() => _SongTileState();
}

class _SongTileState extends ConsumerState<SongTile> {
  bool _hovered = false;

  void _openContextMenu() {
    ContextMenuSheet.showForSong(
      context,
      videoId: widget.videoId,
      title: widget.title,
      artist: widget.artist,
      thumbnailUrl: widget.thumbnailUrl,
      duration: widget.duration,
      isVideo: widget.isVideo,
      albumName: widget.albumName,
      artistId: widget.artistId,
      albumId: widget.albumId,
      artists: widget.artists,
      artistsJson: widget.artistsJson,
      playCount: widget.playCount,
      viewCount: widget.viewCount,
      isExplicit: widget.isExplicit,
      isPlayable: widget.isPlayable,
      ytmPlaylistId: widget.ytmPlaylistId,
      ytmSetVideoId: widget.ytmSetVideoId,
      ytmHistoryFeedbackToken: widget.ytmHistoryFeedbackToken,
      onRemoveFromHistory: widget.onRemoveFromHistory,
    );
  }

  VoidCallback get _handleContextMenu => widget.onLongPress ?? _openContextMenu;

  String get videoId => widget.videoId;
  String get title => widget.title;
  String get artist => widget.artist;
  String? get thumbnailUrl => widget.thumbnailUrl;
  int? get duration => widget.duration;
  bool get isVideo => widget.isVideo;
  String? get albumName => widget.albumName;
  String? get artistId => widget.artistId;
  String? get albumId => widget.albumId;
  List<ArtistBasic>? get artists => widget.artists;
  String? get artistsJson => widget.artistsJson;
  String? get playCount => widget.playCount;
  int? get viewCount => widget.viewCount;
  bool get isExplicit => widget.isExplicit;
  bool get isPlayable => widget.isPlayable;
  int? get index => widget.index;
  Widget? get leadingOverride => widget.leadingOverride;
  List<Widget>? get trailingActions => widget.trailingActions;
  VoidCallback? get onTap => widget.onTap;
  String? get ytmPlaylistId => widget.ytmPlaylistId;
  String? get ytmSetVideoId => widget.ytmSetVideoId;
  bool get showMenuButton => widget.showMenuButton;
  bool get elevated => widget.elevated;

  @override
  Widget build(BuildContext context) {
    final statLabel = _formatStat();
    final downloadedIds = ref.watch(downloadedIdsProvider);
    final isDownloaded = downloadedIds.contains(videoId);
    final colors = Theme.of(context).colorScheme;
    final isDark = colors.brightness == Brightness.dark;

    final tile = ListTile(
      contentPadding: elevated
          ? const EdgeInsets.symmetric(horizontal: 10, vertical: 2)
          : null,
      visualDensity: elevated ? VisualDensity.compact : null,
      minVerticalPadding: elevated ? 8 : null,
      leading: leadingOverride ?? _buildLeading(context, isDownloaded),
      title: Text.rich(
        TextSpan(
          children: [
            if (isExplicit)
              const WidgetSpan(
                child: Padding(
                  padding: EdgeInsets.only(right: 6.0),
                  child: ExplicitBadge(),
                ),
                alignment: PlaceholderAlignment.middle,
              ),
            TextSpan(text: title),
          ],
        ),
        overflow: TextOverflow.ellipsis,
        maxLines: 1,
      ),
      subtitle: Text(
        [artist, if (albumName != null) albumName, ?statLabel].join(' · '),
        overflow: TextOverflow.ellipsis,
        maxLines: 1,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: colors.onSurfaceVariant),
      ),
      trailing: _buildTrailing(context),
      onTap: !isPlayable
          ? () {
              final l10n = AppLocalizations.of(context);
              if (l10n != null) {
                ref
                    .read(actionFeedbackProvider.notifier)
                    .report(
                      l10n.trackUnplayable(title),
                      kind: FeedbackKind.error,
                    );
              }
            }
          : onTap ??
                () => ref
                    .read(playerStateProvider.notifier)
                    .playVideoId(
                      videoId,
                      isVideo: isVideo,
                      isExplicit: isExplicit,
                    ),
      onLongPress: _handleContextMenu,
    );

    final interactiveTile = GestureDetector(
      behavior: HitTestBehavior.translucent,
      onSecondaryTap: _handleContextMenu,
      child: tile,
    );

    Widget result = MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: interactiveTile,
    );
    if (elevated) {
      final cardColor = isDark
          ? colors.surfaceContainer
          : colors.surfaceContainerLowest;
      result = Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Material(
          color: cardColor,
          elevation: isDark ? 0 : 1,
          shadowColor: colors.shadow.withValues(alpha: 0.12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SonoraPulseTokens.radiusSm),
            side: BorderSide(
              color: colors.outlineVariant.withValues(
                alpha: isDark ? 0.5 : 0.9,
              ),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: MouseRegion(
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() => _hovered = false),
            child: interactiveTile,
          ),
        ),
      );
    }

    if (isPlayable) return result;
    return Opacity(opacity: 0.5, child: result);
  }

  Widget _buildLeading(BuildContext context, bool isDownloaded) {
    final thumbnail = Stack(
      children: [
        ThumbnailWidget(
          imageUrl: thumbnailUrl,
          size: 48,
          shape: ThumbnailShape.rounded,
        ),
        if (isVideo)
          Positioned(
            bottom: 0,
            right: isDownloaded ? null : 0,
            left: isDownloaded ? 0 : null,
            child: const VideoBadge(
              padding: EdgeInsets.symmetric(horizontal: 3, vertical: 1),
              borderRadius: 3,
            ),
          ),
        if (isDownloaded)
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                LucideIcons.download,
                size: 10,
                color: Theme.of(context).colorScheme.onPrimaryContainer,
              ),
            ),
          ),
      ],
    );

    if (index != null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '$index',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          thumbnail,
        ],
      );
    }

    return thumbnail;
  }

  String? _formatStat() {
    if (playCount != null && playCount!.isNotEmpty) {
      return stripYtLabel(playCount);
    }
    if (viewCount != null) return viewCount!.toCompact();
    return null;
  }

  Widget? _buildTrailing(BuildContext context) {
    final hasDuration = duration != null;
    final hasActions = trailingActions != null && trailingActions!.isNotEmpty;
    final canRemoveFromYtm =
        ytmPlaylistId != null &&
        ytmSetVideoId != null &&
        ytmSetVideoId!.isNotEmpty &&
        ref.watch(youtubeAccountProvider).signedIn;
    final showMenu = (showMenuButton || _hovered) && trailingActions == null;
    final isOffline = canRemoveFromYtm ? ref.watch(isOfflineProvider) : false;
    final l10n = (canRemoveFromYtm || showMenu)
        ? AppLocalizations.of(context)
        : null;
    final banIcon = !isPlayable
        ? Icon(
            LucideIcons.ban,
            size: 18,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          )
        : null;

    if (!hasDuration &&
        !hasActions &&
        banIcon == null &&
        !canRemoveFromYtm &&
        !showMenu) {
      return null;
    }

    final durationWidget = hasDuration
        ? Text(
            Duration(seconds: duration!).format(),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          )
        : null;

    final compactButtonStyle = IconButton.styleFrom(
      minimumSize: const Size(32, 32),
      padding: EdgeInsets.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ?durationWidget,
        if (banIcon != null) ...[
          if (durationWidget != null) const SizedBox(width: 8),
          banIcon,
        ],
        if (hasActions) ...[
          if (durationWidget != null || banIcon != null)
            const SizedBox(width: 8),
          ...trailingActions!,
        ],
        if (canRemoveFromYtm) ...[
          if (durationWidget != null || banIcon != null || hasActions)
            const SizedBox(width: 4),
          IconButton(
            style: compactButtonStyle,
            tooltip: l10n?.ytmRemoveFromPlaylist ?? 'Remove',
            icon: const Icon(LucideIcons.trash2, size: 18),
            onPressed: isOffline
                ? null
                : () {
                    final notifier = ref.read(
                      ytmLibraryActionsProvider.notifier,
                    );
                    final feedback = ref.read(actionFeedbackProvider.notifier);
                    unawaited(() async {
                      final ok = await notifier.removeVideoFromPlaylist(
                        ytmPlaylistId!,
                        setVideoId: ytmSetVideoId!,
                        videoId: videoId,
                      );
                      if (l10n != null) {
                        feedback.report(
                          ok
                              ? l10n.ytmRemovedFromPlaylist
                              : l10n.ytmActionFailed,
                          kind: ok ? FeedbackKind.confirm : FeedbackKind.error,
                        );
                      }
                    }());
                  },
          ),
        ],
        if (showMenu) ...[
          if (durationWidget != null ||
              banIcon != null ||
              hasActions ||
              canRemoveFromYtm)
            const SizedBox(width: 2),
          IconButton(
            style: compactButtonStyle,
            tooltip: l10n?.more ?? 'More',
            icon: const Icon(LucideIcons.ellipsisVertical, size: 18),
            onPressed: _handleContextMenu,
          ),
        ],
      ],
    );
  }
}

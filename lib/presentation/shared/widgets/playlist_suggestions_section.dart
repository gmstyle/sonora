import 'dart:async';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/artists_utils.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/action_feedback_provider.dart';
import '../../providers/connectivity_provider.dart';
import '../../providers/playlist_suggestions_provider.dart';
import 'shimmer_loading.dart';
import 'song_tile.dart';

/// Bottom suggestions section for editable YouTube Music playlists and local
/// custom playlists, providing 1-tap `+` addition and a Refresh button.
class PlaylistSuggestionsSection extends ConsumerStatefulWidget {
  final PlaylistSuggestionsKey suggestionsKey;
  final String playlistName;
  final Set<String> existingVideoIds;
  final String? initialContinuation;
  final VoidCallback? onAdded;

  PlaylistSuggestionsSection.ytm({
    super.key,
    required String playlistId,
    required this.playlistName,
    required this.existingVideoIds,
    this.initialContinuation,
  }) : suggestionsKey = YtmPlaylistSuggestionsKey(playlistId),
       onAdded = null;

  PlaylistSuggestionsSection.local({
    super.key,
    required int localPlaylistId,
    required this.playlistName,
    required this.existingVideoIds,
    this.onAdded,
  }) : suggestionsKey = LocalPlaylistSuggestionsKey(localPlaylistId),
       initialContinuation = null;

  bool get _isYtm => suggestionsKey is YtmPlaylistSuggestionsKey;

  @override
  ConsumerState<PlaylistSuggestionsSection> createState() =>
      _PlaylistSuggestionsSectionState();
}

class _PlaylistSuggestionsSectionState
    extends ConsumerState<PlaylistSuggestionsSection> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _ensureLoaded();
    });
  }

  @override
  void didUpdateWidget(covariant PlaylistSuggestionsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.suggestionsKey != widget.suggestionsKey) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _ensureLoaded();
      });
    }
  }

  void _ensureLoaded() {
    final isOffline = ref.read(isOfflineProvider);
    unawaited(
      ref
          .read(playlistSuggestionsProvider(widget.suggestionsKey).notifier)
          .ensureLoaded(
            playlistName: widget.playlistName,
            existingVideoIds: widget.existingVideoIds,
            initialContinuation: widget.initialContinuation,
            isOffline: isOffline,
          ),
    );
  }

  Future<void> _handleRefresh() async {
    final isOffline = ref.read(isOfflineProvider);
    await ref
        .read(playlistSuggestionsProvider(widget.suggestionsKey).notifier)
        .refresh(
          playlistName: widget.playlistName,
          existingVideoIds: widget.existingVideoIds,
          isOffline: isOffline,
        );
  }

  Future<void> _handleAdd(VideoDetailed track) async {
    final l10n = AppLocalizations.of(context)!;
    final feedback = ref.read(actionFeedbackProvider.notifier);
    final ok = await ref
        .read(playlistSuggestionsProvider(widget.suggestionsKey).notifier)
        .addTrack(track: track, onLocalUpdated: widget.onAdded);
    feedback.report(
      ok
          ? (widget._isYtm
                ? l10n.ytmAddedToPlaylist
                : l10n.addedToPlaylist(widget.playlistName))
          : (widget._isYtm ? l10n.ytmActionFailed : l10n.error),
      kind: ok ? FeedbackKind.confirm : FeedbackKind.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(playlistSuggestionsProvider(widget.suggestionsKey));
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final visibleTracks = state.tracks
        .where((t) => !widget.existingVideoIds.contains(t.videoId))
        .toList();
    final isInitialLoading =
        (state.isLoading || !state.initialized) && visibleTracks.isEmpty;
    final busy = state.isLoading || state.isRefreshing || !state.initialized;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 20),
        Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.45)),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.suggestedSongs,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton.icon(
              key: const Key('playlist-suggestions-refresh'),
              onPressed: busy ? null : () => unawaited(_handleRefresh()),
              icon: state.isRefreshing
                  ? SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: cs.primary,
                      ),
                    )
                  : const Icon(LucideIcons.refreshCw, size: 16),
              label: Text(l10n.refresh),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (isInitialLoading)
          Column(
            children: List.generate(
              4,
              (_) => const Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: ShimmerLoading(variant: ShimmerVariant.tile),
              ),
            ),
          )
        else if (visibleTracks.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              l10n.suggestedSongsEmpty,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: cs.onSurfaceVariant,
              ),
            ),
          )
        else
          Column(
            children: [
              for (final track in visibleTracks)
                _buildSuggestionTile(
                  context,
                  track,
                  l10n: l10n,
                  cs: cs,
                  isAdding: state.addingVideoIds.contains(track.videoId),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildSuggestionTile(
    BuildContext context,
    VideoDetailed track, {
    required AppLocalizations l10n,
    required ColorScheme cs,
    required bool isAdding,
  }) {
    return SongTile(
      key: ValueKey('suggestion-${track.videoId}'),
      videoId: track.videoId,
      title: track.name,
      artist: displayArtists(track.artists),
      artists: track.artists,
      artistId: primaryArtistId(track.artists),
      thumbnailUrl: track.thumbnails.isNotEmpty
          ? track.thumbnails.last.url
          : null,
      duration: track.duration,
      isVideo: track.type == 'VIDEO',
      isExplicit: track.isExplicit,
      isPlayable: track.isPlayable,
      trailingActions: [
        IconButton(
          key: Key('playlist-suggestion-add-${track.videoId}'),
          tooltip: l10n.addToPlaylist,
          onPressed: isAdding ? null : () => unawaited(_handleAdd(track)),
          icon: isAdding
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: cs.primary,
                  ),
                )
              : Icon(LucideIcons.plus, size: 20, color: cs.primary),
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }
}

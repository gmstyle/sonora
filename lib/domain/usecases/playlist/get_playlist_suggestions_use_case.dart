import 'dart:math';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';

import '../../../core/utils/artists_utils.dart';
import '../../models/library_models.dart';
import '../../repositories/library_repository.dart';
import '../../repositories/music_repository.dart';

/// Result batch returned by [GetPlaylistSuggestionsUseCase.forYtmPlaylist].
class PlaylistSuggestionsBatch {
  final List<VideoDetailed> tracks;
  final String? continuation;

  const PlaylistSuggestionsBatch({required this.tracks, this.continuation});
}

/// Loads track suggestions for editable YouTube Music playlists and local
/// custom playlists so users can populate empty or active playlists immediately.
class GetPlaylistSuggestionsUseCase {
  final MusicRepository _musicRepo;
  final LibraryRepository _libraryRepo;
  final Random _random;

  GetPlaylistSuggestionsUseCase(
    this._musicRepo,
    this._libraryRepo, {
    Random? random,
  }) : _random = random ?? Random();

  /// Fetches native YouTube Music suggestions first, falling back to online
  /// radio/search seeds and local library tracks when YouTube Music returns
  /// none (e.g. brand-new playlists) or fails.
  Future<PlaylistSuggestionsBatch> forYtmPlaylist({
    required String playlistId,
    required String playlistName,
    required Set<String> existingVideoIds,
    String? continuation,
    Set<String> excludeVideoIds = const {},
    int refreshCount = 0,
    int limit = 8,
  }) async {
    final canTryNative =
        refreshCount == 0 || (continuation != null && continuation.isNotEmpty);
    if (canTryNative) {
      try {
        final native = await _musicRepo.getPlaylistSuggestions(
          playlistId,
          continuation: continuation,
        );
        final filtered = _dedupeAndFilter(
          native.tracks,
          existingVideoIds: existingVideoIds,
        );
        if (filtered.isNotEmpty) {
          final unseen = filtered
              .where((t) => !excludeVideoIds.contains(t.videoId))
              .toList();
          if (unseen.isNotEmpty) {
            final seen = filtered
                .where((t) => excludeVideoIds.contains(t.videoId))
                .toList();
            final nextContinuation =
                native.continuation != null &&
                    native.continuation!.isNotEmpty &&
                    native.continuation != continuation
                ? native.continuation
                : null;
            return PlaylistSuggestionsBatch(
              tracks: [...unseen, ...seen].take(limit).toList(),
              continuation: nextContinuation,
            );
          }
        }
      } catch (_) {
        // Fall through to online/local fallback candidates.
      }
    }

    final fallback = await _buildFallbackSuggestions(
      playlistName: playlistName,
      existingVideoIds: existingVideoIds,
      isOffline: false,
      excludeVideoIds: excludeVideoIds,
      refreshCount: refreshCount,
      limit: limit,
    );
    return PlaylistSuggestionsBatch(tracks: fallback, continuation: null);
  }

  /// Fetches suggestions for a local custom playlist.
  ///
  /// Works offline using liked songs and recent listening history, and enriches
  /// with related radio tracks (or title search when empty) while online.
  Future<List<VideoDetailed>> forLocalPlaylist({
    required String playlistName,
    required Set<String> existingVideoIds,
    required bool isOffline,
    Set<String> excludeVideoIds = const {},
    int refreshCount = 0,
    int limit = 8,
  }) {
    return _buildFallbackSuggestions(
      playlistName: playlistName,
      existingVideoIds: existingVideoIds,
      isOffline: isOffline,
      excludeVideoIds: excludeVideoIds,
      refreshCount: refreshCount,
      limit: limit,
    );
  }

  Future<List<VideoDetailed>> _buildFallbackSuggestions({
    required String playlistName,
    required Set<String> existingVideoIds,
    required bool isOffline,
    required Set<String> excludeVideoIds,
    required int refreshCount,
    required int limit,
  }) async {
    final candidates = <VideoDetailed>[];

    if (!isOffline) {
      candidates.addAll(
        await _loadOnlineSeedCandidates(
          playlistName: playlistName,
          existingVideoIds: existingVideoIds,
          refreshCount: refreshCount,
        ),
      );
    }

    candidates.addAll(await _loadLocalCandidates());

    final cleaned = _dedupeAndFilter(
      candidates,
      existingVideoIds: existingVideoIds,
    );
    if (cleaned.isEmpty) return const [];

    final unseen = <VideoDetailed>[];
    final seen = <VideoDetailed>[];
    for (final track in cleaned) {
      if (excludeVideoIds.contains(track.videoId)) {
        seen.add(track);
      } else {
        unseen.add(track);
      }
    }

    if (refreshCount > 0 || excludeVideoIds.isNotEmpty) {
      unseen.shuffle(_random);
      seen.shuffle(_random);
    }

    return [...unseen, ...seen].take(limit).toList();
  }

  Future<List<VideoDetailed>> _loadOnlineSeedCandidates({
    required String playlistName,
    required Set<String> existingVideoIds,
    required int refreshCount,
  }) async {
    try {
      if (existingVideoIds.isNotEmpty) {
        final orderedSeeds = existingVideoIds.toList();
        final seedIndex =
            (orderedSeeds.length - 1 - (refreshCount % orderedSeeds.length))
                .clamp(0, orderedSeeds.length - 1);
        final watch = await _musicRepo.getWatchPlaylist(
          videoId: orderedSeeds[seedIndex],
          radio: true,
        );
        return watch.tracks
            .map(
              (t) => VideoDetailed(
                type: isMusicVideoType(t.musicVideoType) ? 'VIDEO' : 'SONG',
                videoId: t.videoId,
                name: t.title,
                artists: t.artists,
                duration: t.duration > 0 ? t.duration : null,
                thumbnails: t.thumbnails,
                isExplicit: t.isExplicit,
                musicVideoType: t.musicVideoType,
              ),
            )
            .toList();
      }

      final query = playlistName.trim();
      if (query.length >= 2) {
        final songs = await _musicRepo.searchSongs(query, limit: 15);
        return songs
            .map(
              (s) => VideoDetailed(
                type: s.type,
                videoId: s.videoId,
                name: s.name,
                artists: s.artists,
                duration: s.duration,
                thumbnails: s.thumbnails,
                isExplicit: s.isExplicit,
                musicVideoType: s.musicVideoType,
              ),
            )
            .toList();
      }
    } catch (_) {
      // Ignore network errors so local library suggestions still appear.
    }
    return const [];
  }

  Future<List<VideoDetailed>> _loadLocalCandidates() async {
    final results = <VideoDetailed>[];
    try {
      final liked = await _libraryRepo.getAllLikedSongs();
      for (final song in liked) {
        results.add(_likedToVideoDetailed(song));
      }
    } catch (_) {}

    try {
      final history = await _libraryRepo.getRecentHistory(limit: 40);
      for (final entry in history) {
        if (entry.contentType == 'episode') continue;
        results.add(_historyToVideoDetailed(entry));
      }
    } catch (_) {}

    return results;
  }

  List<VideoDetailed> _dedupeAndFilter(
    List<VideoDetailed> items, {
    required Set<String> existingVideoIds,
  }) {
    final seen = <String>{};
    final out = <VideoDetailed>[];
    for (final track in items) {
      if (!track.isPlayable || track.videoId.isEmpty) continue;
      if (existingVideoIds.contains(track.videoId)) continue;
      if (seen.add(track.videoId)) {
        out.add(track);
      }
    }
    return out;
  }

  VideoDetailed _likedToVideoDetailed(LikedSongModel song) {
    final artists = resolveArtistsList(
      artistsJson: song.artistsJson,
      artist: song.artist,
      artistId: song.artistId,
    );
    return VideoDetailed(
      type: song.isVideo ? 'VIDEO' : 'SONG',
      videoId: song.videoId,
      name: song.title,
      artists: artists,
      duration: song.duration,
      thumbnails: [
        if (song.thumbnailUrl != null && song.thumbnailUrl!.isNotEmpty)
          ThumbnailFull(url: song.thumbnailUrl!, width: 0, height: 0),
      ],
      isExplicit: song.isExplicit,
    );
  }

  VideoDetailed _historyToVideoDetailed(HistoryModel entry) {
    final artists = resolveArtistsList(artist: entry.artist);
    return VideoDetailed(
      type: entry.isVideo ? 'VIDEO' : 'SONG',
      videoId: entry.videoId,
      name: entry.title,
      artists: artists,
      duration: entry.duration,
      thumbnails: [
        if (entry.thumbnailUrl != null && entry.thumbnailUrl!.isNotEmpty)
          ThumbnailFull(url: entry.thumbnailUrl!, width: 0, height: 0),
      ],
      isExplicit: entry.isExplicit,
    );
  }
}

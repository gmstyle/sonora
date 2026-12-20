import 'dart:async';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/queue_track.dart';
import 'connectivity_provider.dart';
import 'player_provider.dart';
import 'settings_provider.dart';
import 'start_radio_use_case_provider.dart';

const int _kMaxCachedTracks = 12;
final Map<String, List<WatchQueueChip>> _tunerChipsCache = {};

/// Stable identity key for a [WatchQueueChip].
String watchQueueChipKey(WatchQueueChip chip) =>
    chip.uniqueId ??
    '${chip.title}|${chip.params ?? ''}|${chip.playlistId ?? ''}';

/// Clears the in-memory tuner chip cache (for unit/widget tests).
@visibleForTesting
void clearWatchQueueTunerCache() => _tunerChipsCache.clear();

class WatchQueueTunerState {
  final String? videoId;
  final List<WatchQueueChip> chips;
  final bool isLoading;
  final String? applyingChipKey;

  const WatchQueueTunerState({
    this.videoId,
    this.chips = const [],
    this.isLoading = false,
    this.applyingChipKey,
  });

  bool get hasChips => chips.isNotEmpty;
  bool get isApplying => applyingChipKey != null;

  WatchQueueTunerState copyWith({
    String? videoId,
    List<WatchQueueChip>? chips,
    bool? isLoading,
    String? applyingChipKey,
    bool clearApplying = false,
  }) {
    return WatchQueueTunerState(
      videoId: videoId ?? this.videoId,
      chips: chips ?? this.chips,
      isLoading: isLoading ?? this.isLoading,
      applyingChipKey: clearApplying
          ? null
          : (applyingChipKey ?? this.applyingChipKey),
    );
  }
}

void _cacheChips(String videoId, List<WatchQueueChip> chips) {
  _tunerChipsCache.remove(videoId);
  while (_tunerChipsCache.length >= _kMaxCachedTracks) {
    _tunerChipsCache.remove(_tunerChipsCache.keys.first);
  }
  _tunerChipsCache[videoId] = chips;
}

class WatchQueueTunerNotifier extends Notifier<WatchQueueTunerState> {
  int _requestSeq = 0;

  @override
  WatchQueueTunerState build() {
    final current = ref.watch(playerStateProvider.select((s) => s.currentSong));
    final isOffline = ref.watch(isOfflineProvider);
    final autoplay = ref.watch(
      settingsProvider.select((s) => s.autoPlayUpNext),
    );

    ref.onDispose(() {
      _requestSeq++;
    });

    if (current == null || isOffline || !autoplay) {
      return const WatchQueueTunerState();
    }

    final track = QueueTrack.fromMediaItem(current);
    if (track.isEpisode || track.videoId.isEmpty) {
      return const WatchQueueTunerState();
    }

    final cached = _tunerChipsCache[track.videoId];
    if (cached != null) {
      return WatchQueueTunerState(videoId: track.videoId, chips: cached);
    }

    final seq = ++_requestSeq;
    Future.microtask(() => _loadChips(track.videoId, seq));
    return WatchQueueTunerState(videoId: track.videoId, isLoading: true);
  }

  Future<void> _loadChips(String videoId, int seq) async {
    try {
      final result = await ref
          .read(startRadioUseCaseProvider)
          .fetchTunedUpNext(videoId: videoId);
      if (seq != _requestSeq || !ref.mounted) return;
      _cacheChips(videoId, result.chips);
      state = WatchQueueTunerState(videoId: videoId, chips: result.chips);
    } catch (e) {
      debugPrint('Failed to load watch queue chips: $e');
      if (seq == _requestSeq && ref.mounted) {
        state = WatchQueueTunerState(videoId: videoId);
      }
    }
  }

  Future<bool> selectChip(WatchQueueChip chip) async {
    final videoId = state.videoId;
    if (videoId == null ||
        videoId.isEmpty ||
        ref.read(isOfflineProvider) ||
        !ref.read(settingsProvider).autoPlayUpNext) {
      return false;
    }

    final key = watchQueueChipKey(chip);
    if (chip.isSelected && !state.isApplying) {
      return true;
    }

    final seq = ++_requestSeq;
    state = state.copyWith(applyingChipKey: key);

    try {
      final tuned = await ref
          .read(startRadioUseCaseProvider)
          .fetchTunedUpNext(
            videoId: videoId,
            playlistId: chip.playlistId,
            params: chip.params,
          );
      if (seq != _requestSeq || !ref.mounted) return false;

      if (tuned.pendingItems.isNotEmpty) {
        await ref
            .read(playerStateProvider.notifier)
            .replaceUpNext(tuned.pendingItems);
      }
      if (seq != _requestSeq || !ref.mounted) return false;

      final updatedChips = tuned.chips.isNotEmpty
          ? tuned.chips
          : [
              for (final c in state.chips)
                WatchQueueChip(
                  title: c.title,
                  playlistId: c.playlistId,
                  params: c.params,
                  uniqueId: c.uniqueId,
                  isSelected: watchQueueChipKey(c) == key,
                ),
            ];

      _cacheChips(videoId, updatedChips);
      state = state.copyWith(chips: updatedChips, clearApplying: true);
      return true;
    } catch (e) {
      debugPrint('Failed to tune watch queue: $e');
      if (seq == _requestSeq && ref.mounted) {
        state = state.copyWith(clearApplying: true);
      }
      return false;
    }
  }
}

final watchQueueTunerProvider =
    NotifierProvider.autoDispose<WatchQueueTunerNotifier, WatchQueueTunerState>(
      WatchQueueTunerNotifier.new,
    );

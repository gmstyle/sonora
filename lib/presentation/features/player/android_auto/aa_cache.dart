import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/utils/ytm_ids.dart';
import '../../../../domain/repositories/music_repository.dart';
import '../../../providers/settings_provider.dart';

/// Short-lived in-memory cache so Back navigation inside Android Auto's Home,
/// Explore, and YT Music Library tabs does not re-fire multiple Innertube calls.
class AaBrowseCache {
  final MusicRepository _musicRepo;
  final SharedPreferences? _prefs;
  final Duration _ttl;
  final DateTime Function() _now;

  _TimedEntry<BrowseHomeResult>? _home;
  _TimedEntry<ChartsResult>? _charts;
  _TimedEntry<MoodCategoriesResult>? _moods;
  _TimedEntry<NewReleasesResult>? _newReleases;
  final Map<String, _TimedEntry<BrowseHomeResult>> _homeByParams = {};
  final Map<String, _TimedEntry<LibraryPageResult>> _libraryPages = {};
  _TimedEntry<List<VideoDetailed>>? _ytmLikedSongs;
  final Map<String, bool> _ytmArtistSubscribedOverrides = {};
  final Map<String, bool> _ytmCollectionSavedOverrides = {};

  AaBrowseCache({
    required this._musicRepo,
    this._prefs,
    this._ttl = const Duration(minutes: 3),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  String _localeStamp() {
    final gl = _prefs?.getString(kGlKey) ?? 'US';
    final hl = _prefs?.getString(kHlKey) ?? 'en';
    return '$gl|$hl';
  }

  void clear() {
    _home = null;
    _charts = null;
    _moods = null;
    _newReleases = null;
    _homeByParams.clear();
    _libraryPages.clear();
    _ytmLikedSongs = null;
    _ytmArtistSubscribedOverrides.clear();
    _ytmCollectionSavedOverrides.clear();
  }

  void invalidateYtmLibrary({
    Iterable<String>? browseIds,
    bool likedSongs = false,
  }) {
    if (browseIds == null) {
      _libraryPages.clear();
    } else {
      for (final id in browseIds) {
        _libraryPages.remove(id);
      }
    }
    if (likedSongs || browseIds == null) {
      _ytmLikedSongs = null;
    }
  }

  bool? ytmArtistSubscribedOverride(String channelId) =>
      _ytmArtistSubscribedOverrides[normalizeYtmChannelId(channelId)];

  void setYtmArtistSubscribedOverride(String channelId, bool subscribed) {
    final cleanId = normalizeYtmChannelId(channelId);
    if (cleanId.isEmpty) return;
    _ytmArtistSubscribedOverrides[cleanId] = subscribed;
  }

  bool? ytmCollectionSavedOverride(String collectionId) =>
      _ytmCollectionSavedOverrides[normalizeYtmPlaylistId(collectionId)];

  void setYtmCollectionSavedOverride(String collectionId, bool saved) {
    final cleanId = normalizeYtmPlaylistId(collectionId);
    if (cleanId.isEmpty) return;
    _ytmCollectionSavedOverrides[cleanId] = saved;
  }

  bool _isFresh<T>(_TimedEntry<T>? entry, String stamp) {
    if (entry == null) return false;
    if (entry.stamp != stamp) return false;
    return _now().difference(entry.storedAt) < _ttl;
  }

  Future<BrowseHomeResult> getHome({String? params}) async {
    final stamp = _localeStamp();
    if (params != null && params.isNotEmpty) {
      final cached = _homeByParams[params];
      if (_isFresh(cached, stamp)) return cached!.value;
      final value = await _musicRepo.getHome(params: params);
      _homeByParams[params] = _TimedEntry(value, _now(), stamp);
      return value;
    }
    if (_isFresh(_home, stamp)) return _home!.value;
    final value = await _musicRepo.getHome();
    _home = _TimedEntry(value, _now(), stamp);
    return value;
  }

  Future<ChartsResult> getCharts() async {
    final stamp = _localeStamp();
    if (_isFresh(_charts, stamp)) return _charts!.value;
    final value = await _musicRepo.getCharts();
    _charts = _TimedEntry(value, _now(), stamp);
    return value;
  }

  Future<MoodCategoriesResult> getMoodCategories() async {
    final stamp = _localeStamp();
    if (_isFresh(_moods, stamp)) return _moods!.value;
    final value = await _musicRepo.getMoodCategories();
    _moods = _TimedEntry(value, _now(), stamp);
    return value;
  }

  Future<NewReleasesResult> getNewReleases() async {
    final stamp = _localeStamp();
    if (_isFresh(_newReleases, stamp)) return _newReleases!.value;
    final value = await _musicRepo.getNewReleases();
    _newReleases = _TimedEntry(value, _now(), stamp);
    return value;
  }

  Future<LibraryPageResult> getLibraryPage(String browseId) async {
    final stamp = _localeStamp();
    final cached = _libraryPages[browseId];
    if (_isFresh(cached, stamp)) return cached!.value;
    final value = await _musicRepo.getLibraryPage(browseId: browseId);
    _libraryPages[browseId] = _TimedEntry(value, _now(), stamp);
    return value;
  }

  Future<List<VideoDetailed>> getYtmLikedSongs({int limit = 100}) async {
    final stamp = _localeStamp();
    if (_isFresh(_ytmLikedSongs, stamp)) return _ytmLikedSongs!.value;
    List<VideoDetailed> tracks;
    try {
      final playlist = await _musicRepo.getPlaylist('LM', limit: limit);
      tracks = playlist.tracks.isNotEmpty
          ? playlist.tracks
          : await _musicRepo.getPlaylistVideos('LM');
    } catch (_) {
      tracks = await _musicRepo.getPlaylistVideos('LM');
    }
    final capped = tracks.take(limit).toList(growable: false);
    _ytmLikedSongs = _TimedEntry(capped, _now(), stamp);
    return capped;
  }

  Future<bool> isYtmPodcastSaved(String browseId) async {
    final override = ytmCollectionSavedOverride(browseId);
    if (override != null) return override;
    final cleanId = normalizeYtmPlaylistId(browseId);
    if (cleanId.isEmpty) return false;
    try {
      final page = await getLibraryPage(feMusicLibraryPodcasts);
      return page.items.whereType<PodcastDetailed>().any(
        (p) => normalizeYtmPlaylistId(p.browseId) == cleanId,
      );
    } catch (_) {
      return false;
    }
  }
}

class _TimedEntry<T> {
  final T value;
  final DateTime storedAt;
  final String stamp;

  const _TimedEntry(this.value, this.storedAt, this.stamp);
}

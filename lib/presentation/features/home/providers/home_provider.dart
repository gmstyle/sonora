import 'dart:math';

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sonora/domain/models/library_models.dart';
import 'package:sonora/domain/usecases/home/get_discover_suggestions_use_case.dart';
import 'package:sonora/domain/usecases/home/get_new_releases_use_case.dart';
import 'package:sonora/domain/usecases/home/get_similar_artists_suggestions_use_case.dart';
import 'package:sonora/presentation/features/library/providers/library_provider.dart';
import 'package:sonora/presentation/providers/library_repository_provider.dart';
import 'package:sonora/presentation/providers/music_repository_provider.dart';

import '../../../providers/youtube_account_provider.dart';

const _kHomeSectionMaxItems = 12;

/// True when the Innertube home feed already includes a New Releases shelf.
bool hasNewReleasesSection(
  List<HomeSection> sections, {
  String? localizedTitle,
}) {
  final expected = localizedTitle?.trim().toLowerCase();
  for (final section in sections) {
    if (section.contents.isEmpty) continue;
    final browseId = section.browseId;
    if (browseId == feMusicNewReleases ||
        browseId == 'FEmusic_new_releases_albums') {
      return true;
    }
    final title = section.title.trim().toLowerCase();
    if (title == 'new releases' ||
        title == 'nuove uscite' ||
        (expected != null && expected.isNotEmpty && title == expected)) {
      return true;
    }
  }
  return false;
}

class HomeSelectedChipParamsNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void update(String? value) => state = value;
}

final homeSelectedChipParamsProvider =
    NotifierProvider<HomeSelectedChipParamsNotifier, String?>(
      HomeSelectedChipParamsNotifier.new,
    );

/// Unfiltered YT Music home feed — discover hero, chips list, ambient background.
final homeBaseResultProvider = FutureProvider<BrowseHomeResult>((ref) async {
  ref.watch(youtubeAccountProvider.select((a) => a.sessionGeneration));
  final repo = ref.watch(musicRepositoryProvider);
  return repo.getHome();
});

final homeBaseSectionsProvider = FutureProvider<List<HomeSection>>((ref) async {
  final result = await ref.watch(homeBaseResultProvider.future);
  return result.sections;
});

/// Shelves under the pinned home chips.
///
/// No chip: the base feed after the discover hero (`sections.sublist(1)`).
/// A chip: `getHome(params:)` for that mood, which replaces the home body.
final homeEditorialSectionsProvider = FutureProvider<List<HomeSection>>((
  ref,
) async {
  final params = ref.watch(homeSelectedChipParamsProvider);
  if (params == null) {
    final sections = await ref.watch(homeBaseSectionsProvider.future);
    return sections.length > 1 ? sections.sublist(1) : <HomeSection>[];
  }
  ref.watch(youtubeAccountProvider.select((a) => a.sessionGeneration));
  final repo = ref.watch(musicRepositoryProvider);
  final result = await repo.getHome(params: params);
  return result.sections;
});

final recentHistoryProvider = StreamProvider<List<HistoryModel>>((ref) {
  final repo = ref.watch(libraryRepositoryProvider);
  return repo.watchRecentHistory(limit: 10);
});

final homeCombinedPlaylistsProvider = FutureProvider<List<dynamic>>((ref) {
  final repo = ref.watch(libraryRepositoryProvider);
  return repo.getAllPlaylists().then((local) async {
    final liked = await repo.getAllLikedPlaylists();
    return [...local, ...liked];
  });
});

final homeRandomPlaylistsProvider = FutureProvider<List<dynamic>>((ref) async {
  final all = await ref.watch(homeCombinedPlaylistsProvider.future);
  final shuffled = List<dynamic>.from(all)..shuffle(Random());
  return shuffled.take(_kHomeSectionMaxItems).toList();
});

final homeRandomArtistsProvider = FutureProvider<List<FollowedArtistModel>>((
  ref,
) async {
  final repo = ref.watch(libraryRepositoryProvider);
  final all = await repo.getAllFollowedArtists();
  final shuffled = List<FollowedArtistModel>.from(all)..shuffle(Random());
  return shuffled.take(_kHomeSectionMaxItems).toList();
});

final homeRandomAlbumsProvider = FutureProvider<List<LikedAlbumModel>>((
  ref,
) async {
  final all = await ref.watch(likedAlbumsProvider.future);
  final shuffled = List<LikedAlbumModel>.from(all)..shuffle(Random());
  return shuffled.take(_kHomeSectionMaxItems).toList();
});

final getNewReleasesUseCaseProvider = Provider<GetNewReleasesUseCase>((ref) {
  return GetNewReleasesUseCase(ref.watch(musicRepositoryProvider));
});

final homeNewReleasesProvider = FutureProvider<List<AlbumDetailed>>((ref) {
  final useCase = ref.watch(getNewReleasesUseCaseProvider);
  return useCase.execute();
});

/// First [_kHomeSectionMaxItems] albums from the YT Music New Releases feed
/// (editorial order, not shuffled).
final homeRandomNewReleasesProvider = FutureProvider<List<AlbumDetailed>>((
  ref,
) async {
  final all = await ref.watch(homeNewReleasesProvider.future);
  return all.take(_kHomeSectionMaxItems).toList();
});

final getDiscoverSuggestionsUseCaseProvider =
    Provider<GetDiscoverSuggestionsUseCase>((ref) {
      return GetDiscoverSuggestionsUseCase(
        ref.watch(musicRepositoryProvider),
        ref.watch(libraryRepositoryProvider),
      );
    });

final homeDiscoverProvider = FutureProvider<List<UpNextsDetails>>((ref) {
  final useCase = ref.watch(getDiscoverSuggestionsUseCaseProvider);
  return useCase.execute();
});

final getSimilarArtistsSuggestionsUseCaseProvider =
    Provider<GetSimilarArtistsSuggestionsUseCase>((ref) {
      return GetSimilarArtistsSuggestionsUseCase(
        ref.watch(musicRepositoryProvider),
        ref.watch(libraryRepositoryProvider),
      );
    });

final homeSimilarArtistsProvider = FutureProvider<List<ArtistDetailed>>((ref) {
  final useCase = ref.watch(getSimilarArtistsSuggestionsUseCaseProvider);
  return useCase.execute();
});

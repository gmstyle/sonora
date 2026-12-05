import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/usecases/playlist/get_playlist_suggestions_use_case.dart';
import 'library_repository_provider.dart';
import 'music_repository_provider.dart';

final getPlaylistSuggestionsUseCaseProvider =
    Provider<GetPlaylistSuggestionsUseCase>((ref) {
      return GetPlaylistSuggestionsUseCase(
        ref.watch(musicRepositoryProvider),
        ref.watch(libraryRepositoryProvider),
      );
    });

import 'package:dart_ytmusic_api/dart_ytmusic_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'music_repository_provider.dart';

final songCreditsProvider = FutureProvider.family<SongCredits?, String>((
  ref,
  videoId,
) {
  final repo = ref.watch(musicRepositoryProvider);
  return repo.getSongCredits(videoId);
});

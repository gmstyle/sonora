import 'package:drift/drift.dart';

/// Individual listening events used for annual Sonora Wrapped aggregation.
///
/// New plays are inserted with `playCount = 1`. Legacy rows migrated from
/// `history` (schema v27 -> v28) or imported from pre-v28 backups are stored
/// as a single seeded row preserving their cumulative `playCount` at the
/// recorded `playedAt` timestamp.
@TableIndex(name: 'idx_play_events_played_at', columns: {#playedAt})
@TableIndex(name: 'idx_play_events_video_id', columns: {#videoId})
class PlayEvents extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get videoId => text()();
  TextColumn get title => text()();
  TextColumn get artist => text()();
  TextColumn get thumbnailUrl => text().nullable()();
  DateTimeColumn get playedAt => dateTime()();
  IntColumn get playCount => integer().withDefault(const Constant(1))();
  BoolColumn get isVideo => boolean().withDefault(const Constant(false))();
  IntColumn get duration => integer().nullable()();
  BoolColumn get isExplicit => boolean().withDefault(const Constant(false))();

  /// `song` | `video` | `episode`
  TextColumn get contentType => text().withDefault(const Constant('song'))();
  TextColumn get podcastBrowseId => text().nullable()();
}

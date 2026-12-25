// Pure Dart time-period model for listening statistics filtering.

/// Time window kinds available on the Statistics dashboard.
enum StatsPeriodKind { last7Days, last30Days, thisYear, allTime, year }

/// Selected listening-statistics time window.
class StatsPeriod {
  const StatsPeriod.last7Days() : kind = StatsPeriodKind.last7Days, year = null;

  const StatsPeriod.last30Days()
    : kind = StatsPeriodKind.last30Days,
      year = null;

  const StatsPeriod.thisYear() : kind = StatsPeriodKind.thisYear, year = null;

  const StatsPeriod.allTime() : kind = StatsPeriodKind.allTime, year = null;

  const StatsPeriod.year(int this.year) : kind = StatsPeriodKind.year;

  final StatsPeriodKind kind;
  final int? year;

  /// Half-open local DateTime bounds `[start, end)` relative to [now],
  /// or `null` for [StatsPeriodKind.allTime].
  ({DateTime start, DateTime end})? boundsFor(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    return switch (kind) {
      StatsPeriodKind.last7Days => (
        start: today.subtract(const Duration(days: 6)),
        end: today.add(const Duration(days: 1)),
      ),
      StatsPeriodKind.last30Days => (
        start: today.subtract(const Duration(days: 29)),
        end: today.add(const Duration(days: 1)),
      ),
      StatsPeriodKind.thisYear => (
        start: DateTime(now.year, 1, 1),
        end: DateTime(now.year + 1, 1, 1),
      ),
      StatsPeriodKind.year => (
        start: DateTime(year!, 1, 1),
        end: DateTime(year! + 1, 1, 1),
      ),
      StatsPeriodKind.allTime => null,
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StatsPeriod &&
          runtimeType == other.runtimeType &&
          kind == other.kind &&
          year == other.year;

  @override
  int get hashCode => Object.hash(kind, year);

  @override
  String toString() => kind == StatsPeriodKind.year
      ? 'StatsPeriod.year($year)'
      : 'StatsPeriod.$kind';
}

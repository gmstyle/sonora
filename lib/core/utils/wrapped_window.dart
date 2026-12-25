// Pure Dart seasonal window helpers for annual Sonora Wrapped.

/// Returns the Wrapped calendar year active at [now], or `null` outside the
/// end-of-year season (`Dec 1 – Jan 7`).
///
/// - During December, returns `now.year`.
/// - During January 1–7, returns `now.year - 1`.
/// - Otherwise returns `null`.
int? activeWrappedYear(DateTime now) {
  if (now.month == DateTime.december) return now.year;
  if (now.month == DateTime.january && now.day <= 7) return now.year - 1;
  return null;
}

/// Whether [now] falls inside the seasonal Wrapped availability window.
bool isWrappedSeason(DateTime now) => activeWrappedYear(now) != null;

/// Half-open local DateTime bounds `[start, end)` for calendar [year].
({DateTime start, DateTime end}) wrappedYearBounds(int year) =>
    (start: DateTime(year, 1, 1), end: DateTime(year + 1, 1, 1));

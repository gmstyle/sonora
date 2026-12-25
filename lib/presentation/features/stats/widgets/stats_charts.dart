import 'dart:math';

import 'package:intl/intl.dart' as intl;
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/sonora_pulse_tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../providers/stats_provider.dart';

/// 24-hour listening distribution bar chart.
class StatsHourlyChart extends StatelessWidget {
  const StatsHourlyChart({super.key, required this.hourlyData});

  final List<int> hourlyData;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final bins = hourlyData.length == 24 ? hourlyData : List<int>.filled(24, 0);
    final maxVal = max(1, bins.reduce(max));

    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SonoraPulseTokens.radiusMedia),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.statsHourlyDistribution,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 100,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(24, (index) {
                  final val = bins[index];
                  final heightFactor = val / maxVal;

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Tooltip(
                        message: '$index:00 - $val ${l10n.plays}',
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Expanded(
                              child: FractionallySizedBox(
                                heightFactor: heightFactor,
                                alignment: Alignment.bottomCenter,
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        theme.colorScheme.primary,
                                        theme.colorScheme.primary.withValues(
                                          alpha: 0.5,
                                        ),
                                      ],
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                    ),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('00:00', style: theme.textTheme.bodySmall),
                Text('06:00', style: theme.textTheme.bodySmall),
                Text('12:00', style: theme.textTheme.bodySmall),
                Text('18:00', style: theme.textTheme.bodySmall),
                Text('23:00', style: theme.textTheme.bodySmall),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 7-day listening distribution bar chart using localized weekday labels.
class StatsWeeklyChart extends StatelessWidget {
  const StatsWeeklyChart({super.key, required this.weeklyData});

  final List<int> weeklyData;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final bins = weeklyData.length == 7 ? weeklyData : List<int>.filled(7, 0);
    final maxVal = max(1, bins.reduce(max));
    final dayFormat = intl.DateFormat.E(l10n.localeName);
    // 2024-01-01 is a Monday, matching indices 0..6 (Mon..Sun).
    final weekdays = List<String>.generate(
      7,
      (i) => dayFormat.format(DateTime(2024, 1, 1 + i)),
    );

    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SonoraPulseTokens.radiusMedia),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.statsWeeklyDistribution,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 100,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(7, (index) {
                  final val = bins[index];
                  final heightFactor = val / maxVal;

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Tooltip(
                        message: '${weekdays[index]} - $val ${l10n.plays}',
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Expanded(
                              child: FractionallySizedBox(
                                heightFactor: heightFactor,
                                alignment: Alignment.bottomCenter,
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        theme.colorScheme.secondary,
                                        theme.colorScheme.secondary.withValues(
                                          alpha: 0.5,
                                        ),
                                      ],
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                    ),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              weekdays[index],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Daily or monthly activity trend bar chart backed by `play_events`.
class StatsActivityTrendChart extends StatelessWidget {
  const StatsActivityTrendChart({
    super.key,
    required this.buckets,
    required this.granularity,
  });

  final List<ActivityBucket> buckets;
  final ActivityBucketGranularity granularity;

  @override
  Widget build(BuildContext context) {
    if (buckets.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final isDaily = granularity == ActivityBucketGranularity.daily;
    final maxVal = max(1, buckets.map((b) => b.plays).reduce(max));
    final tooltipFormat = isDaily
        ? intl.DateFormat.MMMd(l10n.localeName)
        : intl.DateFormat.yMMM(l10n.localeName);
    final axisFormat = isDaily
        ? intl.DateFormat.MMMd(l10n.localeName)
        : intl.DateFormat.MMM(l10n.localeName);

    final showEveryLabel = buckets.length <= 12;

    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SonoraPulseTokens.radiusMedia),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isDaily ? l10n.statsActivityDaily : l10n.statsActivityMonthly,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 100,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(buckets.length, (index) {
                  final bucket = buckets[index];
                  final heightFactor = bucket.plays / maxVal;
                  final dateLabel = tooltipFormat.format(bucket.date);
                  final tooltipMsg =
                      '$dateLabel - ${bucket.plays} ${l10n.plays} (${bucket.minutes} ${l10n.minutesLabel})';

                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: buckets.length > 20 ? 1.5 : 3,
                      ),
                      child: Tooltip(
                        message: tooltipMsg,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Expanded(
                              child: FractionallySizedBox(
                                heightFactor: heightFactor,
                                alignment: Alignment.bottomCenter,
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        theme.colorScheme.tertiary,
                                        theme.colorScheme.tertiary.withValues(
                                          alpha: 0.45,
                                        ),
                                      ],
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                    ),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 8),
            if (showEveryLabel)
              Row(
                children: [
                  for (final bucket in buckets)
                    Expanded(
                      child: Text(
                        axisFormat.format(bucket.date),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.clip,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 10,
                        ),
                      ),
                    ),
                ],
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    axisFormat.format(buckets.first.date),
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    axisFormat.format(buckets[buckets.length ~/ 2].date),
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    axisFormat.format(buckets.last.date),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

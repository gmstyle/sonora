import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/layout_breakpoints.dart';
import '../../../core/utils/stats_period.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/connectivity_provider.dart';
import '../../providers/player_provider.dart';
import '../../providers/stats_provider.dart';
import '../../shared/widgets/empty_state_widget.dart';
import '../../shared/widgets/mobile_shared_top_bar.dart';
import '../library/providers/wrapped_narrative_provider.dart';
import '../library/widgets/open_wrapped.dart';
import '../library/widgets/sonora_wrapped_banner.dart';
import 'widgets/stats_charts.dart';
import 'widgets/stats_ranking_cards.dart';
import 'widgets/stats_summary_cards.dart';

/// Top-level adaptive listening statistics screen (mobile, tablet, wide).
class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final statsState = ref.watch(statsProvider);
    final selectedPeriod = ref.watch(statsPeriodProvider);
    final availableYearsAsync = ref.watch(statsAvailableYearsProvider);
    final now = ref.watch(wrappedClockProvider)();
    final isOffline = ref.watch(isOfflineProvider);
    final size = MediaQuery.sizeOf(context);
    final isCompact = isCompactShell(size);
    final isWide = isWideShell(size);
    final useSharedBar =
        isCompact && MobileTopBarScope.hasSharedTopBar(context);

    final horizontalPadding = isWide
        ? kWideContentPadding
        : isCompact
        ? kCompactContentPadding
        : kTabletContentPadding;

    final availableYears = availableYearsAsync.asData?.value ?? const <int>[];
    final pastYears = [
      for (final y in availableYears)
        if (y < now.year) y,
    ];

    final effectivePeriod =
        selectedPeriod.kind == StatsPeriodKind.year &&
            !pastYears.contains(selectedPeriod.year)
        ? const StatsPeriod.allTime()
        : selectedPeriod;

    final periodBar = _StatsPeriodBar(
      selected: effectivePeriod,
      pastYears: pastYears,
      onSelected: (period) =>
          ref.read(statsPeriodProvider.notifier).select(period),
    );

    Widget buildBody() {
      if (statsState.isLoading) {
        return const Center(child: CircularProgressIndicator());
      }

      final isEmptyStats =
          statsState.topSongs.isEmpty &&
          statsState.topEpisodes.isEmpty &&
          statsState.topPodcasts.isEmpty;

      final wrappedState = ref.watch(wrappedStatsProvider);
      final wrappedBanner =
          !wrappedState.isLoading &&
              wrappedState.isWrappedAvailable &&
              wrappedState.wrappedYear != null
          ? SonoraWrappedBanner(
              year: wrappedState.wrappedYear,
              onOpen: () => openSonoraWrapped(context, ref),
            )
          : null;

      if (isEmptyStats) {
        final hasAnyData = availableYears.isNotEmpty || wrappedBanner != null;
        if (!hasAnyData) {
          return Column(
            children: [
              if (useSharedBar) const MobileTopBarInset(),
              Expanded(
                child: EmptyStateWidget(
                  icon: LucideIcons.barChart2,
                  title: l10n.stats,
                  body: l10n.insufficientData,
                ),
              ),
            ],
          );
        }

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            useSharedBar ? 0 : (isCompact ? 16 : 24),
            horizontalPadding,
            24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (useSharedBar) ...[
                const MobileTopBarInset(),
                const SizedBox(height: 8),
              ],
              if (!isCompact) ...[
                Text(
                  l10n.stats,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
              ],
              periodBar,
              const SizedBox(height: 16),
              if (wrappedBanner != null) ...[
                wrappedBanner,
                const SizedBox(height: 16),
              ],
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 48),
                child: EmptyStateWidget(
                  icon: LucideIcons.calendarX,
                  title: l10n.statsNoDataForPeriod,
                  body: l10n.statsNoDataForPeriodHint,
                ),
              ),
            ],
          ),
        );
      }

      final narrativeState = ref.watch(wrappedNarrativeProvider);
      final narrative = narrativeState.narrative;
      final aiInsightCard =
          wrappedState.isWrappedAvailable &&
              narrative?.fromAi == true &&
              narrativeState.facts?.year == wrappedState.wrappedYear
          ? StatsAiInsightCard(
              title: narrative!.title,
              hook: narrative.hook,
              year: wrappedState.wrappedYear,
            )
          : null;
      final listeningTimeCard = StatsListeningTimeCard(
        totalDurationMinutes: statsState.totalDurationMinutes,
        totalPlays: statsState.totalPlays,
        uniqueTracksCount: statsState.uniqueTracksCount,
        uniqueArtistsCount: statsState.uniqueArtistsCount,
        activeDaysCount: statsState.activeDaysCount,
      );
      final topArtistsCard = statsState.topArtists.isNotEmpty
          ? StatsTopArtistsCard(artists: statsState.topArtists)
          : null;
      final topSongsCard = statsState.topSongs.isNotEmpty
          ? StatsTopSongsCard(
              songs: statsState.topSongs,
              onSongTap: isOffline
                  ? null
                  : (song) => ref
                        .read(playerStateProvider.notifier)
                        .playVideoId(
                          song.videoId,
                          isVideo: song.isVideo,
                          isExplicit: song.isExplicit,
                        ),
            )
          : null;
      final topPodcastsCard = statsState.topPodcasts.isNotEmpty
          ? StatsTopPodcastsCard(podcasts: statsState.topPodcasts)
          : null;
      final topEpisodesCard = statsState.topEpisodes.isNotEmpty
          ? StatsTopEpisodesCard(episodes: statsState.topEpisodes)
          : null;
      final trendChart = statsState.activityTrend.isNotEmpty
          ? StatsActivityTrendChart(
              buckets: statsState.activityTrend,
              granularity: statsState.activityGranularity,
            )
          : null;
      final hourlyChart = StatsHourlyChart(
        hourlyData: statsState.hourlyDistribution,
      );
      final weeklyChart = StatsWeeklyChart(
        weeklyData: statsState.weeklyDistribution,
      );
      final podcastTimeLabel = statsState.podcastDurationMinutes > 0
          ? Text(
              '${l10n.podcastListeningTime}: ${statsState.podcastDurationMinutes} ${l10n.minutesLabel}',
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          : null;

      final List<Widget> sections;
      if (isWide) {
        sections = _buildWideBento(
          wrappedBanner: wrappedBanner,
          aiInsightCard: aiInsightCard,
          listeningTimeCard: listeningTimeCard,
          topArtistsCard: topArtistsCard,
          topSongsCard: topSongsCard,
          topPodcastsCard: topPodcastsCard,
          topEpisodesCard: topEpisodesCard,
          podcastTimeLabel: podcastTimeLabel,
          trendChart: trendChart,
          hourlyChart: hourlyChart,
          weeklyChart: weeklyChart,
        );
      } else if (!isCompact) {
        sections = _buildTabletGrid(
          wrappedBanner: wrappedBanner,
          aiInsightCard: aiInsightCard,
          listeningTimeCard: listeningTimeCard,
          topArtistsCard: topArtistsCard,
          topSongsCard: topSongsCard,
          topPodcastsCard: topPodcastsCard,
          topEpisodesCard: topEpisodesCard,
          podcastTimeLabel: podcastTimeLabel,
          trendChart: trendChart,
          hourlyChart: hourlyChart,
          weeklyChart: weeklyChart,
        );
      } else {
        sections = _buildCompactColumn(
          wrappedBanner: wrappedBanner,
          aiInsightCard: aiInsightCard,
          listeningTimeCard: listeningTimeCard,
          topArtistsCard: topArtistsCard,
          topSongsCard: topSongsCard,
          topPodcastsCard: topPodcastsCard,
          topEpisodesCard: topEpisodesCard,
          podcastTimeLabel: podcastTimeLabel,
          trendChart: trendChart,
          hourlyChart: hourlyChart,
          weeklyChart: weeklyChart,
        );
      }

      return SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          useSharedBar ? 0 : (isCompact ? 16 : 24),
          horizontalPadding,
          24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (useSharedBar) ...[
              const MobileTopBarInset(),
              const SizedBox(height: 8),
            ],
            if (!isCompact) ...[
              Text(
                l10n.stats,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
            ],
            periodBar,
            const SizedBox(height: 16),
            ...sections,
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: isCompact && !useSharedBar
          ? AppBar(
              title: Text(
                l10n.stats,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              centerTitle: false,
            )
          : null,
      body: buildBody(),
    );
  }

  List<Widget> _buildCompactColumn({
    required Widget? wrappedBanner,
    required Widget? aiInsightCard,
    required Widget listeningTimeCard,
    required Widget? topArtistsCard,
    required Widget? topSongsCard,
    required Widget? topPodcastsCard,
    required Widget? topEpisodesCard,
    required Widget? podcastTimeLabel,
    required Widget? trendChart,
    required Widget hourlyChart,
    required Widget weeklyChart,
  }) {
    return [
      if (wrappedBanner != null) ...[wrappedBanner, const SizedBox(height: 16)],
      if (aiInsightCard != null) ...[aiInsightCard, const SizedBox(height: 16)],
      listeningTimeCard,
      const SizedBox(height: 16),
      if (topArtistsCard != null) ...[
        topArtistsCard,
        const SizedBox(height: 16),
      ],
      if (topSongsCard != null) ...[topSongsCard, const SizedBox(height: 16)],
      if (topPodcastsCard != null) ...[
        topPodcastsCard,
        const SizedBox(height: 16),
      ],
      if (topEpisodesCard != null) ...[
        topEpisodesCard,
        const SizedBox(height: 16),
      ],
      if (podcastTimeLabel != null) ...[
        podcastTimeLabel,
        const SizedBox(height: 16),
      ],
      if (trendChart != null) ...[trendChart, const SizedBox(height: 16)],
      hourlyChart,
      const SizedBox(height: 16),
      weeklyChart,
    ];
  }

  List<Widget> _buildTabletGrid({
    required Widget? wrappedBanner,
    required Widget? aiInsightCard,
    required Widget listeningTimeCard,
    required Widget? topArtistsCard,
    required Widget? topSongsCard,
    required Widget? topPodcastsCard,
    required Widget? topEpisodesCard,
    required Widget? podcastTimeLabel,
    required Widget? trendChart,
    required Widget hourlyChart,
    required Widget weeklyChart,
  }) {
    return [
      if (wrappedBanner != null) ...[wrappedBanner, const SizedBox(height: 16)],
      _pairRow(listeningTimeCard, aiInsightCard, gap: 16),
      const SizedBox(height: 16),
      if (topArtistsCard != null || topSongsCard != null) ...[
        _pairRow(topArtistsCard, topSongsCard, gap: 16),
        const SizedBox(height: 16),
      ],
      if (topPodcastsCard != null || topEpisodesCard != null) ...[
        _pairRow(topPodcastsCard, topEpisodesCard, gap: 16),
        if (podcastTimeLabel != null) ...[
          const SizedBox(height: 12),
          podcastTimeLabel,
        ],
        const SizedBox(height: 16),
      ],
      if (trendChart != null) ...[trendChart, const SizedBox(height: 16)],
      _pairRow(hourlyChart, weeklyChart, gap: 16),
    ];
  }

  List<Widget> _buildWideBento({
    required Widget? wrappedBanner,
    required Widget? aiInsightCard,
    required Widget listeningTimeCard,
    required Widget? topArtistsCard,
    required Widget? topSongsCard,
    required Widget? topPodcastsCard,
    required Widget? topEpisodesCard,
    required Widget? podcastTimeLabel,
    required Widget? trendChart,
    required Widget hourlyChart,
    required Widget weeklyChart,
  }) {
    final leftTop = <Widget>[
      if (wrappedBanner != null) ...[wrappedBanner, const SizedBox(height: 20)],
      listeningTimeCard,
    ];
    final rightTop = <Widget>[
      if (aiInsightCard != null) ...[
        aiInsightCard,
        if (topArtistsCard != null) const SizedBox(height: 20),
      ],
      ?topArtistsCard,
    ];

    return [
      if (rightTop.isNotEmpty)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 7,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: leftTop,
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: rightTop,
              ),
            ),
          ],
        )
      else
        ...leftTop,
      const SizedBox(height: 20),
      if (topSongsCard != null) ...[topSongsCard, const SizedBox(height: 20)],
      if (topPodcastsCard != null || topEpisodesCard != null) ...[
        _pairRow(topPodcastsCard, topEpisodesCard, gap: 20),
        if (podcastTimeLabel != null) ...[
          const SizedBox(height: 12),
          podcastTimeLabel,
        ],
        const SizedBox(height: 20),
      ],
      if (trendChart != null) ...[trendChart, const SizedBox(height: 20)],
      _pairRow(hourlyChart, weeklyChart, gap: 20),
    ];
  }

  Widget _pairRow(Widget? left, Widget? right, {required double gap}) {
    if (left != null && right != null) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: left),
          SizedBox(width: gap),
          Expanded(child: right),
        ],
      );
    }
    return left ?? right ?? const SizedBox.shrink();
  }
}

class _StatsPeriodBar extends StatelessWidget {
  const _StatsPeriodBar({
    required this.selected,
    required this.pastYears,
    required this.onSelected,
  });

  final StatsPeriod selected;
  final List<int> pastYears;
  final ValueChanged<StatsPeriod> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final items = <(StatsPeriod, String)>[
      (const StatsPeriod.last7Days(), l10n.statsPeriod7Days),
      (const StatsPeriod.last30Days(), l10n.statsPeriod30Days),
      (const StatsPeriod.thisYear(), l10n.statsPeriodThisYear),
      (const StatsPeriod.allTime(), l10n.statsPeriodAllTime),
      for (final y in pastYears) (StatsPeriod.year(y), '$y'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            ChoiceChip(
              label: Text(items[i].$2),
              selected: selected == items[i].$1,
              onSelected: (_) => onSelected(items[i].$1),
              shape: const StadiumBorder(),
            ),
          ],
        ],
      ),
    );
  }
}

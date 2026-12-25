import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/utils/layout_breakpoints.dart';
import '../../../../domain/models/wrapped_narrative.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../providers/stats_provider.dart';
import '../providers/wrapped_narrative_provider.dart';

class SonoraWrappedView extends ConsumerStatefulWidget {
  final StatsState stats;

  const SonoraWrappedView({super.key, required this.stats});

  static Future<void> show(BuildContext context, StatsState stats) {
    return Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) => SonoraWrappedView(stats: stats),
      ),
    );
  }

  @override
  ConsumerState<SonoraWrappedView> createState() => _SonoraWrappedViewState();
}

class _SonoraWrappedViewState extends ConsumerState<SonoraWrappedView>
    with SingleTickerProviderStateMixin {
  /// Non-null when Cloud Ask produced a grounded narrator pack for this year.
  WrappedNarrative? get _ai {
    final s = ref.watch(wrappedNarrativeProvider);
    final n = s.narrative;
    if (n?.fromAi != true) return null;
    if (widget.stats.wrappedYear != null &&
        s.facts?.year != null &&
        s.facts!.year != widget.stats.wrappedYear) {
      return null;
    }
    return n;
  }

  int _currentSlide = 0;
  double _progress = 0.0;
  Timer? _timer;
  late AnimationController _vinylController;

  /// Slide kinds: 0 intro, 1 time, 2 artist, 3 songs, 4 podcast, 5 episode,
  /// 6 podcast minutes, 7 summary.
  List<int> get _slideKinds {
    final kinds = <int>[0, 1];
    if (widget.stats.topArtists.isNotEmpty) kinds.add(2);
    if (widget.stats.topSongs.isNotEmpty) kinds.add(3);
    if (widget.stats.topPodcasts.isNotEmpty) kinds.add(4);
    if (widget.stats.topEpisodes.isNotEmpty) kinds.add(5);
    if (widget.stats.podcastDurationMinutes > 0) kinds.add(6);
    kinds.add(7);
    return kinds;
  }

  int get _totalSlides => _slideKinds.length;
  int get _currentKind =>
      _currentSlide < _slideKinds.length ? _slideKinds[_currentSlide] : 7;

  @override
  void initState() {
    super.initState();
    _vinylController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 15),
    )..repeat();
    _startSlideTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _vinylController.dispose();
    super.dispose();
  }

  void _startSlideTimer() {
    _timer?.cancel();
    setState(() {
      _progress = 0.0;
    });

    const ticks = 100;
    const duration = Duration(milliseconds: 5000); // 5 seconds per slide
    final tickDuration = duration ~/ ticks;

    _timer = Timer.periodic(tickDuration, (t) {
      if (!mounted) return;
      setState(() {
        _progress += 1.0 / ticks;
      });

      if (_progress >= 1.0) {
        _timer?.cancel();
        _nextSlide();
      }
    });
  }

  void _nextSlide() {
    if (_currentSlide < _totalSlides - 1) {
      setState(() {
        _currentSlide++;
      });
      _startSlideTimer();
    } else {
      // Finished Wrapped
      Navigator.of(context).pop();
    }
  }

  void _prevSlide() {
    if (_currentSlide > 0) {
      setState(() {
        _currentSlide--;
      });
      _startSlideTimer();
    }
  }

  void _handleTapDown(TapDownDetails details) {
    final screenWidth = MediaQuery.of(context).size.width;
    final dx = details.globalPosition.dx;

    if (dx < screenWidth * 0.3) {
      // Tap on left side
      _prevSlide();
    } else {
      // Tap on right side
      _nextSlide();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final size = MediaQuery.sizeOf(context);
    final compact = isCompactShell(size);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): _prevSlide,
        const SingleActivator(LogicalKeyboardKey.arrowRight): _nextSlide,
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(context).pop(),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: _storyBackdropBase(scheme),
          body: compact
              ? _buildCompactStory(context, l10n, scheme)
              : _buildDesktopStory(context, l10n, scheme, size),
        ),
      ),
    );
  }

  Widget _buildCompactStory(
    BuildContext context,
    AppLocalizations l10n,
    ColorScheme scheme,
  ) {
    return GestureDetector(
      onTapDown: _handleTapDown,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(child: _buildBackgroundSurface(scheme)),
          SafeArea(
            child: Column(
              children: [
                _buildStoryHeader(context, l10n),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                    child: Center(
                      child: SingleChildScrollView(
                        child: _buildSlideContent(l10n),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopStory(
    BuildContext context,
    AppLocalizations l10n,
    ColorScheme scheme,
    Size size,
  ) {
    final accent = _slideAccent(scheme);
    final backdropColor = Color.lerp(_storyBackdropBase(scheme), accent, 0.06)!;
    final cardHeight = math.min(size.height * 0.86, 760.0);

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 600),
            color: backdropColor,
          ),
        ),
        SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Visibility(
                    visible: _currentSlide > 0,
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: _DesktopNavButton(
                      icon: LucideIcons.chevronLeft,
                      onPressed: _prevSlide,
                    ),
                  ),
                  const SizedBox(width: 24),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: 460,
                      maxHeight: cardHeight,
                    ),
                    child: GestureDetector(
                      onTapDown: _handleTapDown,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: scheme.outlineVariant.withValues(
                              alpha: 0.35,
                            ),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: scheme.scrim.withValues(alpha: 0.45),
                              blurRadius: 40,
                              offset: const Offset(0, 18),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(28),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Positioned.fill(
                                child: _buildBackgroundSurface(scheme),
                              ),
                              Column(
                                children: [
                                  _buildStoryHeader(context, l10n),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        28,
                                        8,
                                        28,
                                        28,
                                      ),
                                      child: Center(
                                        child: SingleChildScrollView(
                                          child: _buildSlideContent(l10n),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 24),
                  _DesktopNavButton(
                    icon: LucideIcons.chevronRight,
                    onPressed: _nextSlide,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStoryHeader(BuildContext context, AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: List.generate(_totalSlides, (index) {
              double slideProgress = 0.0;
              if (index < _currentSlide) {
                slideProgress = 1.0;
              } else if (index == _currentSlide) {
                slideProgress = _progress;
              }

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3.0),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: slideProgress,
                      backgroundColor: Colors.white.withValues(alpha: 0.25),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Colors.white,
                      ),
                      minHeight: 3.5,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              icon: const Icon(LucideIcons.x, color: Colors.white, size: 20),
              tooltip: l10n.close,
              onPressed: () => Navigator.of(context).pop(),
              style: IconButton.styleFrom(
                backgroundColor: Colors.black.withValues(alpha: 0.28),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _storyBackdropBase(ColorScheme scheme) =>
      scheme.brightness == Brightness.dark
      ? scheme.surfaceContainerLowest
      : scheme.onSurface;

  Color _storyCardBase(ColorScheme scheme) =>
      scheme.brightness == Brightness.dark
      ? scheme.surfaceContainer
      : Color.lerp(scheme.onSurface, scheme.surface, 0.08)!;

  Color _slideAccent(ColorScheme scheme) {
    switch (_currentKind) {
      case 0:
        return scheme.primary;
      case 1:
        return scheme.secondary;
      case 2:
        return scheme.tertiary;
      case 3:
        return scheme.primaryContainer;
      case 4:
      case 5:
      case 6:
        return scheme.secondaryContainer;
      case 7:
      default:
        return scheme.primary;
    }
  }

  Widget _buildBackgroundSurface(ColorScheme scheme) {
    final surfaceColor = Color.lerp(
      _storyCardBase(scheme),
      _slideAccent(scheme),
      0.14,
    )!;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 600),
      color: surfaceColor,
    );
  }

  Widget _buildSlideContent(AppLocalizations l10n) {
    switch (_currentKind) {
      case 0:
        return _buildIntroSlide(l10n);
      case 1:
        return _buildTimeSlide(l10n);
      case 2:
        return _buildTopArtistSlide(l10n);
      case 3:
        return _buildTopSongsSlide(l10n);
      case 4:
        return _buildTopPodcastSlide(l10n);
      case 5:
        return _buildTopEpisodeSlide(l10n);
      case 6:
        return _buildPodcastTimeSlide(l10n);
      case 7:
      default:
        return _buildSummarySlide(l10n);
    }
  }

  Widget _buildIntroSlide(AppLocalizations l10n) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ScaleTransition(
          scale: CurvedAnimation(
            parent: _vinylController,
            curve: const Interval(0.0, 0.1, curve: Curves.easeOut),
          ).drive(Tween<double>(begin: 0.8, end: 1.0)),
          child: RotationTransition(
            turns: _vinylController,
            child: Container(
              width: 220,
              height: 220,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.deepPurple,
                    blurRadius: 36,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Vinyl disc texture representation
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.grey.shade900,
                      border: Border.all(color: Colors.black, width: 4),
                    ),
                  ),
                  ...List.generate(6, (index) {
                    final size = 220.0 - (index * 30);
                    return Container(
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.05),
                          width: 1.5,
                        ),
                      ),
                    );
                  }),
                  // Label in the center
                  Container(
                    width: 70,
                    height: 70,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.deepPurple,
                    ),
                    child: const Center(
                      child: Icon(
                        LucideIcons.partyPopper,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 48),
        Text(
          _ai?.title ??
              (widget.stats.wrappedYear != null
                  ? l10n.wrappedTitleForYear(widget.stats.wrappedYear!)
                  : l10n.wrappedTitle),
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 32,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          widget.stats.wrappedYear != null
              ? l10n.wrappedIntroForYear(widget.stats.wrappedYear!)
              : l10n.wrappedIntro,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 16,
          ),
        ),
        if (_ai != null) ...[
          const SizedBox(height: 16),
          _AiBadge(label: l10n.wrappedInsightAiBadge),
        ],
      ],
    );
  }

  Widget _buildTimeSlide(AppLocalizations l10n) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          LucideIcons.heartHandshake,
          color: Colors.tealAccent,
          size: 64,
        ),
        const SizedBox(height: 32),
        Text(
          _ai?.hook ?? l10n.wrappedTimeSubtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 32),
        TweenAnimationBuilder<double>(
          duration: const Duration(seconds: 2),
          tween: Tween(
            begin: 0.0,
            end: widget.stats.totalDurationMinutes.toDouble(),
          ),
          builder: (context, value, child) {
            return Text(
              value.round().toString(),
              style: const TextStyle(
                color: Colors.tealAccent,
                fontSize: 72,
                fontWeight: FontWeight.bold,
                shadows: [Shadow(color: Colors.teal, blurRadius: 24)],
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Text(
          l10n.minutesLabel.toUpperCase(),
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 14,
            fontWeight: FontWeight.bold,
            letterSpacing: 2.0,
          ),
        ),
      ],
    );
  }

  Widget _buildTopArtistSlide(AppLocalizations l10n) {
    final topArtist = widget.stats.topArtists.first;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          (_ai?.artistLine?.trim().isNotEmpty == true)
              ? _ai!.artistLine!
              : l10n.wrappedTopArtistSubtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 32),
        // Big artist avatar
        Container(
          width: 180,
          height: 180,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: const [
              BoxShadow(color: Colors.pink, blurRadius: 32, spreadRadius: 2),
            ],
            image: topArtist.thumbnailUrl != null
                ? DecorationImage(
                    image: CachedNetworkImageProvider(topArtist.thumbnailUrl!),
                    fit: BoxFit.cover,
                  )
                : null,
          ),
          child: topArtist.thumbnailUrl == null
              ? const Icon(LucideIcons.user, size: 64, color: Colors.white)
              : null,
        ),
        const SizedBox(height: 32),
        Text(
          topArtist.name,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 34,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.pink.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.pink.withValues(alpha: 0.5)),
          ),
          child: Text(
            '${topArtist.playCount} ${l10n.plays}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTopSongsSlide(AppLocalizations l10n) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          (_ai?.songLine?.trim().isNotEmpty == true)
              ? _ai!.songLine!
              : l10n.wrappedTopSongsSubtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 40),
        ...List.generate(widget.stats.topSongs.length, (index) {
          final song = widget.stats.topSongs[index];

          return Container(
            margin: const EdgeInsets.symmetric(vertical: 8.0),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
            ),
            child: Row(
              children: [
                // Number badge
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.indigo.shade700,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '${index + 1}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: song.thumbnailUrl != null
                        ? CachedNetworkImage(
                            imageUrl: song.thumbnailUrl!,
                            fit: BoxFit.cover,
                          )
                        : Container(
                            color: Colors.grey.shade800,
                            child: const Icon(
                              LucideIcons.music,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        song.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.6),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildTopPodcastSlide(AppLocalizations l10n) {
    final podcast = widget.stats.topPodcasts.first;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          l10n.topPodcasts,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 18,
            fontWeight: FontWeight.w600,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 24),
        if (podcast.thumbnailUrl != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.network(
              podcast.thumbnailUrl!,
              width: 180,
              height: 180,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  const Icon(LucideIcons.mic, size: 80, color: Colors.white54),
            ),
          )
        else
          const Icon(LucideIcons.mic, size: 80, color: Colors.white54),
        const SizedBox(height: 24),
        Text(
          podcast.name,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${podcast.playCount} ${l10n.plays}',
          style: const TextStyle(color: Colors.white70, fontSize: 16),
        ),
      ],
    );
  }

  Widget _buildTopEpisodeSlide(AppLocalizations l10n) {
    final episode = widget.stats.topEpisodes.first;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          l10n.topEpisodes,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 18,
            fontWeight: FontWeight.w600,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 24),
        if (episode.thumbnailUrl != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.network(
              episode.thumbnailUrl!,
              width: 180,
              height: 180,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Icon(
                LucideIcons.micVocal,
                size: 80,
                color: Colors.white54,
              ),
            ),
          )
        else
          const Icon(LucideIcons.micVocal, size: 80, color: Colors.white54),
        const SizedBox(height: 24),
        Text(
          episode.title,
          textAlign: TextAlign.center,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          episode.artist,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white70, fontSize: 16),
        ),
      ],
    );
  }

  Widget _buildPodcastTimeSlide(AppLocalizations l10n) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          l10n.podcastListeningTime,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 18,
            fontWeight: FontWeight.w600,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          '${widget.stats.podcastDurationMinutes}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 72,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          l10n.minutesLabel,
          style: const TextStyle(color: Colors.white70, fontSize: 22),
        ),
      ],
    );
  }

  Widget _buildSummarySlide(AppLocalizations l10n) {
    final topArtist = widget.stats.topArtists.isNotEmpty
        ? widget.stats.topArtists.first
        : null;
    final topSong = widget.stats.topSongs.isNotEmpty
        ? widget.stats.topSongs.first
        : null;
    final topPodcast = widget.stats.topPodcasts.isNotEmpty
        ? widget.stats.topPodcasts.first
        : null;
    final theme = Theme.of(context);

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          (_ai?.closing.trim().isNotEmpty == true)
              ? _ai!.closing
              : l10n.wrappedSummary,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 32),
        // Summary Card to share
        Container(
          width: 320,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.amber.shade900.withValues(alpha: 0.35),
                Colors.black.withValues(alpha: 0.9),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.amber.shade700.withValues(alpha: 0.4),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.amber.shade700.withValues(alpha: 0.15),
                blurRadius: 24,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.stats.wrappedYear != null
                        ? '${l10n.appTitle.toUpperCase()} ${widget.stats.wrappedYear}'
                        : l10n.appTitle.toUpperCase(),
                    style: TextStyle(
                      color: Colors.amber.shade400,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      letterSpacing: 2,
                    ),
                  ),
                  Icon(
                    LucideIcons.partyPopper,
                    color: Colors.amber.shade400,
                    size: 20,
                  ),
                ],
              ),
              const Divider(color: Colors.white24, height: 24),
              const SizedBox(height: 8),
              _buildSummaryRow(
                l10n.listeningTime,
                '${widget.stats.totalDurationMinutes} ${l10n.minutesLabel}',
                Colors.tealAccent,
              ),
              if (topArtist != null) ...[
                const SizedBox(height: 20),
                _buildSummaryRow(
                  l10n.topArtists,
                  topArtist.name,
                  Colors.pinkAccent,
                ),
              ],
              if (topSong != null) ...[
                const SizedBox(height: 20),
                _buildSummaryRow(
                  l10n.topSongs,
                  topSong.title,
                  Colors.indigoAccent,
                ),
              ],
              if (topPodcast != null) ...[
                const SizedBox(height: 20),
                _buildSummaryRow(
                  l10n.topPodcasts,
                  topPodcast.name,
                  Colors.cyanAccent,
                ),
              ],
              const SizedBox(height: 12),
            ],
          ),
        ),
        const SizedBox(height: 40),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            OutlinedButton.icon(
              icon: const Icon(
                LucideIcons.refreshCw,
                color: Colors.white,
                size: 18,
              ),
              label: Text(
                l10n.wrappedRestart,
                style: const TextStyle(color: Colors.white),
              ),
              onPressed: () {
                setState(() {
                  _currentSlide = 0;
                });
                _startSlideTimer();
              },
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.white30),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
            const SizedBox(width: 16),
            ElevatedButton.icon(
              icon: Icon(
                LucideIcons.share2,
                color: theme.colorScheme.onPrimary,
                size: 18,
              ),
              label: Text(
                l10n.wrappedShare,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onPrimary,
                ),
              ),
              onPressed: () async {
                final year = widget.stats.wrappedYear;
                final buffer = StringBuffer()
                  ..writeln(
                    year != null
                        ? l10n.wrappedShareHeader(year)
                        : l10n.wrappedShareHeaderGeneric,
                  )
                  ..writeln(
                    l10n.wrappedShareListeningTime(
                      widget.stats.totalDurationMinutes,
                    ),
                  );
                if (topArtist != null) {
                  buffer.writeln(l10n.wrappedShareTopArtist(topArtist.name));
                }
                if (topSong != null) {
                  buffer.writeln(l10n.wrappedShareTopSong(topSong.title));
                }
                if (topPodcast != null) {
                  buffer.writeln(l10n.wrappedShareTopPodcast(topPodcast.name));
                }
                buffer.writeln(l10n.wrappedShareFooter);
                await SharePlus.instance.share(
                  ShareParams(text: buffer.toString()),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryRow(String label, String value, Color valueColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.5),
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: valueColor,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class _AiBadge extends StatelessWidget {
  const _AiBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(LucideIcons.sparkles, color: Colors.white70, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _DesktopNavButton extends StatelessWidget {
  const _DesktopNavButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon, color: scheme.onSurface, size: 24),
      style: IconButton.styleFrom(
        backgroundColor: scheme.surfaceContainerHigh.withValues(alpha: 0.72),
        padding: const EdgeInsets.all(14),
      ),
    );
  }
}

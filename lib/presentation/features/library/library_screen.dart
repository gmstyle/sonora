import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/layout_breakpoints.dart';
import '../../../l10n/app_localizations.dart';
import '../../providers/android_tv_provider.dart';
import '../../shared/widgets/mobile_shared_top_bar.dart';
import '../downloads/downloads_screen.dart';
import '../tv/screens/tv_library_screen.dart';
import '../ytm_library/ytm_library_screen.dart';
import 'layouts/library_mobile_layout.dart';
import 'providers/library_provider.dart';
import 'widgets/library_source_bar.dart';
import 'widgets/library_split_layout.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key, this.initialSource});

  final LibrarySource? initialSource;

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  LibrarySource? _lastAppliedInitialSource;
  final Set<LibrarySource> _mountedSources = <LibrarySource>{
    LibrarySource.local,
  };

  @override
  void initState() {
    super.initState();
    _syncInitialSource(widget.initialSource);
  }

  @override
  void didUpdateWidget(covariant LibraryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSource != oldWidget.initialSource) {
      _syncInitialSource(widget.initialSource);
    }
  }

  void _syncInitialSource(LibrarySource? source) {
    if (source == null) {
      _lastAppliedInitialSource = null;
      return;
    }
    if (source == _lastAppliedInitialSource) return;
    _lastAppliedInitialSource = source;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(librarySourceProvider.notifier).update(source);
      final router = GoRouter.maybeOf(context);
      final uri = router?.routerDelegate.currentConfiguration.uri;
      if (uri != null &&
          uri.path == '/library' &&
          uri.queryParameters.containsKey('source')) {
        router!.replace('/library');
      }
      _lastAppliedInitialSource = null;
    });
  }

  Widget _buildLazySourceStack({
    required LibrarySource source,
    required Widget Function() buildLocal,
  }) {
    _mountedSources.add(source);
    return IndexedStack(
      index: source.index,
      children: [
        _mountedSources.contains(LibrarySource.local)
            ? buildLocal()
            : const SizedBox.shrink(),
        _mountedSources.contains(LibrarySource.ytMusic)
            ? const YtmLibraryScreen(embedded: true)
            : const SizedBox.shrink(),
        _mountedSources.contains(LibrarySource.downloads)
            ? const DownloadsScreen(embedded: true)
            : const SizedBox.shrink(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(isAndroidTvProvider)) {
      return const TvLibraryScreen();
    }

    final size = MediaQuery.sizeOf(context);
    final isCompact = isCompactShell(size);
    final isWide = size.width >= kExpandedBreakpoint;
    final source = ref.watch(librarySourceProvider);
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    if (isCompact) {
      final useSharedBar = MobileTopBarScope.hasSharedTopBar(context);
      return Scaffold(
        resizeToAvoidBottomInset: false,
        appBar: useSharedBar
            ? null
            : AppBar(
                title: Text(
                  l10n.library,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                centerTitle: false,
              ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (useSharedBar) const MobileTopBarInset(),
            const Padding(
              padding: EdgeInsets.fromLTRB(
                kCompactContentPadding,
                8,
                kCompactContentPadding,
                4,
              ),
              child: LibrarySourceBar(expandFullWidth: true),
            ),
            Expanded(
              child: _buildLazySourceStack(
                source: source,
                buildLocal: () => const LibraryMobileLayout(embedded: true),
              ),
            ),
          ],
        ),
      );
    }

    final headerHorizontal = isWide
        ? kWideContentPadding
        : kTabletContentPadding;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              headerHorizontal,
              20,
              headerHorizontal,
              8,
            ),
            child: Row(
              children: [
                Text(
                  l10n.library,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 20),
                const Flexible(child: LibrarySourceBar()),
              ],
            ),
          ),
          Expanded(
            child: _buildLazySourceStack(
              source: source,
              buildLocal: () => const LibrarySplitLayout(embedded: true),
            ),
          ),
        ],
      ),
    );
  }
}

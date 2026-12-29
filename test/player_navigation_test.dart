import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonora/presentation/features/player/full_player_content.dart';
import 'package:sonora/presentation/features/player/player_navigation.dart';
import 'package:sonora/presentation/providers/android_tv_provider.dart';
import 'package:sonora/presentation/providers/player_provider.dart';

void main() {
  testWidgets(
    'openFullPlayer does not stack duplicate routes when one is already active',
    (tester) async {
      final navKey = GlobalKey<NavigatorState>();
      final container = ProviderContainer(
        overrides: [isAndroidTvProvider.overrideWithValue(false)],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            navigatorKey: navKey,
            home: const Scaffold(body: Text('home')),
          ),
        ),
      );

      final navigator = navKey.currentState!;
      final existing = trackFullPlayerRoute(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => const Scaffold(body: Text('player')),
        ),
      );

      navigator.push(existing);
      await tester.pumpAndSettle();

      expect(activeFullPlayerRoute(navigator), same(existing));
      expect(find.text('player'), findsOneWidget);

      // Re-opening while active must not push a second route, and should still
      // honor an explicit sub-view request.
      openFullPlayer(navKey.currentContext!, subView: PlayerSubView.lyrics);
      await tester.pumpAndSettle();

      expect(activeFullPlayerRoute(navigator), same(existing));
      expect(container.read(playerSubViewProvider), PlayerSubView.lyrics);
      expect(find.text('player'), findsOneWidget);

      // A single pop must return directly to home.
      navigator.pop();
      await tester.pumpAndSettle();

      expect(activeFullPlayerRoute(navigator), isNull);
      expect(find.text('home'), findsOneWidget);
    },
  );
}

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

final List<Route<dynamic>> _openFullPlayerRoutes = <Route<dynamic>>[];

/// Registers an imperative full-player [route] so overlays pushed on top of it
/// (such as context menus) can dismiss it before routing into the shell.
T trackFullPlayerRoute<T extends Route<dynamic>>(T route) {
  _openFullPlayerRoutes.add(route);
  route.popped.whenComplete(() => _openFullPlayerRoutes.remove(route));
  return route;
}

/// Returns the topmost active full-player route hosted by [navigator], if any.
Route<dynamic>? activeFullPlayerRoute(NavigatorState navigator) {
  for (var i = _openFullPlayerRoutes.length - 1; i >= 0; i--) {
    final route = _openFullPlayerRoutes[i];
    if (route.isActive && route.navigator == navigator) {
      return route;
    }
  }
  return null;
}

/// Closes the full player (imperative root route), then pushes [location]
/// onto the shell navigator so the detail screen is visible with the mini player.
void closeFullPlayerAndNavigate(BuildContext context, String location) {
  final router = GoRouter.of(context);
  Navigator.of(context).pop();
  router.push(location);
}

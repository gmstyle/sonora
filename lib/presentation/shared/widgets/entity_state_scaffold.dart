import 'package:material_ui/material_ui.dart';

/// Scaffold for loading and error states of pushed entity detail screens.
///
/// Keeps a back affordance available so the user can leave the screen even
/// when the catalog request has not succeeded.
class EntityStateScaffold extends StatelessWidget {
  final Widget body;

  const EntityStateScaffold({super.key, required this.body});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: body,
    );
  }
}

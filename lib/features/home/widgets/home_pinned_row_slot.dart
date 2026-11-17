import 'package:flutter/widgets.dart';

/// Reserved place of the pinned places row between the header (and banner)
/// and the hero (V-HOME-3).
///
/// Renders nothing and adds no spacing today. R4-2 fills it from
/// `pinnedPlacesProvider` (V-HOME-3..5) and owns its 16 dp gap to the hero.
/// The page keeps it in the tree in every state (default, empty, permission,
/// loading) because the row stays above the hero and the skeleton.
class HomePinnedRowSlot extends StatelessWidget {
  const HomePinnedRowSlot({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Counter that asks the Places tab to open its add-place editor.
///
/// Home's "Add a place" (empty pick-a-place sheet) switches to the Places
/// branch and increments it; `PlacesPage` listens and opens the editor after
/// the frame. Only the change matters, not the value.
final placesAddRequestProvider = StateProvider<int>((ref) => 0);

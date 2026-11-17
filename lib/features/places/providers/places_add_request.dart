import 'package:flutter_riverpod/flutter_riverpod.dart';

/// True while a request to open the Places tab's add-place editor is pending.
///
/// Home's "Add a place" (empty pick-a-place sheet) switches to the Places
/// branch and calls [PlacesAddRequestNotifier.request]. `PlacesPage` consumes
/// it, so each request opens the editor once, even when the branch is built
/// lazily after the request was made.
final placesAddRequestProvider =
    NotifierProvider<PlacesAddRequestNotifier, bool>(
      PlacesAddRequestNotifier.new,
    );

class PlacesAddRequestNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  /// Marks an add-place request as pending.
  void request() => state = true;

  /// Returns whether a request was pending and clears it.
  bool consume() {
    final pending = state;
    state = false;
    return pending;
  }
}

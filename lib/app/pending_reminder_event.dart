import 'package:riverpod/riverpod.dart';

/// The id of the event a reminder tap asked to open (V-NAV-18, V-AC-3).
///
/// Set by the router redirect for `/events/:id` and `/home/event/:id`; the
/// shell opens the detail sheet once the event is in the list, then clears it.
/// Hand-written, not generated (see `build.yaml`).
final pendingReminderEventProvider = StateProvider<String?>((ref) => null);

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The id of an event that should open its detail sheet as soon as the Events
/// page can show it (set when a leave-by reminder is tapped). `EventsPage`
/// opens the sheet and clears it.
final pendingEventIdProvider = StateProvider<String?>((ref) => null);

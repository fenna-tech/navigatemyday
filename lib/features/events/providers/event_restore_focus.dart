import 'package:riverpod/riverpod.dart';

/// Id of the event whose row should take focus after an Undo (V-EV-20, A11Y-SYS-5).
///
/// The Undo flow sets it to the restored event's id; the Events list scrolls
/// to that row and focuses it, then sets it back to null. Hand-written (no
/// codegen).
final eventsRestoredFocusProvider = StateProvider<String?>((ref) => null);

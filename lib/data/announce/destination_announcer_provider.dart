import 'package:riverpod/riverpod.dart';

import 'package:navigatemyday/data/announce/destination_announcer.dart';
import 'package:navigatemyday/data/announce/flutter_tts_destination_announcer.dart';

// Hand-written (not `@riverpod`) on purpose: the implementation imports
// `flutter_tts` (and Flutter), which crashes riverpod_generator's analyzer
// (see build.yaml).

/// The [DestinationAnnouncer]. Tests override it with
/// `FakeDestinationAnnouncer`.
final destinationAnnouncerProvider = Provider<DestinationAnnouncer>(
  (ref) => FlutterTtsDestinationAnnouncer(),
);

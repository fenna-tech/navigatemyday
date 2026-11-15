import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/events/in_memory_events_repository.dart';
import 'package:navigatemyday/data/fakes/sample_events.dart';

/// In-memory [InMemoryEventsRepository] seeded with the storyboard sample
/// events, built relative to [clock]'s "now". Demo flavor and tests only.
class FakeEventsRepository extends InMemoryEventsRepository {
  FakeEventsRepository({Clock clock = const SystemClock()})
    : super(buildSampleEvents(clock.now()));
}

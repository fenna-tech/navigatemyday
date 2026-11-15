import 'package:flutter/foundation.dart';
import 'package:riverpod/riverpod.dart' show Ref;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/events/events_repository.dart';
import 'package:navigatemyday/data/events/in_memory_events_repository.dart';
import 'package:navigatemyday/data/fakes/fake_events_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';

part 'events_repository_provider.g.dart';

/// Picks the events data source for [flavor]: the storyboard sample events
/// in the demo flavor only, an empty in-memory repository otherwise.
@visibleForTesting
EventsRepository eventsRepositoryForFlavor(AppFlavor flavor, Clock clock) {
  if (flavor == AppFlavor.demo) {
    return FakeEventsRepository(clock: clock);
  }
  return InMemoryEventsRepository();
}

/// The events data source for the current flavor.
///
/// The demo seed is built from [sessionNowProvider], the same instant the
/// Events "now" uses, so the sample dates and "now" cannot differ. In memory
/// only: recreated (empty, or freshly seeded) whenever nothing listens any
/// more, like the old `AppShell`-owned controller.
@riverpod
EventsRepository eventsRepository(Ref ref) {
  return eventsRepositoryForFlavor(
    AppEnv.flavor,
    FixedClock(ref.watch(sessionNowProvider)),
  );
}

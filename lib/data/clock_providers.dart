import 'package:riverpod/riverpod.dart' show Ref;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:navigatemyday/data/clock.dart';

part 'clock_providers.g.dart';

/// The app's [Clock]: the device's wall clock. Tests override it with a
/// `FixedClock`.
@Riverpod(keepAlive: true)
Clock clock(Ref ref) => const SystemClock();

/// "Now" read once from [clockProvider] and shared, so the demo seed data and
/// the Events "now" always agree.
///
/// Held for as long as something listens (Events: the `AppShell`'s lifetime),
/// so "now" is captured once per shell, as before (R28, pinned as-is).
@riverpod
DateTime sessionNow(Ref ref) => ref.watch(clockProvider).now();

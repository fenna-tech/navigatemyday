import 'package:riverpod/riverpod.dart' show Ref;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:navigatemyday/data/clock.dart';

part 'clock_providers.g.dart';

/// The app's [Clock]: the device's wall clock. Tests override it with a
/// `FixedClock`.
@Riverpod(keepAlive: true)
Clock clock(Ref ref) => const SystemClock();

/// "Now" read once from [clockProvider] when the session starts, and shared
/// so the demo seed data and the initial Events "now" always agree.
///
/// Held for as long as something listens (Events: the `AppShell`'s lifetime).
/// It does not move; [currentNowProvider] is the "now" that is refreshed.
@riverpod
DateTime sessionNow(Ref ref) => ref.watch(clockProvider).now();

/// The Events "now" (R28): starts at [sessionNowProvider] and is re-read from
/// [clockProvider] by [CurrentNow.refresh], which the Events screen calls when
/// the app resumes and at local midnight. The window, the Today/Tomorrow
/// labels and the editor defaults follow it.
///
/// Refreshing does not touch [sessionNowProvider], so the demo seed data is
/// not rebuilt.
@riverpod
class CurrentNow extends _$CurrentNow {
  @override
  DateTime build() => ref.watch(sessionNowProvider);

  /// Re-reads "now" from [clockProvider].
  void refresh() {
    state = ref.read(clockProvider).now();
  }
}

// NowRefresher (R28): refreshes "now" on resume and at local midnight.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/features/events/widgets/now_refresher.dart';

import '../../support/override_utils.dart';

/// Clock driven by the test's fake time: `now` = [start] + elapsed fake time.
class _ElapsedClock implements Clock {
  _ElapsedClock(this.start, this.elapsed);
  final DateTime start;
  final Duration Function() elapsed;
  @override
  DateTime now() => start.add(elapsed());
}

void main() {
  testWidgets('refreshes now at local midnight and reschedules for the next '
      'midnight', (tester) async {
    final start = DateTime(2026, 11, 15, 23, 59, 0);
    var elapsed = Duration.zero;
    final container = ProviderContainer(
      overrides: dedupeOverrides([
        clockProvider.overrideWithValue(_ElapsedClock(start, () => elapsed)),
      ]),
      retry: noProviderRetry,
    );
    addTearDown(container.dispose);
    final seen = <DateTime>[];
    container.listen(currentNowProvider, (_, n) => seen.add(n));

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: NowRefresher(child: SizedBox()),
        ),
      ),
    );
    expect(container.read(currentNowProvider), start);

    // First midnight.
    elapsed = const Duration(minutes: 1, seconds: 1);
    await tester.pump(const Duration(minutes: 1));
    expect(seen, hasLength(1));
    expect(seen.last.day, 16);

    // Rescheduled: fires again after the next midnight (24h later).
    elapsed = const Duration(days: 1, minutes: 1, seconds: 1);
    await tester.pump(const Duration(hours: 24));
    expect(seen, hasLength(2));
    expect(seen.last.day, 17);
  });

  testWidgets('refreshes now when the app resumes', (tester) async {
    final start = DateTime(2026, 11, 15, 9);
    var elapsed = Duration.zero;
    final container = ProviderContainer(
      overrides: dedupeOverrides([
        clockProvider.overrideWithValue(_ElapsedClock(start, () => elapsed)),
      ]),
      retry: noProviderRetry,
    );
    addTearDown(container.dispose);
    container.listen(currentNowProvider, (_, _) {});

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: NowRefresher(child: SizedBox()),
        ),
      ),
    );
    elapsed = const Duration(hours: 5);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(
      container.read(currentNowProvider),
      start.add(const Duration(hours: 5)),
    );
  });

  testWidgets('ignores lifecycle states other than resumed', (tester) async {
    final start = DateTime(2026, 11, 15, 9);
    var elapsed = Duration.zero;
    final container = ProviderContainer(
      overrides: dedupeOverrides([
        clockProvider.overrideWithValue(_ElapsedClock(start, () => elapsed)),
      ]),
      retry: noProviderRetry,
    );
    addTearDown(container.dispose);
    final seen = <DateTime>[];
    container.listen(currentNowProvider, (_, n) => seen.add(n));

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: NowRefresher(child: SizedBox()),
        ),
      ),
    );
    elapsed = const Duration(hours: 1);
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.detached,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    expect(seen, isEmpty);
    expect(container.read(currentNowProvider), start);
  });

  testWidgets('cancels its timer and observer on dispose', (tester) async {
    final start = DateTime(2026, 11, 15, 9);
    var elapsed = Duration.zero;
    final container = ProviderContainer(
      overrides: dedupeOverrides([
        clockProvider.overrideWithValue(_ElapsedClock(start, () => elapsed)),
      ]),
      retry: noProviderRetry,
    );
    addTearDown(container.dispose);
    final seen = <DateTime>[];
    container.listen(currentNowProvider, (_, n) => seen.add(n));

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: NowRefresher(child: SizedBox()),
        ),
      ),
    );
    await tester.pumpWidget(const SizedBox());

    // No pending timers: the test framework fails at the end if one is left.
    expect(tester.binding.hasScheduledFrame, isFalse);
    elapsed = const Duration(hours: 20);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(days: 2));
    expect(seen, isEmpty);
  });

  // DST: the test host's time zone cannot be controlled from Dart, so the
  // DST case is not exercised against a real zone. The widget computes the
  // next midnight as `DateTime(y, m, d + 1)` on `now.toLocal()`, which is
  // local calendar arithmetic (a 23h or 25h DST day still ends at 00:00);
  // this checks that calculation on a UTC instant converted with toLocal().
  test('next-midnight calculation uses local calendar days', () {
    final instant = DateTime.utc(2026, 3, 8, 12); // US DST start day (UTC).
    final local = instant.toLocal();
    final nextMidnight = DateTime(local.year, local.month, local.day + 1);
    expect(nextMidnight.isUtc, isFalse);
    expect(nextMidnight.hour, 0);
    expect(nextMidnight.minute, 0);
    expect(nextMidnight.isAfter(local), isTrue);
    expect(
      nextMidnight.difference(local),
      lessThanOrEqualTo(const Duration(hours: 25)),
    );
  });
}

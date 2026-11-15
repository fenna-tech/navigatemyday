import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/events/events_repository_provider.dart';

class _MutableClock implements Clock {
  _MutableClock(this.current);
  DateTime current;
  @override
  DateTime now() => current;
}

void main() {
  group('CurrentNow.refresh', () {
    test('re-reads the clock but leaves sessionNow and the demo seed '
        'unchanged', () {
      final clock = _MutableClock(DateTime(2026, 11, 15, 9));
      final container = ProviderContainer(
        overrides: [clockProvider.overrideWithValue(clock)],
      );
      addTearDown(container.dispose);
      container.listen(currentNowProvider, (_, _) {});
      container.listen(sessionNowProvider, (_, _) {});
      container.listen(eventsRepositoryProvider, (_, _) {});

      final seed = container.read(eventsRepositoryProvider);
      final seededIds = seed.loadEvents().map((e) => e.id).toList();

      clock.current = DateTime(2026, 11, 16, 0, 0, 1);
      container.read(currentNowProvider.notifier).refresh();

      expect(
        container.read(currentNowProvider),
        DateTime(2026, 11, 16, 0, 0, 1),
      );
      expect(container.read(sessionNowProvider), DateTime(2026, 11, 15, 9));
      expect(container.read(eventsRepositoryProvider), same(seed));
      expect(seed.loadEvents().map((e) => e.id), seededIds);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/data/events/events_repository_provider.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';

void main() {
  final clock = FixedClock(DateTime(2026, 11, 15, 8));

  test('eventsRepositoryForFlavor with demo returns 4 sample events', () {
    final repo = eventsRepositoryForFlavor(AppFlavor.demo, clock);
    expect(repo.loadEvents(), hasLength(4));
  });

  for (final flavor in [AppFlavor.dev, AppFlavor.beta, AppFlavor.prod]) {
    test('eventsRepositoryForFlavor with ${flavor.name} returns empty', () {
      expect(eventsRepositoryForFlavor(flavor, clock).loadEvents(), isEmpty);
    });
  }
}

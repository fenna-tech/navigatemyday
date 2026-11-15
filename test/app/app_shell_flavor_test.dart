import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/data/eta/eta_estimator_provider.dart';
import 'package:navigatemyday/data/eta/no_eta_estimator.dart';
import 'package:navigatemyday/data/events/events_repository_provider.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/fakes/fixed_eta_estimator.dart';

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

  test('etaEstimatorForFlavor with demo returns the fixed table', () {
    expect(etaEstimatorForFlavor(AppFlavor.demo), isA<FixedEtaEstimator>());
  });

  for (final flavor in [AppFlavor.dev, AppFlavor.beta, AppFlavor.prod]) {
    test('etaEstimatorForFlavor with ${flavor.name} returns no estimates', () {
      expect(etaEstimatorForFlavor(flavor), isA<NoEtaEstimator>());
    });
  }
}

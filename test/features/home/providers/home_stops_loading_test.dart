// homeStopsProvider loading flag (V-HOME-12) and the ETA-pending mirror
// (V-HOME-8).
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/eta/eta_estimator.dart';
import 'package:navigatemyday/data/eta/eta_estimator_provider.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_sync_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_eta_estimator.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/home/providers/home_stops_provider.dart';
import 'package:navigatemyday/features/home/providers/home_stops_state.dart';
import 'package:navigatemyday/features/settings/providers/calendar_access_provider.dart';
import 'package:navigatemyday/features/settings/providers/permission_status_provider.dart';

import '../../../fixtures/events_fixtures.dart';
import '../../../fixtures/home_fixtures.dart';
import '../../../fixtures/settings_fixtures.dart';
import '../../../support/calendar_test_overrides.dart';
import '../../../support/override_utils.dart';

/// Watch streams that emit only when the test says so.
class _ManualWatchRepository extends FakeCalendarSyncRepository {
  final List<StreamController<List<CalendarEvent>>> streams = [];

  @override
  Stream<List<CalendarEvent>> watchEvents(
    CalendarSource source,
    Set<String> calendarIds,
  ) {
    final controller = StreamController<List<CalendarEvent>>();
    streams.add(controller);
    return controller.stream;
  }
}

class _ManualEta implements EtaEstimator {
  final List<Completer<int?>> answers = [];

  @override
  Future<int?> estimateMinutes({
    String? origin,
    required String destination,
    required TravelMode mode,
    DateTime? eventStart,
  }) {
    final answer = Completer<int?>();
    answers.add(answer);
    return answer.future;
  }
}

Future<void> _settle() async {
  for (var i = 0; i < 6; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// A permission status notifier whose OS read fails: an `AsyncError` with no
/// value.
class _FailingPermissionStatus extends PermissionStatusNotifier {
  @override
  Future<PermissionStatuses> build() =>
      Future<PermissionStatuses>.error(StateError('read failed'));
}

ProviderContainer _container({
  FakeCalendarSyncRepository? repository,
  EtaEstimator eta = const FixedEtaEstimator(),
  CalendarPermissionState? access = CalendarPermissionState.fullAccess,
  bool overrideAccess = false,
  CalendarSource? activeSource,
  bool failPermissionRead = false,
}) {
  final calendar = fxCalendar(repository: repository);
  final container = ProviderContainer(
    overrides: dedupeOverrides([
      ...fxSettingsOverrides(
        settings: fxDemoSettings(
          activeSource: activeSource ?? CalendarSource.google,
        ),
      ),
      if (failPermissionRead)
        permissionStatusNotifierProvider.overrideWith(
          _FailingPermissionStatus.new,
        ),
      clockProvider.overrideWithValue(MutableClock(eventsFixtureNow)),
      etaEstimatorProvider.overrideWithValue(eta),
      ...calendar.overrides,
      if (overrideAccess)
        activeCalendarAccessProvider.overrideWithValue(access),
    ]),
    retry: noProviderRetry,
  );
  addTearDown(container.dispose);
  container.listen(eventsProvider, (_, _) {});
  container.listen(homeStopsProvider, (_, _) {});
  return container;
}

void main() {
  group('homeStopsProvider isLoading (V-HOME-12)', () {
    test('on Apple, a failed permission read ends loading with no access and '
        'no stops, not a forever skeleton', () async {
      final container = _container(
        activeSource: CalendarSource.apple,
        failPermissionRead: true,
      );
      await _settle();
      expect(container.read(permissionStatusNotifierProvider).hasError, isTrue);
      final state = container.read(homeStopsProvider);
      expect(state.isLoading, isFalse);
      expect(state.hasCalendarAccess, isFalse);
      expect(state.stops, isEmpty);
    });

    test(
      'on Apple, a failed read after a good one keeps the good value',
      () async {
        final container = _container(activeSource: CalendarSource.apple);
        await _settle();
        expect(container.read(homeStopsProvider).hasCalendarAccess, isTrue);
        container
            .read(permissionStatusNotifierProvider.notifier)
            .state = AsyncError<PermissionStatuses>(
          StateError('later failure'),
          StackTrace.empty,
        );
        await _settle();
        final state = container.read(homeStopsProvider);
        expect(state.isLoading, isFalse);
        expect(state.hasCalendarAccess, isTrue, reason: 'last value kept');
      },
    );

    test('is loading while the calendar access is not read yet', () async {
      final container = _container(access: null, overrideAccess: true);
      await _settle();
      final state = container.read(homeStopsProvider);
      expect(state.isLoading, isTrue);
      expect(state.hasCalendarAccess, isFalse);
      expect(state.stops, isEmpty);
    });

    test('is loading with access before the events cache emits', () async {
      final repository = _ManualWatchRepository();
      final container = _container(repository: repository);
      await _settle();
      final state = container.read(homeStopsProvider);
      expect(state.isLoading, isTrue);
      expect(state.hasCalendarAccess, isTrue);
      expect(state.stops, isEmpty);
    });

    test(
      'is not loading once the cache has emitted, even when empty',
      () async {
        final repository = _ManualWatchRepository();
        final container = _container(repository: repository);
        await _settle();
        repository.streams.last.add(const <CalendarEvent>[]);
        await _settle();
        final state = container.read(homeStopsProvider);
        expect(state.isLoading, isFalse);
        expect(state.hasCalendarAccess, isTrue);
        expect(state.stops, isEmpty);
      },
    );

    test('is not loading after the cache stream errors first', () async {
      final repository = _ManualWatchRepository();
      final container = _container(repository: repository);
      await _settle();
      expect(container.read(homeStopsProvider).isLoading, isTrue);
      repository.streams.last.addError(StateError('cache down'));
      await _settle();
      final state = container.read(homeStopsProvider);
      expect(state.isLoading, isFalse);
      expect(state.stops, isEmpty);
    });

    test('shows the stops after the cache emits', () async {
      final repository = _ManualWatchRepository();
      final container = _container(repository: repository);
      await _settle();
      repository.streams.last.add(threeStopsToday());
      await _settle();
      final state = container.read(homeStopsProvider);
      expect(state.isLoading, isFalse);
      expect(state.stops.map((s) => s.eventId), [
        'dentist',
        'pharmacy',
        'dinner',
      ]);
    });

    test(
      'is not loading when access is denied (no stops, no spinner)',
      () async {
        final container = _container(
          access: CalendarPermissionState.denied,
          overrideAccess: true,
        );
        await _settle();
        final state = container.read(homeStopsProvider);
        expect(state, const HomeStopsState(hasCalendarAccess: false));
      },
    );
  });

  group('homeStopsProvider etaPending (V-HOME-8)', () {
    test('mirrors the reading: pending, then known', () async {
      final eta = _ManualEta();
      final container = _container(
        eta: eta,
        repository: FakeCalendarSyncRepository(events: threeStopsToday()),
      );
      await _settle();
      final pending = container.read(homeStopsProvider);
      expect(pending.stops, isNotEmpty);
      expect(pending.stops.every((s) => s.etaPending), isTrue);
      expect(pending.stops.every((s) => s.etaMinutes == null), isTrue);

      for (final answer in List.of(eta.answers)) {
        answer.complete(15);
      }
      await _settle();
      final known = container.read(homeStopsProvider);
      expect(known.stops.every((s) => !s.etaPending), isTrue);
      expect(known.stops.map((s) => s.etaMinutes), everyElement(15));
    });

    test('an unavailable estimate is neither pending nor known', () async {
      final eta = _ManualEta();
      final container = _container(
        eta: eta,
        repository: FakeCalendarSyncRepository(events: threeStopsToday()),
      );
      await _settle();
      for (final answer in List.of(eta.answers)) {
        answer.complete(null);
      }
      await _settle();
      final state = container.read(homeStopsProvider);
      expect(state.stops, isNotEmpty);
      expect(state.stops.every((s) => !s.etaPending), isTrue);
      expect(state.stops.every((s) => s.etaMinutes == null), isTrue);
    });

    test('a synchronous estimator is never pending', () async {
      final container = _container(
        repository: FakeCalendarSyncRepository(events: threeStopsToday()),
      );
      await _settle();
      final state = container.read(homeStopsProvider);
      expect(state.stops.every((s) => !s.etaPending), isTrue);
      expect(state.stops.every((s) => s.etaMinutes != null), isTrue);
    });
  });
}

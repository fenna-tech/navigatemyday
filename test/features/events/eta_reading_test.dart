// Events ETA tri-state (M-7, V-HOME-8) and the first-cache flag (M-8,
// V-HOME-12): `etaReadingFor`, `etaMinutesFor` and `hasLoadedCache`.
import 'dart:async';

import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/eta/eta_estimator.dart';
import 'package:navigatemyday/data/eta/eta_estimator_provider.dart';
import 'package:navigatemyday/data/eta/eta_reading.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_sync_repository.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import '../../support/calendar_test_overrides.dart';
import '../../support/override_utils.dart';

class _Call {
  final Completer<int?> answer = Completer<int?>();
}

/// Estimator whose answers the test hands over by hand.
class _ManualEta implements EtaEstimator {
  final List<_Call> calls = [];

  @override
  Future<int?> estimateMinutes({
    String? origin,
    required String destination,
    required TravelMode mode,
    DateTime? eventStart,
  }) {
    final call = _Call();
    calls.add(call);
    return call.answer.future;
  }
}

class _SyncEta implements EtaEstimator {
  _SyncEta(this.minutes);

  int? minutes;
  int calls = 0;

  @override
  Future<int?> estimateMinutes({
    String? origin,
    required String destination,
    required TravelMode mode,
    DateTime? eventStart,
  }) {
    calls++;
    return SynchronousFuture<int?>(minutes);
  }
}

class _MutableClock implements Clock {
  _MutableClock(this.current);

  DateTime current;

  @override
  DateTime now() => current;
}

/// A repository whose watch streams emit only when the test says so.
class _ManualWatchRepository extends FakeCalendarSyncRepository {
  final List<StreamController<List<CalendarEvent>>> streams = [];

  int get active => streams.where((c) => c.hasListener).length;

  StreamController<List<CalendarEvent>> get latest => streams.last;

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

Future<void> _settle() async {
  for (var i = 0; i < 6; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

class _Harness {
  _Harness({
    EtaEstimator? eta,
    _ManualWatchRepository? repository,
    AppSettings? settings,
  }) : clock = _MutableClock(eventsFixtureNow) {
    final calendar = fxCalendar(repository: repository);
    container = ProviderContainer(
      overrides: dedupeOverrides([
        ...fxSettingsOverrides(settings: settings ?? fxDemoSettings()),
        clockProvider.overrideWithValue(clock),
        etaEstimatorProvider.overrideWithValue(eta ?? _SyncEta(18)),
        ...calendar.overrides,
      ]),
      retry: noProviderRetry,
    );
    addTearDown(container.dispose);
    container.listen(eventsProvider, (_, _) => notifications++);
  }

  final _MutableClock clock;
  late final ProviderContainer container;
  int notifications = 0;

  Events get events => container.read(eventsProvider.notifier);

  SettingsNotifier get settings =>
      container.read(settingsNotifierProvider.notifier);

  EtaReading reading({
    String? location = 'Oak',
    TravelMode mode = TravelMode.driving,
  }) => events.etaReadingFor(location: location, mode: mode);

  /// Reads once so the notifier is built, then lets the first refresh finish
  /// (it makes the memoized ETAs stale; see Events._refreshOnce).
  Future<void> start() async {
    events;
    await _settle();
  }
}

void main() {
  group('Events.etaReadingFor with an asynchronous estimator', () {
    test('is pending on the first read', () async {
      final eta = _ManualEta();
      final h = _Harness(eta: eta);
      await h.start();
      expect(h.reading(), const EtaPending());
      expect(eta.calls, hasLength(1));
      expect(h.reading(), const EtaPending(), reason: 'still in flight');
      expect(eta.calls, hasLength(1));
    });

    test('is known once the estimate lands, and listeners are told', () async {
      final eta = _ManualEta();
      final h = _Harness(eta: eta);
      await h.start();
      h.reading();
      final before = h.notifications;

      eta.calls.single.answer.complete(24);
      await _settle();

      expect(h.reading(), const EtaKnown(24));
      expect(h.notifications, before + 1, reason: 'republished');
    });

    test('is unavailable for a failed estimate and stays so', () async {
      final eta = _ManualEta();
      final h = _Harness(eta: eta);
      await h.start();
      h.reading();
      eta.calls.single.answer.completeError(StateError('down'));
      await _settle();
      expect(h.reading(), const EtaUnavailable());
      expect(h.reading(), const EtaUnavailable());
      expect(eta.calls, hasLength(1));
    });

    test('is unavailable for an empty estimate', () async {
      final eta = _ManualEta();
      final h = _Harness(eta: eta);
      await h.start();
      h.reading();
      eta.calls.single.answer.complete(null);
      await _settle();
      expect(h.reading(), const EtaUnavailable());
    });

    test(
      'stays unavailable, never pending, during a stale re-estimate',
      () async {
        final eta = _ManualEta();
        final h = _Harness(eta: eta);
        await h.start();
        h.reading();
        eta.calls.single.answer.complete(null);
        await _settle();

        h.clock.current = h.clock.current.add(const Duration(minutes: 3));
        expect(h.reading(), const EtaUnavailable());
        expect(eta.calls, hasLength(2), reason: 're-estimate started');
        expect(h.reading(), const EtaUnavailable(), reason: 'no spinner');

        eta.calls.last.answer.complete(9);
        await _settle();
        expect(h.reading(), const EtaKnown(9));
      },
    );

    test('serves the known stale value while a re-estimate runs', () async {
      final eta = _ManualEta();
      final h = _Harness(eta: eta);
      await h.start();
      h.reading();
      eta.calls.single.answer.complete(20);
      await _settle();

      h.clock.current = h.clock.current.add(const Duration(minutes: 3));
      expect(h.reading(), const EtaKnown(20));
      expect(eta.calls, hasLength(2));
      expect(h.reading(), const EtaKnown(20));
      expect(eta.calls, hasLength(2));

      eta.calls.last.answer.complete(31);
      await _settle();
      expect(h.reading(), const EtaKnown(31));
    });

    test('modes and destinations are read independently', () async {
      final eta = _ManualEta();
      final h = _Harness(eta: eta);
      await h.start();
      expect(h.reading(mode: TravelMode.walking), const EtaPending());
      expect(h.reading(location: 'Elm'), const EtaPending());
      expect(eta.calls, hasLength(2));
    });
  });

  group('Events.etaReadingFor with a synchronous estimator', () {
    test('is known on the first read', () async {
      final eta = _SyncEta(11);
      final h = _Harness(eta: eta);
      await h.start();
      expect(h.reading(), const EtaKnown(11));
      expect(eta.calls, 1);
    });

    test(
      'is unavailable on the first read when there is no estimate',
      () async {
        final h = _Harness(eta: _SyncEta(null));
        await h.start();
        expect(h.reading(), const EtaUnavailable());
      },
    );
  });

  group('Events.etaReadingFor without a destination', () {
    for (final location in <String?>[null, '', '   ', '\n']) {
      test(
        'is unavailable for ${location == null ? 'null' : '"${location.replaceAll('\n', r'\n')}"'} without a lookup',
        () async {
          final eta = _SyncEta(11);
          final h = _Harness(eta: eta);
          await h.start();
          expect(h.reading(location: location), const EtaUnavailable());
          expect(eta.calls, 0);
        },
      );
    }
  });

  group('Events.etaMinutesFor', () {
    test('equals the reading minutes in every state', () async {
      final eta = _ManualEta();
      final h = _Harness(eta: eta);
      await h.start();
      int? minutes() =>
          h.events.etaMinutesFor(location: 'Oak', mode: TravelMode.driving);

      expect(h.reading().minutes, isNull);
      expect(minutes(), h.reading().minutes, reason: 'pending');

      eta.calls.single.answer.complete(18);
      await _settle();
      expect(minutes(), 18);
      expect(minutes(), h.reading().minutes, reason: 'known');

      expect(
        h.events.etaMinutesFor(location: ' ', mode: TravelMode.driving),
        h.reading(location: ' ').minutes,
        reason: 'unavailable',
      );
    });
  });

  group('Events.hasLoadedCache', () {
    test('is false before the first cache emission, true after', () async {
      final repository = _ManualWatchRepository();
      final h = _Harness(repository: repository);
      await h.start();
      expect(h.events.hasLoadedCache, isFalse);

      repository.latest.add(const <CalendarEvent>[]);
      await _settle();
      expect(h.events.hasLoadedCache, isTrue, reason: 'also when empty');
    });

    test('is true after an emission with events', () async {
      final repository = _ManualWatchRepository();
      final h = _Harness(repository: repository);
      await h.start();
      repository.latest.add([
        fixtureEvent(
          id: 'a',
          calendarId: 'google_primary',
          startsAt: fixtureDay(0, 17),
          endsAt: fixtureDay(0, 18),
        ),
      ]);
      await _settle();
      expect(h.events.hasLoadedCache, isTrue);
    });

    test(
      'resets when the subscription changes, until the next emission',
      () async {
        final repository = _ManualWatchRepository();
        final h = _Harness(repository: repository);
        await h.start();
        repository.latest.add(const <CalendarEvent>[]);
        await _settle();
        expect(h.events.hasLoadedCache, isTrue);
        final subscriptions = repository.streams.length;

        h.settings.setPrimaryCalendar('google_work');
        await _settle();
        expect(repository.streams.length, subscriptions + 1);
        expect(h.events.hasLoadedCache, isFalse);

        repository.latest.add(const <CalendarEvent>[]);
        await _settle();
        expect(h.events.hasLoadedCache, isTrue);
      },
    );

    test('becomes true and publishes when the stream errors first', () async {
      final repository = _ManualWatchRepository();
      final h = _Harness(repository: repository);
      await h.start();
      expect(h.events.hasLoadedCache, isFalse);
      final before = h.notifications;

      repository.latest.addError(StateError('cache down'));
      await _settle();
      expect(h.events.hasLoadedCache, isTrue);
      expect(h.notifications, greaterThan(before), reason: 'published');
    });

    test('ignores an error from a replaced subscription', () async {
      final repository = _ManualWatchRepository();
      final h = _Harness(repository: repository);
      await h.start();
      final stale = repository.latest;

      h.settings.setPrimaryCalendar('google_work');
      await _settle();
      expect(repository.streams.length, 2);
      expect(h.events.hasLoadedCache, isFalse);

      stale.addError(StateError('late'));
      await _settle();
      expect(h.events.hasLoadedCache, isFalse);
    });

    test(
      'is true when no calendar is chosen (no stream to wait for)',
      () async {
        final repository = _ManualWatchRepository();
        // A fresh install has no calendar choice for any source.
        final h = _Harness(
          repository: repository,
          settings: fxFreshSettings().copyWith(
            activeSource: CalendarSource.google,
            hasOnboarded: true,
          ),
        );
        await h.start();
        expect(repository.streams, isEmpty);
        expect(h.events.hasLoadedCache, isTrue);
      },
    );
  });
}

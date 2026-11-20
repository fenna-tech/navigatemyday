// The Events ETA memo (M13-6): synchronous reads on top of an asynchronous
// estimator, with stale-while-revalidate and publish-on-arrival.
import 'dart:async';

import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/clock.dart';
import 'package:navigatemyday/data/clock_providers.dart';
import 'package:navigatemyday/data/eta/eta_estimator.dart';
import 'package:navigatemyday/data/eta/eta_estimator_provider.dart';
import 'package:navigatemyday/data/fakes/fixed_eta_estimator.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';

import '../../fixtures/events_fixtures.dart';
import '../../fixtures/settings_fixtures.dart';
import '../../support/calendar_test_overrides.dart';
import '../../support/override_utils.dart';

class _Call {
  _Call(this.destination, this.mode, this.eventStart);

  final String destination;
  final TravelMode mode;
  final DateTime? eventStart;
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
    final call = _Call(destination, mode, eventStart);
    calls.add(call);
    return call.answer.future;
  }
}

/// Answers in the same frame (as the fixed and "no estimate" ones do).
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

class _ThrowingEta implements EtaEstimator {
  @override
  Future<int?> estimateMinutes({
    String? origin,
    required String destination,
    required TravelMode mode,
    DateTime? eventStart,
  }) => throw StateError('estimators must not throw');
}

class _ErrorEta implements EtaEstimator {
  @override
  Future<int?> estimateMinutes({
    String? origin,
    required String destination,
    required TravelMode mode,
    DateTime? eventStart,
  }) => Future<int?>.error(StateError('late failure'));
}

class _MutableClock implements Clock {
  _MutableClock(this.current);

  DateTime current;

  @override
  DateTime now() => current;
}

class _Harness {
  /// A harness whose initial calendar refresh (it clears the ETA memo when it
  /// finishes) has already completed.
  static Future<_Harness> start(EtaEstimator eta) async {
    final h = _Harness(eta);
    h.events;
    await h.settle();
    return h;
  }

  _Harness(this.eta) {
    clock = _MutableClock(eventsFixtureNow);
    container = ProviderContainer(
      overrides: dedupeOverrides([
        ...fxSettingsOverrides(settings: fxDemoSettings()),
        clockProvider.overrideWithValue(clock),
        etaEstimatorProvider.overrideWithValue(eta),
        ...fxCalendarOverrides(events: const []),
      ]),
      retry: noProviderRetry,
    );
    addTearDown(container.dispose);
    container.listen(eventsProvider, (_, _) => notifications++);
  }

  final EtaEstimator eta;
  late final _MutableClock clock;
  late final ProviderContainer container;
  int notifications = 0;

  Events get events => container.read(eventsProvider.notifier);

  int? read({
    String? location = 'Oak',
    TravelMode mode = TravelMode.driving,
    DateTime? eventStart,
  }) => events.etaMinutesFor(
    location: location,
    mode: mode,
    eventStart: eventStart,
  );

  /// Lets completed futures and the scheduled publish run.
  Future<void> settle() async {
    for (var i = 0; i < 6; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }
}

void main() {
  group('Events.etaMinutesFor with a synchronous estimator', () {
    test('gives the value on the first read', () async {
      final h = await _Harness.start(const FixedEtaEstimator());
      expect(h.read(), 18);
      expect(h.read(mode: TravelMode.walking), 38);
    });

    test('does not publish for a value that arrived while reading', () async {
      final h = await _Harness.start(_SyncEta(11));
      await h.settle();
      final before = h.notifications;
      expect(h.read(), 11);
      await h.settle();
      expect(h.notifications, before);
    });

    test('asks once and serves the memo while it is fresh', () async {
      final eta = _SyncEta(11);
      final h = await _Harness.start(eta);
      h.read();
      eta.minutes = 99;
      expect(h.read(), 11);
      expect(eta.calls, 1);
    });

    test('a null answer is null and is memoized too', () async {
      final eta = _SyncEta(null);
      final h = await _Harness.start(eta);
      expect(h.read(), isNull);
      expect(h.read(), isNull);
      expect(eta.calls, 1);
    });

    test('null, empty and blank locations never ask the estimator', () async {
      final eta = _SyncEta(11);
      final h = await _Harness.start(eta);
      expect(h.read(location: null), isNull);
      expect(h.read(location: ''), isNull);
      expect(h.read(location: ' \n '), isNull);
      expect(eta.calls, 0);
    });
  });

  group('Events.etaMinutesFor with an asynchronous estimator', () {
    test('the first read is null and does not publish while reading', () async {
      final eta = _ManualEta();
      final h = await _Harness.start(eta);
      await h.settle();
      final before = h.notifications;

      expect(h.read(), isNull);
      expect(h.notifications, before);
      expect(eta.calls, hasLength(1));
    });

    test('the value appears after completion and listeners are told', () async {
      final eta = _ManualEta();
      final h = await _Harness.start(eta);
      await h.settle();
      expect(h.read(), isNull);
      final before = h.notifications;

      eta.calls.single.answer.complete(24);
      await h.settle();

      expect(h.notifications, before + 1);
      expect(h.read(), 24);
      expect(eta.calls, hasLength(1));
    });

    test('reads while the answer is pending do not ask again', () async {
      final eta = _ManualEta();
      final h = await _Harness.start(eta);
      h.read();
      h.read();
      h.read();
      await h.settle();
      expect(eta.calls, hasLength(1));
    });

    test(
      'a null answer is kept and not asked again within 2 minutes',
      () async {
        final eta = _ManualEta();
        final h = await _Harness.start(eta);
        h.read();
        eta.calls.single.answer.complete(null);
        await h.settle();
        expect(h.read(), isNull);
        expect(eta.calls, hasLength(1));
      },
    );

    test(
      'the destination is trimmed and the mode is part of the key',
      () async {
        final eta = _ManualEta();
        final h = await _Harness.start(eta);
        h.read(location: '  Oak ');
        h.read(location: 'Oak');
        h.read(location: 'Oak', mode: TravelMode.walking);
        h.read(location: 'Elm');
        expect(
          [for (final c in eta.calls) (c.destination, c.mode)],
          [
            ('Oak', TravelMode.driving),
            ('Oak', TravelMode.walking),
            ('Elm', TravelMode.driving),
          ],
        );
        for (final c in eta.calls) {
          c.answer.complete(1);
        }
        await h.settle();
      },
    );

    test('forwards eventStart to the estimator', () async {
      final eta = _ManualEta();
      final h = await _Harness.start(eta);
      final start = DateTime.utc(2026, 11, 15, 17);
      h.read(eventStart: start);
      expect(eta.calls.single.eventStart, start);
      eta.calls.single.answer.complete(3);
      await h.settle();
    });

    test('an estimator that fails later is an unknown ETA', () async {
      final h = await _Harness.start(_ErrorEta());
      expect(h.read(), isNull);
      await h.settle();
      expect(h.read(), isNull);
    });

    test('an estimator that throws synchronously is an unknown ETA', () async {
      final h = await _Harness.start(_ThrowingEta());
      expect(h.read(), isNull);
      await h.settle();
      expect(h.read(), isNull);
    });

    test('an answer arriving after dispose is dropped quietly', () async {
      final eta = _ManualEta();
      final h = await _Harness.start(eta);
      h.read();
      h.container.dispose();
      eta.calls.single.answer.complete(5);
      await h.settle();
    });
  });

  group('Events.etaMinutesFor stale-while-revalidate', () {
    Future<_Harness> primed(_ManualEta eta, {int value = 20}) async {
      final h = await _Harness.start(eta);
      h.read();
      eta.calls.single.answer.complete(value);
      await h.settle();
      return h;
    }

    test('an answer is fresh for 2 minutes', () async {
      final eta = _ManualEta();
      final h = await primed(eta);
      h.clock.current = h.clock.current.add(const Duration(minutes: 2));
      expect(h.read(), 20);
      expect(eta.calls, hasLength(1));
    });

    test('a stale answer is served while a refresh runs', () async {
      final eta = _ManualEta();
      final h = await primed(eta);
      h.clock.current = h.clock.current.add(
        const Duration(minutes: 2, seconds: 1),
      );

      expect(h.read(), 20); // no flicker to null
      expect(eta.calls, hasLength(2));
      expect(h.read(), 20);
      expect(eta.calls, hasLength(2), reason: 'one refresh at a time');
    });

    test('a changed refresh is published', () async {
      final eta = _ManualEta();
      final h = await primed(eta);
      h.clock.current = h.clock.current.add(const Duration(minutes: 3));
      h.read();
      final before = h.notifications;

      eta.calls.last.answer.complete(31);
      await h.settle();

      expect(h.notifications, before + 1);
      expect(h.read(), 31);
    });

    test('an unchanged refresh publishes nothing', () async {
      final eta = _ManualEta();
      final h = await primed(eta);
      h.clock.current = h.clock.current.add(const Duration(minutes: 3));
      h.read();
      final before = h.notifications;

      eta.calls.last.answer.complete(20);
      await h.settle();

      expect(h.notifications, before);
      expect(h.read(), 20);
      expect(
        eta.calls,
        hasLength(2),
        reason: 'the refresh restarted the clock',
      );
    });

    test(
      'a refresh that now has no answer replaces the value with null',
      () async {
        final eta = _ManualEta();
        final h = await primed(eta);
        h.clock.current = h.clock.current.add(const Duration(minutes: 3));
        h.read();
        eta.calls.last.answer.complete(null);
        await h.settle();
        expect(h.read(), isNull);
      },
    );

    test(
      'a failed refresh is stored as unknown and fresh for 2 minutes',
      () async {
        final eta = _ManualEta();
        final h = await primed(eta);
        h.clock.current = h.clock.current.add(const Duration(minutes: 3));
        h.read();
        eta.calls.last.answer.completeError(StateError('down'));
        await h.settle();
        expect(h.read(), isNull);
        expect(eta.calls, hasLength(2));
      },
    );
  });

  group('Events.etaMinutes (per event)', () {
    CalendarEvent event({bool allDay = false, TravelMode? mode}) =>
        fixtureEvent(
          id: 'e',
          location: '10 Oak Ave',
          startsAt: allDay ? DateTime(2026, 11, 15) : fixtureDay(0, 17),
          endsAt: allDay ? DateTime(2026, 11, 16) : fixtureDay(0, 18),
          isAllDay: allDay,
          travelModeOverride: mode,
        );

    test('passes the start of a timed event', () async {
      final eta = _ManualEta();
      final h = await _Harness.start(eta);
      final e = event();
      h.events.etaMinutes(e);
      expect(eta.calls.single.destination, '10 Oak Ave');
      expect(eta.calls.single.eventStart, e.startsAt);
      eta.calls.single.answer.complete(7);
      await h.settle();
    });

    test('passes no start for an all-day event', () async {
      final eta = _ManualEta();
      final h = await _Harness.start(eta);
      h.events.etaMinutes(event(allDay: true));
      expect(eta.calls.single.eventStart, isNull);
      eta.calls.single.answer.complete(7);
      await h.settle();
    });

    test('uses the event\'s effective travel mode', () async {
      final eta = _ManualEta();
      final h = await _Harness.start(eta);
      h.events.etaMinutes(event(mode: TravelMode.cycling));
      expect(eta.calls.single.mode, TravelMode.cycling);
      eta.calls.single.answer.complete(7);
      await h.settle();
    });

    test('reads the answer once it has landed', () async {
      final eta = _ManualEta();
      final h = await _Harness.start(eta);
      final e = event();
      expect(h.events.etaMinutes(e), isNull);
      eta.calls.single.answer.complete(12);
      await h.settle();
      expect(h.events.etaMinutes(e), 12);
    });

    test('B14-T7: an event with coordinates asks by "lat, lng"', () async {
      final eta = _ManualEta();
      final h = await _Harness.start(eta);
      final e = fixtureEvent(
        id: 'e',
        location: '10 Oak Ave',
        startsAt: fixtureDay(0, 17),
        endsAt: fixtureDay(0, 18),
        latitude: 41.9,
        longitude: 12.5,
      );
      h.events.etaMinutes(e);
      expect(eta.calls.single.destination, '41.9, 12.5');
      eta.calls.single.answer.complete(7);
      await h.settle();
    });
  });

  group('Events ETA memo and refresh', () {
    Future<_Harness> primed(_ManualEta eta, {int value = 10}) async {
      final h = await _Harness.start(eta);
      await h.settle();
      h.read();
      eta.calls.single.answer.complete(value);
      await h.settle();
      expect(h.read(), value);
      return h;
    }

    test('a finished refresh keeps the visible ETA (no flicker)', () async {
      final eta = _ManualEta();
      final h = await primed(eta);

      final outcome = await h.events.refresh();
      expect(outcome, isNotNull, reason: 'the harness source is connected');

      expect(h.read(), 10, reason: 'stale value served, not null');
    });

    test('a finished refresh starts a background re-estimate', () async {
      final eta = _ManualEta();
      final h = await primed(eta);
      final asked = eta.calls.length;

      await h.events.refresh();
      expect(h.read(), 10);
      expect(eta.calls.length, asked + 1);
      expect(h.read(), 10);
      expect(eta.calls.length, asked + 1, reason: 'one re-estimate at a time');
    });

    test('a changed re-estimate notifies listeners and shows', () async {
      final eta = _ManualEta();
      final h = await primed(eta);
      await h.events.refresh();
      h.read();
      await h.settle();
      final before = h.notifications;

      eta.calls.last.answer.complete(14);
      await h.settle();

      expect(h.notifications, before + 1);
      expect(h.read(), 14);
    });

    test('an unchanged re-estimate does not notify', () async {
      final eta = _ManualEta();
      final h = await primed(eta);
      await h.events.refresh();
      h.read();
      await h.settle();
      final before = h.notifications;

      eta.calls.last.answer.complete(10);
      await h.settle();

      expect(h.notifications, before);
      expect(h.read(), 10);
    });

    test('a re-estimate that changes while reading notifies', () async {
      final eta = _SyncEta(10);
      final h = await _Harness.start(eta);
      await h.settle();
      expect(h.read(), 10);
      await h.events.refresh();
      await h.settle();
      final before = h.notifications;

      eta.minutes = 12;
      expect(h.read(), 12, reason: 'a synchronous answer is served at once');
      await h.settle();
      expect(h.notifications, greaterThan(before));
    });

    test('an estimator change clears the memo fully', () async {
      final first = _ManualEta();
      final second = _ManualEta();
      final holder = StateProvider<EtaEstimator>((_) => first);
      final container = ProviderContainer(
        overrides: dedupeOverrides([
          ...fxSettingsOverrides(settings: fxDemoSettings()),
          clockProvider.overrideWithValue(_MutableClock(eventsFixtureNow)),
          etaEstimatorProvider.overrideWith((ref) => ref.watch(holder)),
          ...fxCalendarOverrides(events: const []),
        ]),
        retry: noProviderRetry,
      );
      addTearDown(container.dispose);
      container.listen(eventsProvider, (_, _) {});
      Events events() => container.read(eventsProvider.notifier);
      int? read() =>
          events().etaMinutesFor(location: 'Oak', mode: TravelMode.driving);
      Future<void> settle() async {
        for (var i = 0; i < 6; i++) {
          await Future<void>.delayed(Duration.zero);
        }
      }

      await settle();
      read();
      first.calls.single.answer.complete(10);
      await settle();
      expect(read(), 10);

      container.read(holder.notifier).state = second;
      await settle();
      expect(read(), isNull, reason: 'cleared, not stale');
      expect(second.calls, hasLength(1));
    });
  });
}

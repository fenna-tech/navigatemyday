// Home stops over an asynchronous ETA estimator (M13-6): the stop shows no
// ETA until the estimate lands, then gets it; the event start is forwarded.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/eta/eta_estimator.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

import '../../fixtures/home_fixtures.dart';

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

  /// Answers every request seen so far (and those a republish then makes)
  /// with [minutesFor], until no new request appears.
  Future<void> answerAll(int? Function(_Call call) minutesFor) async {
    var answered = 0;
    for (var round = 0; round < 10; round++) {
      for (var i = 0; i < 6; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      if (answered == calls.length) return;
      final upTo = calls.length;
      for (var i = answered; i < upTo; i++) {
        calls[i].answer.complete(minutesFor(calls[i]));
      }
      answered = upTo;
    }
  }
}

void main() {
  group('homeStopsProvider with an asynchronous estimator', () {
    test('a stop has no ETA while its estimate is pending', () async {
      final eta = _ManualEta();
      final h = HomeHarness(events: threeStopsToday(), eta: eta);
      await h.ready();

      expect(h.ids, ['dentist', 'pharmacy', 'dinner']);
      expect(h.state.stops.map((s) => s.etaMinutes), [null, null, null]);
    });

    test('each stop gets its ETA once the estimate lands', () async {
      final eta = _ManualEta();
      final h = HomeHarness(events: threeStopsToday(), eta: eta);
      await h.ready();

      await eta.answerAll(
        (c) => switch (c.destination) {
          '123 Main St, Suite 400' => 11,
          '450 Oak Ave' => 22,
          _ => 33,
        },
      );

      expect(h.state.stops.map((s) => s.etaMinutes), [11, 22, 33]);
    });

    test('an unknown estimate stays null', () async {
      final eta = _ManualEta();
      final h = HomeHarness(events: threeStopsToday(), eta: eta);
      await h.ready();
      await eta.answerAll((_) => null);
      expect(h.state.stops.map((s) => s.etaMinutes), [null, null, null]);
    });

    test('passes each stop its address, mode and event start', () async {
      final eta = _ManualEta();
      final events = [
        todayStop(
          'walk',
          10,
          0,
          location: '  5 Elm St ',
          travelModeOverride: TravelMode.walking,
        ),
        todayStop('drive', 11, 0, location: '6 Pine St'),
      ];
      final h = HomeHarness(events: events, eta: eta);
      await h.ready();
      await eta.answerAll((_) => 5);

      final byDestination = {for (final c in eta.calls) c.destination: c};
      expect(byDestination.keys, containsAll(['5 Elm St', '6 Pine St']));
      expect(byDestination['5 Elm St']!.mode, TravelMode.walking);
      expect(byDestination['6 Pine St']!.mode, TravelMode.driving);
      expect(byDestination['5 Elm St']!.eventStart, events[0].startsAt);
      expect(byDestination['6 Pine St']!.eventStart, events[1].startsAt);
    });

    test('B14-T4: the ETA is asked by coordinates when the event has them, '
        'and the stop still shows its place name', () async {
      final eta = _ManualEta();
      final h = HomeHarness(
        events: [
          todayStop(
            'map',
            10,
            0,
            location: 'Cafe Roma',
            latitude: 41.9,
            longitude: 12.5,
          ),
          todayStop('plain', 11, 0, location: ' 6 Pine St'),
        ],
        eta: eta,
      );
      await h.ready();

      await eta.answerAll((c) => c.destination == '41.9, 12.5' ? 7 : 9);

      final destinations = [for (final c in eta.calls) c.destination];
      expect(destinations, containsAll(['41.9, 12.5', '6 Pine St']));
      expect(destinations, isNot(contains('Cafe Roma')));
      expect(h.state.stops.map((s) => s.etaMinutes), [7, 9]);
      expect(h.state.stops.first.address, 'Cafe Roma');
    });

    test('the stop list itself does not wait for the estimator', () async {
      final eta = _ManualEta();
      final h = HomeHarness(events: threeStopsToday(), eta: eta);
      await h.ready();
      expect(h.state.hasCalendarAccess, isTrue);
      expect(h.state.stops, hasLength(3));
    });
  });

  group('HomePage with an asynchronous estimator', () {
    testWidgets(
      'V-HOME-8: shows "Updating travel time…" first, then the ETA once the '
      'estimate lands',
      (tester) async {
        final eta = _ManualEta();
        final h = HomeHarness(
          events: threeStopsToday().take(2).toList(),
          eta: eta,
        );
        await pumpHome(tester, h, settle: false);

        // Pending: updating line and spinner, headline falls back to
        // "Starts at" (V-HOME-7), no ETA chip or ETA line, no row ETA badge.
        expect(find.text('Updating travel time…'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.text('Starts at 9:45 AM'), findsOneWidget);
        expect(find.text('18 min'), findsNothing);
        expect(find.text('ETA 18 min'), findsNothing);
        expect(find.text('11:00 AM'), findsOneWidget);

        await tester.runAsync(() => eta.answerAll((_) => 18));
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.text('Updating travel time…'), findsNothing);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.text('Leave by 9:27 AM'), findsOneWidget);
        expect(find.text('ETA 18 min'), findsOneWidget);
        // Hero chip and the later row's badge.
        expect(find.text('18 min'), findsNWidgets(2));
      },
    );
  });
}

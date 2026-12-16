// DirectionsDestination factories (R10: V-DIR-1, V-DIR-2, V-EV-7, V-HOME-9,
// V-HOME-15).
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/announce/announcement_text.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/features/directions/directions_destination.dart';
import 'package:navigatemyday/features/events/event_leave_by.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';

final DateTime _now = DateTime(2026, 11, 17, 9);

void main() {
  test('D1: a place is shown with the default mode, a trimmed address and '
      'leave now', () {
    final place = PlaceEntry.private(
      SavedPlace(
        id: 'p1',
        name: 'Gym',
        address: '  1 Main St  ',
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      ),
    );

    final d = DirectionsDestination.fromPlace(
      place,
      defaultMode: TravelMode.walking,
    );

    expect(d.title, 'Gym');
    expect(d.address, '1 Main St');
    expect(d.mode, TravelMode.walking);
    expect(d.target, isA<PlaceAnnounceTarget>());
    expect((d.target as PlaceAnnounceTarget).name, 'Gym');
    expect(d.leaveBy, const LeaveNow());
    expect(d.etaMinutes, isNull);
    expect(d.etaPending, isFalse);
  });

  test('P-R61: a private place carries its Google place id; an event none', () {
    final place = PlaceEntry.private(
      SavedPlace(
        id: 'p1',
        name: 'Pizza Pizza',
        address: '1150 Dundas St, London, ON N5W 3A7, Canada',
        googlePlaceId: 'ChIJ_pizza',
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      ),
    );
    expect(
      DirectionsDestination.fromPlace(
        place,
        defaultMode: TravelMode.driving,
      ).googlePlaceId,
      'ChIJ_pizza',
    );
    expect(
      DirectionsDestination.fromEvent(
        title: 'Lunch',
        address: 'Pizza Pizza, 1150 Dundas St, London, ON',
        startsAt: _now.add(const Duration(hours: 2)),
        mode: TravelMode.driving,
        now: _now,
      ).googlePlaceId,
      isNull,
    );
  });

  group('D2: fromEvent leave-by', () {
    final cases = <({String name, int? eta, DateTime start, LeaveBy? leaveBy})>[
      (
        name: 'ETA 20, start in 2 h -> leave by start - 20 min',
        eta: 20,
        start: DateTime(2026, 11, 17, 11),
        leaveBy: LeaveByAt(DateTime(2026, 11, 17, 10, 40)),
      ),
      (
        name: 'ETA 20, start in 10 min -> leave now',
        eta: 20,
        start: DateTime(2026, 11, 17, 9, 10),
        leaveBy: const LeaveNow(),
      ),
      (
        name: 'no ETA -> no leave-by',
        eta: null,
        start: DateTime(2026, 11, 17, 11),
        leaveBy: null,
      ),
    ];
    for (final c in cases) {
      test('D2: ${c.name}', () {
        final d = DirectionsDestination.fromEvent(
          title: 'Dentist',
          address: '  x  ',
          startsAt: c.start,
          mode: TravelMode.cycling,
          etaMinutes: c.eta,
          now: _now,
        );

        expect(d.leaveBy, c.leaveBy);
        expect(d.address, 'x');
        expect((d.target as EventAnnounceTarget).location, 'x');
        expect(d.mode, TravelMode.cycling);
        expect(d.etaMinutes, c.eta);
      });
    }
  });

  test('D3: a Home stop keeps every field and derives leave-by from now', () {
    final stop = HomeStop(
      eventId: 'e1',
      title: 'Pharmacy',
      address: ' 450 Oak Ave ',
      startsAt: DateTime(2026, 11, 17, 11),
      endsAt: DateTime(2026, 11, 17, 11, 30),
      travelMode: TravelMode.transit,
      etaMinutes: 24,
      etaPending: true,
    );

    final d = DirectionsDestination.fromHomeStop(stop, now: _now);

    expect(d.title, 'Pharmacy');
    expect(d.address, '450 Oak Ave');
    expect(d.mode, TravelMode.transit);
    expect(d.etaMinutes, 24);
    expect(d.etaPending, isTrue);
    expect(d.leaveBy, LeaveByAt(DateTime(2026, 11, 17, 10, 36)));
    expect(d.target, isA<EventAnnounceTarget>());
  });
}

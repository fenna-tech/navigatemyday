import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_sync_repository.dart';
import 'package:navigatemyday/data/fakes/fixed_clock.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

import '../calendars/calendar_test_support.dart';

const _google = CalendarSource.google;

void main() {
  final clock = FixedClock(DateTime(2026, 11, 15, 9));

  group('demo', () {
    test('is seeded with the storyboard sample events', () {
      final repo = FakeCalendarSyncRepository.demo(clock: clock);
      expect(repo.events.map((e) => e.id), containsAll(['sample-dentist']));
    });

    test('watchEvents serves the events of the requested calendars', () async {
      final repo = FakeCalendarSyncRepository.demo(clock: clock);
      final events = await repo.watchEvents(_google, {'google_primary'}).first;
      expect(events.every((e) => e.calendarId == 'google_primary'), isTrue);
      expect(events, isNotEmpty);
      expect(await repo.watchEvents(_google, {'nothing'}).first, isEmpty);
    });
  });

  group('FakeCalendarSyncRepository', () {
    late FakeCalendarSyncRepository repo;

    setUp(() {
      repo = FakeCalendarSyncRepository(
        events: [timedEvent('e1'), timedEvent('e2', isWritable: false)],
      );
    });

    tearDown(() => repo.dispose());

    test('refresh succeeds and records the call', () async {
      final now = DateTime.utc(2026, 11, 15, 12);
      final outcome = await repo.refresh(_google, {'cal-1'}, nowUtc: now);
      expect(outcome.isComplete, isTrue);
      expect(outcome.anySucceeded, isTrue);
      expect(outcome.lastSuccessAt, now);
      expect(await repo.lastSuccess(_google), now);
      expect(repo.refreshes.single.calendarIds, {'cal-1'});
    });

    test('refreshFailure fails every requested calendar', () async {
      repo.refreshFailure = const AppFailure.offline();
      final outcome = await repo.refresh(_google, {
        'a',
        'b',
      }, nowUtc: DateTime.utc(2026));
      expect(outcome.failures.keys.toSet(), {'a', 'b'});
      expect(outcome.anySucceeded, isFalse);
    });

    test('create assigns an id and emits', () async {
      final emissions = <int>[];
      final sub = repo
          .watchEvents(_google, {'cal-1'})
          .listen((e) => emissions.add(e.length));
      addTearDown(sub.cancel);
      await pumpEventQueue();

      final created = await repo.createEvent(_google, timedEvent('draft'));

      expect(created.valueOrNull!.id, isNot('draft'));
      await pumpEventQueue();
      expect(emissions.last, 3);
    });

    test('read-only events cannot be created, updated or deleted', () async {
      final readOnly = timedEvent('e2', isWritable: false);
      expect(
        (await repo.createEvent(_google, readOnly)).errorOrNull,
        isA<ForbiddenFailure>(),
      );
      expect(
        (await repo.updateEvent(readOnly)).errorOrNull,
        isA<ForbiddenFailure>(),
      );
      expect(
        (await repo.updateEvent(timedEvent('e2'))).errorOrNull,
        isA<ForbiddenFailure>(),
      );
      expect(
        (await repo.deleteEvent(readOnly)).errorOrNull,
        isA<ForbiddenFailure>(),
      );
    });

    test(
      'update replaces, keeps the override, and refuses a calendar move',
      () async {
        await repo.setTravelModeOverride('e1', TravelMode.walking);
        final updated = await repo.updateEvent(timedEvent('e1', title: 'New'));
        expect(updated.valueOrNull!.title, 'New');
        expect(updated.valueOrNull!.travelModeOverride, TravelMode.walking);

        final moved = await repo.updateEvent(
          timedEvent('e1', calendarId: 'other'),
        );
        expect(moved.errorOrNull, isA<BadRequestFailure>());
      },
    );

    test('delete removes the event', () async {
      await repo.deleteEvent(timedEvent('e1'));
      expect(repo.events.map((e) => e.id), ['e2']);
    });

    test('writeFailure fails every write', () async {
      repo.writeFailure = const AppFailure.offline();
      expect(
        (await repo.createEvent(_google, timedEvent('x'))).errorOrNull,
        isA<OfflineFailure>(),
      );
      expect(
        (await repo.updateEvent(timedEvent('e1'))).errorOrNull,
        isA<OfflineFailure>(),
      );
      expect(
        (await repo.deleteEvent(timedEvent('e1'))).errorOrNull,
        isA<OfflineFailure>(),
      );
    });

    test('forgetSource records the call and forgets the last sync', () async {
      await repo.refresh(_google, {
        'cal-1',
      }, nowUtc: DateTime.utc(2026, 11, 15));
      expect(await repo.lastSuccess(_google), isNotNull);

      final result = await repo.forgetSource(_google);

      expect(result.isOk, isTrue);
      expect(repo.forgotten, [_google]);
      expect(await repo.lastSuccess(_google), isNull);
    });

    test('forgetFailure fails forgetSource', () async {
      repo.forgetFailure = const AppFailure.storage();
      expect(
        (await repo.forgetSource(_google)).errorOrNull,
        isA<StorageFailure>(),
      );
    });
  });
}

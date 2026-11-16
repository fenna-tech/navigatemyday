import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/apple/eventkit_channel.dart';
import 'package:navigatemyday/data/calendars/apple/models/eventkit_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(kEventKitChannel);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];

  void answer(Future<Object?> Function(MethodCall call) handler) {
    messenger.setMockMethodCallHandler(channel, (call) {
      calls.add(call);
      return handler(call);
    });
  }

  late MethodChannelEventKitApi api;

  setUp(() {
    calls.clear();
    api = MethodChannelEventKitApi();
  });

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  Future<void> expectCode(
    Future<Object?> Function() call,
    EventKitErrorCode code,
  ) async {
    await expectLater(
      call(),
      throwsA(isA<EventKitException>().having((e) => e.code, 'code', code)),
    );
  }

  test('uses the nmd/eventkit channel name', () {
    expect(kEventKitChannel, 'nmd/eventkit');
  });

  group('authorizationStatus and requestFullAccess', () {
    test('parse every status name', () async {
      for (final status in EventKitAuthStatus.values) {
        answer((_) async => status.name);
        expect(await api.authorizationStatus(), status);
        expect(await api.requestFullAccess(), status);
      }
    });

    test('an unknown status is malformed', () async {
      answer((_) async => 'sometimes');
      await expectCode(api.authorizationStatus, EventKitErrorCode.malformed);
    });

    test('a null or non-string status is malformed', () async {
      answer((_) async => null);
      await expectCode(api.requestFullAccess, EventKitErrorCode.malformed);
      answer((_) async => 3);
      await expectCode(api.authorizationStatus, EventKitErrorCode.malformed);
    });
  });

  group('calendars', () {
    test('parses calendars', () async {
      answer(
        (_) async => [
          {
            'id': 'c1',
            'title': 'Home',
            'accountLabel': 'iCloud',
            'allowsContentModifications': true,
            'colorValue': 0xFF336699,
          },
        ],
      );
      final list = await api.calendars();
      expect(calls.single.method, 'calendars');
      expect(list.single.id, 'c1');
      expect(list.single.title, 'Home');
      expect(list.single.accountLabel, 'iCloud');
      expect(list.single.allowsContentModifications, isTrue);
      expect(list.single.colorValue, 0xFF336699);
    });

    test('an empty list is empty', () async {
      answer((_) async => <Object?>[]);
      expect(await api.calendars(), isEmpty);
    });

    test('denied from the native side', () async {
      answer((_) async => throw PlatformException(code: 'denied'));
      await expectCode(api.calendars, EventKitErrorCode.denied);
    });

    test('a calendar missing a required field is malformed', () async {
      answer(
        (_) async => [
          {'id': 'c1'},
        ],
      );
      await expectCode(api.calendars, EventKitErrorCode.malformed);
    });

    test('a non-list answer is malformed', () async {
      answer((_) async => 'nope');
      await expectCode(api.calendars, EventKitErrorCode.malformed);
      answer((_) async => null);
      await expectCode(api.calendars, EventKitErrorCode.malformed);
    });
  });

  group('events', () {
    test('sends ids and the window as epoch milliseconds', () async {
      answer((_) async => <Object?>[]);
      await api.events(
        calendarIds: ['c1', 'c2'],
        startUtc: DateTime.utc(2026, 11, 15, 8),
        endUtc: DateTime.utc(2026, 12, 16, 8),
      );
      expect(calls.single.method, 'events');
      expect(calls.single.arguments, {
        'calendarIds': ['c1', 'c2'],
        'startMs': DateTime.utc(2026, 11, 15, 8).millisecondsSinceEpoch,
        'endMs': DateTime.utc(2026, 12, 16, 8).millisecondsSinceEpoch,
      });
    });

    test('parses timed and all-day occurrences', () async {
      answer(
        (_) async => [
          {
            'eventIdentifier': 'e1',
            'calendarId': 'c1',
            'title': 'Dentist',
            'location': '1 A St',
            'isAllDay': false,
            'isRecurring': true,
            'occurrenceStartMs': 1000,
            'startMs': 1000,
            'endMs': 2000,
          },
          {
            'eventIdentifier': 'e2',
            'calendarId': 'c1',
            'title': 'Holiday',
            'isAllDay': true,
            'occurrenceStartMs': 5000,
            'startY': 2026,
            'startM': 11,
            'startD': 26,
            'endY': 2026,
            'endM': 11,
            'endD': 26,
          },
        ],
      );
      final events = await api.events(
        calendarIds: ['c1'],
        startUtc: DateTime.utc(2026, 11, 15),
        endUtc: DateTime.utc(2026, 12, 16),
      );
      expect(events, hasLength(2));
      expect(events[0].isRecurring, isTrue);
      expect(events[0].location, '1 A St');
      expect(events[1].isAllDay, isTrue);
      expect(events[1].isRecurring, isFalse);
      expect(events[1].startD, 26);
    });

    test('an event with a wrongly typed field is malformed', () async {
      answer(
        (_) async => [
          {
            'eventIdentifier': 'e1',
            'calendarId': 'c1',
            'isAllDay': 'yes',
            'occurrenceStartMs': 1000,
          },
        ],
      );
      await expectCode(
        () => api.events(
          calendarIds: ['c1'],
          startUtc: DateTime.utc(2026),
          endUtc: DateTime.utc(2027),
        ),
        EventKitErrorCode.malformed,
      );
    });
  });

  group('save', () {
    const input = EventKitEventInput(
      calendarId: 'c1',
      title: 'Dentist',
      isAllDay: false,
      startMs: 1000,
      endMs: 2000,
    );

    test('sends only the keys that have a value', () async {
      answer(
        (_) async => {
          'eventIdentifier': 'new',
          'calendarId': 'c1',
          'title': 'Dentist',
          'isAllDay': false,
          'occurrenceStartMs': 1000,
          'startMs': 1000,
          'endMs': 2000,
        },
      );
      final saved = await api.save(input);
      expect(calls.single.method, 'save');
      expect(calls.single.arguments, {
        'calendarId': 'c1',
        'title': 'Dentist',
        'isAllDay': false,
        'startMs': 1000,
        'endMs': 2000,
      });
      expect(saved.eventIdentifier, 'new');
    });

    test('readOnly, notFound and badRequest keep their meaning', () async {
      final codes = {
        'readOnly': EventKitErrorCode.readOnly,
        'notFound': EventKitErrorCode.notFound,
        'badRequest': EventKitErrorCode.badRequest,
        'failed': EventKitErrorCode.failed,
        'something-new': EventKitErrorCode.failed,
      };
      for (final entry in codes.entries) {
        answer((_) async => throw PlatformException(code: entry.key));
        await expectCode(() => api.save(input), entry.value);
      }
    });

    test('a non-map answer is malformed', () async {
      answer((_) async => 'saved');
      await expectCode(() => api.save(input), EventKitErrorCode.malformed);
    });
  });

  group('delete and defaultCalendarId', () {
    test('delete sends the occurrence only when there is one', () async {
      answer((_) async => null);
      await api.delete(eventIdentifier: 'e1');
      await api.delete(
        eventIdentifier: 'e2',
        occurrenceStartUtc: DateTime.utc(2026, 11, 20, 14),
      );
      expect(calls[0].arguments, {'eventIdentifier': 'e1'});
      expect(calls[1].arguments, {
        'eventIdentifier': 'e2',
        'occurrenceStartMs': DateTime.utc(
          2026,
          11,
          20,
          14,
        ).millisecondsSinceEpoch,
      });
    });

    test('delete reports notFound', () async {
      answer((_) async => throw PlatformException(code: 'notFound'));
      await expectCode(
        () => api.delete(eventIdentifier: 'e1'),
        EventKitErrorCode.notFound,
      );
    });

    test('defaultCalendarId is a string or null', () async {
      answer((_) async => 'c9');
      expect(await api.defaultCalendarId(), 'c9');
      answer((_) async => null);
      expect(await api.defaultCalendarId(), isNull);
      answer((_) async => 12);
      await expectCode(api.defaultCalendarId, EventKitErrorCode.malformed);
    });
  });

  test('no native handler registered is unavailable', () async {
    messenger.setMockMethodCallHandler(channel, null);
    await expectCode(api.authorizationStatus, EventKitErrorCode.unavailable);
  });
}

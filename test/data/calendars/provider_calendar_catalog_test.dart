import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/models/calendar_info.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/provider_calendar_catalog.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_provider.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';

const _info = CalendarInfo(
  id: 'cal-1',
  name: 'Personal',
  accountLabel: 'me@example.com',
  colorValue: 0xFF112233,
);

void main() {
  group('ProviderCalendarCatalog', () {
    test('lists the calendars of every provider', () async {
      final catalog = ProviderCalendarCatalog({
        CalendarSource.google: FakeCalendarProvider(
          source: CalendarSource.google,
          calendarList: [_info],
        ),
        CalendarSource.microsoft: FakeCalendarProvider(
          source: CalendarSource.microsoft,
          calendarList: [_info.copyWith(id: 'ms-1')],
        ),
      });

      final loaded = (await catalog.load()).valueOrNull!;

      expect(loaded.keys, {CalendarSource.google, CalendarSource.microsoft});
      expect(loaded[CalendarSource.google], [_info]);
      expect(loaded[CalendarSource.microsoft]!.single.id, 'ms-1');
    });

    test('a failing source is empty and does not fail the others', () async {
      final catalog = ProviderCalendarCatalog({
        CalendarSource.google: FakeCalendarProvider(
          source: CalendarSource.google,
        )..calendarsResult = const Err(AppFailure.signedOut()),
        CalendarSource.microsoft: FakeCalendarProvider(
          source: CalendarSource.microsoft,
          calendarList: [_info],
        ),
      });

      final result = await catalog.load();

      expect(result.isOk, isTrue);
      expect(result.valueOrNull![CalendarSource.google], isEmpty);
      expect(result.valueOrNull![CalendarSource.microsoft], [_info]);
    });

    test('a provider that throws is empty', () async {
      final provider = _ThrowingProvider();
      final catalog = ProviderCalendarCatalog({
        CalendarSource.google: provider,
        CalendarSource.microsoft: FakeCalendarProvider(
          source: CalendarSource.microsoft,
          calendarList: [_info],
        ),
      });
      final loaded = (await catalog.load()).valueOrNull!;
      expect(loaded[CalendarSource.google], isEmpty);
      expect(loaded[CalendarSource.microsoft], [_info]);
    });

    test('a provider without client id is empty and not asked', () async {
      final provider = FakeCalendarProvider(
        source: CalendarSource.google,
        configured: false,
        calendarList: [_info],
      );
      final loaded = (await ProviderCalendarCatalog({
        CalendarSource.google: provider,
      }).load()).valueOrNull!;
      expect(loaded[CalendarSource.google], isEmpty);
      expect(provider.calendarsCalls, 0);
    });

    test('no providers is an empty catalog', () async {
      expect((await ProviderCalendarCatalog(const {}).load()).valueOrNull, {});
    });
  });
}

class _ThrowingProvider extends FakeCalendarProvider {
  _ThrowingProvider() : super(source: CalendarSource.google);

  @override
  Future<Result<List<CalendarInfo>, AppFailure>> calendars() =>
      throw StateError('boom');
}

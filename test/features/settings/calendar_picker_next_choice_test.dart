// Unit tests for `CalendarPickerPage.nextChoice` (V-SET-10): what checking or
// unchecking a calendar in the picker does to the source's `CalendarChoice`.
//
// The default-for-new-events resolver has its own tests in
// `test/data/calendars/calendar_catalog_default_test.dart`.
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/features/settings/calendar_picker_page.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';

CalendarInfo _calendar(String id, {bool writable = true}) => CalendarInfo(
  id: id,
  name: id,
  accountLabel: 'acct',
  colorValue: 0xFF2563EB,
  isWritable: writable,
);

/// Catalog order: p, a, b, c, ro (read-only).
final List<CalendarInfo> _catalog = [
  _calendar('p'),
  _calendar('a'),
  _calendar('b'),
  _calendar('c'),
  _calendar('ro', writable: false),
];

CalendarChoice _next(CalendarChoice choice, String id, {required bool check}) =>
    CalendarPickerPage.nextChoice(choice, _catalog, id, check: check);

void main() {
  group('V-SET-10 CalendarPickerPage.nextChoice check', () {
    test('check with an empty primary makes the calendar the primary', () {
      final next = _next(const CalendarChoice(primaryId: ''), 'a', check: true);

      expect(next, const CalendarChoice(primaryId: 'a'));
    });

    test('check with an empty primary and stray extras keeps the extras but '
        'never lists the primary as an extra', () {
      final next = _next(
        const CalendarChoice(primaryId: '', extraIds: {'a', 'b'}),
        'a',
        check: true,
      );

      expect(next.primaryId, 'a');
      expect(next.extraIds, {'b'});
    });

    test('check with a primary set adds the calendar as an extra', () {
      final next = _next(
        const CalendarChoice(primaryId: 'p'),
        'b',
        check: true,
      );

      expect(next.primaryId, 'p');
      expect(next.extraIds, {'b'});
    });

    test('check keeps the existing extras', () {
      final next = _next(
        const CalendarChoice(primaryId: 'p', extraIds: {'a'}),
        'b',
        check: true,
      );

      expect(next.extraIds, {'a', 'b'});
    });

    test('check can add a read-only calendar as visible (extra)', () {
      final next = _next(
        const CalendarChoice(primaryId: 'p'),
        'ro',
        check: true,
      );

      expect(next.extraIds, {'ro'});
    });
  });

  group('V-SET-10 CalendarPickerPage.nextChoice uncheck', () {
    test('uncheck the primary promotes the first other checked calendar in '
        'catalog order and removes it from the extras', () {
      // Insertion order c, a: catalog order is a before c.
      final next = _next(
        const CalendarChoice(primaryId: 'p', extraIds: {'c', 'a'}),
        'p',
        check: false,
      );

      expect(next.primaryId, 'a');
      expect(next.extraIds, {'c'});
    });

    test('uncheck the primary skips unchecked calendars that come first', () {
      // b is before c in the catalog but is not checked.
      final next = _next(
        const CalendarChoice(primaryId: 'p', extraIds: {'c'}),
        'p',
        check: false,
      );

      expect(next, const CalendarChoice(primaryId: 'c'));
    });

    test('uncheck the last checked calendar leaves an empty primary', () {
      final next = _next(
        const CalendarChoice(primaryId: 'p'),
        'p',
        check: false,
      );

      expect(next.primaryId, '');
      expect(next.extraIds, isEmpty);
    });

    test('uncheck an extra removes it and keeps the primary', () {
      final next = _next(
        const CalendarChoice(primaryId: 'p', extraIds: {'a', 'b'}),
        'a',
        check: false,
      );

      expect(next.primaryId, 'p');
      expect(next.extraIds, {'b'});
    });

    test('uncheck a calendar that is not checked changes nothing', () {
      const choice = CalendarChoice(primaryId: 'p', extraIds: {'a'});

      expect(_next(choice, 'c', check: false), choice);
    });
  });

  group('V-SET-10 CalendarPickerPage.nextChoice purity', () {
    test('the input choice and its extras are not modified', () {
      final extras = <String>{'a', 'b'};
      final choice = CalendarChoice(primaryId: 'p', extraIds: extras);

      _next(choice, 'p', check: false);
      _next(choice, 'c', check: true);
      _next(choice, 'a', check: false);

      expect(choice.primaryId, 'p');
      expect(extras, {'a', 'b'});
    });
  });
}

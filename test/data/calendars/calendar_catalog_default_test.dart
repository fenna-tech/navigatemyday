// resolveDefaultCalendarId / defaultCalendarCandidates (V-SET-10).
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/calendar_catalog.dart';
import 'package:navigatemyday/data/calendars/models/calendar_choice.dart';

CalendarInfo _cal(String id, {bool writable = true}) => CalendarInfo(
  id: id,
  name: id,
  accountLabel: 'a@example.test',
  colorValue: 0xFF000000,
  isWritable: writable,
);

void main() {
  // Catalog order: a, b (read-only), c, d, e.
  final catalog = [
    _cal('a'),
    _cal('b', writable: false),
    _cal('c'),
    _cal('d'),
    _cal('e'),
  ];
  const choice = CalendarChoice(primaryId: 'c', extraIds: {'a', 'b', 'e'});

  String resolve({
    CalendarChoice c = choice,
    List<CalendarInfo>? cat,
    String? stored,
  }) => resolveDefaultCalendarId(
    choice: c,
    catalog: cat ?? catalog,
    storedId: stored,
  );

  group('defaultCalendarCandidates', () {
    test('checked and writable, in catalog order', () {
      final ids = defaultCalendarCandidates(
        choice: choice,
        catalog: catalog,
      ).map((c) => c.id);
      expect(ids, ['a', 'c', 'e']);
    });

    test('excludes read-only and unchecked calendars', () {
      final ids = defaultCalendarCandidates(
        choice: choice,
        catalog: catalog,
      ).map((c) => c.id);
      expect(ids, isNot(contains('b')));
      expect(ids, isNot(contains('d')));
    });

    test('the primary is a candidate even when listed last', () {
      final ids = defaultCalendarCandidates(
        choice: const CalendarChoice(primaryId: 'e', extraIds: {'a'}),
        catalog: catalog,
      ).map((c) => c.id);
      expect(ids, ['a', 'e']);
    });

    test('ids not in the catalog are ignored', () {
      final ids = defaultCalendarCandidates(
        choice: const CalendarChoice(primaryId: 'gone', extraIds: {'a'}),
        catalog: catalog,
      ).map((c) => c.id);
      expect(ids, ['a']);
    });

    test('an empty catalog or no checked calendar gives no candidates', () {
      expect(defaultCalendarCandidates(choice: choice, catalog: []), isEmpty);
      expect(
        defaultCalendarCandidates(
          choice: const CalendarChoice(primaryId: ''),
          catalog: catalog,
        ),
        isEmpty,
      );
    });
  });

  group('resolveDefaultCalendarId', () {
    test('a stored default that is checked, present and writable is kept', () {
      expect(resolve(stored: 'e'), 'e');
      expect(resolve(stored: 'c'), 'c');
    });

    test('a stored default that is unchecked becomes the first candidate', () {
      expect(resolve(stored: 'd'), 'a');
    });

    test('a stored default missing from the catalog falls back', () {
      expect(resolve(stored: 'gone'), 'a');
      // Checked but not in the catalog (a removed calendar).
      expect(
        resolve(
          c: const CalendarChoice(primaryId: 'gone', extraIds: {'c'}),
          stored: 'gone',
        ),
        'c',
      );
    });

    test('a stored default that is read-only falls back', () {
      expect(resolve(stored: 'b'), 'a');
    });

    test('the fallback follows catalog order, not primary-first', () {
      expect(resolve(stored: 'd'), 'a');
      expect(
        resolve(
          c: const CalendarChoice(primaryId: 'e', extraIds: {'c'}),
          stored: null,
        ),
        'c',
      );
    });

    test('with no writable checked calendar the result is empty', () {
      expect(
        resolve(
          c: const CalendarChoice(primaryId: 'b'),
          stored: 'b',
        ),
        '',
      );
      expect(
        resolve(
          c: const CalendarChoice(primaryId: ''),
          stored: 'a',
        ),
        '',
      );
      expect(resolve(cat: const [], stored: 'a'), '');
    });

    test('no stored default gives the first writable checked calendar', () {
      expect(resolve(stored: null), 'a');
      expect(resolve(stored: ''), 'a');
    });
  });
}

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/settings/models/app_color_scheme.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/ui/app_checkbox_row.dart';
import 'package:navigatemyday/ui/app_radio_row.dart';
import 'package:navigatemyday/ui/event_row.dart';
import 'package:navigatemyday/ui/place_row.dart';
import 'package:navigatemyday/ui/setting_row.dart';
import 'package:navigatemyday/ui/settings_toggle_row.dart';
import 'package:navigatemyday/ui/suggestion_row.dart';
import 'package:navigatemyday/ui/theme_card.dart';

import 'support/ui_harness.dart';

const _small = Size(320, 640);
const _long =
    'A rather long piece of text that keeps going and going and going';

SemanticsData _data(WidgetTester t, Finder f) =>
    t.getSemantics(f).getSemanticsData();

void main() {
  setUpAll(loadUiFonts);

  group('A11Y-GLB-7 long text wraps at 2.0 on 320', () {
    final rows = <String, Widget Function()>{
      'EventRow (events)': () => EventRow(
        title: _long,
        time: _long,
        location: _long,
        badge: const EventRowGroupBadge('Family'),
        onTap: () {},
      ),
      'EventRow (home)': () => EventRow(
        title: _long,
        time: _long,
        location: _long,
        variant: EventRowVariant.home,
        onTap: () {},
      ),
      'PlaceRow': () => PlaceRow(
        icon: AppIcons.placeHouse,
        name: _long,
        address: '$_long $_long',
        pinned: true,
        onPinChanged: (_) {},
        onTap: () {},
      ),
      'SettingRow': () => SettingRow(
        icon: AppIcons.settings,
        badgeColor: Colors.blue,
        title: _long,
        value: _long,
        onTap: () {},
      ),
      'AppRadioRow': () => AppRadioRow(
        title: _long,
        subtitle: '$_long $_long',
        selected: true,
        onTap: () {},
      ),
      'AppCheckboxRow': () => AppCheckboxRow(
        title: _long,
        subtitle: '$_long $_long',
        checked: true,
        onTap: () {},
      ),
      'SuggestionRow': () =>
          SuggestionRow(main: _long, secondary: '$_long $_long', onTap: () {}),
      'SettingsToggleRow': () => SettingsToggleRow(
        icon: AppIcons.settings,
        badgeColor: Colors.blue,
        title: _long,
        subtitle: '$_long $_long',
        value: true,
        onChanged: (_) {},
      ),
    };

    rows.forEach((name, build) {
      testWidgets('$name: wraps fully, nothing is truncated or overflows', (
        tester,
      ) async {
        await pumpUi(
          tester,
          SingleChildScrollView(child: build()),
          size: _small,
          textScale: 2.0,
          center: false,
        );
        expectNoOverflow(tester);
        final paragraphs = tester
            .renderObjectList<RenderParagraph>(
              find.descendant(
                of: find.byType(build().runtimeType),
                matching: find.byType(RichText),
              ),
            )
            .toList();
        expect(paragraphs, isNotEmpty);
        for (final p in paragraphs) {
          expect(
            p.didExceedMaxLines,
            isFalse,
            reason: 'paragraph "${p.text.toPlainText()}" was truncated',
          );
        }
        final wrapped = paragraphs.where(
          (p) => p.text.toPlainText().contains('rather long'),
        );
        expect(wrapped, isNotEmpty);
        for (final p in wrapped) {
          final tops = p
              .getBoxesForSelection(
                TextSelection(
                  baseOffset: 0,
                  extentOffset: p.text.toPlainText().length,
                ),
              )
              .map((b) => b.top.round())
              .toSet();
          expect(
            tops.length,
            greaterThan(1),
            reason: 'long text should wrap onto several lines',
          );
        }
      });
    });
  });

  group('A11Y-GLB-13 EventRow spoken labels', () {
    testWidgets('timeSemanticLabel replaces the visible time', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        EventRow(
          title: 'Dentist',
          time: '9:45–10:30',
          timeSemanticLabel: '9:45 to 10:30 AM',
          onTap: () {},
        ),
      );
      final data = _data(tester, find.byType(EventRow));
      expect(data.label, 'Dentist, 9:45 to 10:30 AM');
      expect(data.label, isNot(contains('9:45–10:30')));
      handle.dispose();
    });

    testWidgets('without timeSemanticLabel the visible time is spoken', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        EventRow(title: 'Dentist', time: '9:45', onTap: () {}),
      );
      expect(_data(tester, find.byType(EventRow)).label, 'Dentist, 9:45');
      handle.dispose();
    });

    testWidgets('EventRowEtaBadge.semanticLabel replaces the visible ETA', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        EventRow(
          title: 'Dentist',
          time: '9:45',
          badge: EventRowEtaBadge(
            modeIcon: AppIcons.car,
            label: '12 min',
            semanticLabel: '12 minutes by car',
          ),
          onTap: () {},
        ),
      );
      final label = _data(tester, find.byType(EventRow)).label;
      expect(label, contains('12 minutes by car'));
      expect(label, isNot(contains('12 min\n')));
      expect(
        label.replaceAll('12 minutes by car', ''),
        isNot(contains('12 min')),
      );
      handle.dispose();
    });

    testWidgets('EventRowGroupBadge.semanticLabel replaces the visible label', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        EventRow(
          title: 'Dentist',
          time: '9:45',
          badge: const EventRowGroupBadge(
            'Fam',
            semanticLabel: 'Shared with Family',
          ),
          onTap: () {},
        ),
      );
      final label = _data(tester, find.byType(EventRow)).label;
      expect(label, contains('Shared with Family'));
      expect(
        label.replaceAll('Shared with Family', ''),
        isNot(contains('Fam')),
      );
      handle.dispose();
    });

    testWidgets('badge without semanticLabel speaks its visible label', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        EventRow(
          title: 'Dentist',
          time: '9:45',
          badge: const EventRowGroupBadge('Family'),
          onTap: () {},
        ),
      );
      expect(
        _data(tester, find.byType(EventRow)).label,
        'Dentist, 9:45, Family',
      );
      handle.dispose();
    });
  });

  group('SettingsToggleRow semantics', () {
    testWidgets('merged label is "title\\nsubtitle" with the title once', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        SettingsToggleRow(
          title: 'Notifications',
          subtitle: 'Alerts before you leave',
          value: true,
          onChanged: (_) {},
        ),
      );
      final data = _data(tester, find.byType(SettingsToggleRow));
      expect(data.label, 'Notifications\nAlerts before you leave');
      expect(data.flagsCollection.isToggled.name, 'isTrue');
      handle.dispose();
    });

    testWidgets('title only: label is exactly the title', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        SettingsToggleRow(
          title: 'Notifications',
          value: false,
          onChanged: (_) {},
        ),
      );
      expect(
        _data(tester, find.byType(SettingsToggleRow)).label,
        'Notifications',
      );
      handle.dispose();
    });

    testWidgets('D-5.2: disabledHint only when disabled', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        const SettingsToggleRow(
          title: 'Notifications',
          value: false,
          onChanged: null,
          disabledHint: 'Needs permission',
        ),
      );
      expect(
        _data(tester, find.byType(SettingsToggleRow)).hint,
        'Needs permission',
      );
      await pumpUi(
        tester,
        SettingsToggleRow(
          title: 'Notifications',
          value: false,
          onChanged: (_) {},
          disabledHint: 'Needs permission',
        ),
      );
      expect(_data(tester, find.byType(SettingsToggleRow)).hint, '');
      handle.dispose();
    });

    testWidgets('Review B: keeps its natural height under Align(topLeft)', (
      tester,
    ) async {
      Widget row() => SettingsToggleRow(
        title: 'Notifications',
        value: true,
        onChanged: (_) {},
      );
      await pumpUi(tester, row());
      final natural = tester.getSize(find.byType(SettingsToggleRow)).height;
      await pumpUi(
        tester,
        Align(alignment: Alignment.topLeft, child: row()),
        center: false,
      );
      expect(
        tester.getSize(find.byType(SettingsToggleRow)).height,
        lessThanOrEqualTo(natural),
      );
    });
  });

  group('D-5.2 disabledHint on choice rows', () {
    testWidgets('AppRadioRow: hint only when disabled', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        const AppRadioRow(
          title: 'Earth',
          selected: false,
          onTap: null,
          disabledHint: 'Locked',
        ),
      );
      expect(_data(tester, find.bySemanticsLabel('Earth')).hint, 'Locked');
      await pumpUi(
        tester,
        AppRadioRow(
          title: 'Earth',
          selected: false,
          onTap: () {},
          disabledHint: 'Locked',
        ),
      );
      expect(_data(tester, find.bySemanticsLabel('Earth')).hint, '');
      handle.dispose();
    });

    testWidgets('AppCheckboxRow: hint only when disabled', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        const AppCheckboxRow(
          title: 'Mon',
          checked: false,
          onTap: null,
          disabledHint: 'Locked',
        ),
      );
      expect(_data(tester, find.bySemanticsLabel('Mon')).hint, 'Locked');
      await pumpUi(
        tester,
        AppCheckboxRow(
          title: 'Mon',
          checked: false,
          onTap: () {},
          disabledHint: 'Locked',
        ),
      );
      expect(_data(tester, find.bySemanticsLabel('Mon')).hint, '');
      handle.dispose();
    });
  });

  group('Disabled rows report enabled false', () {
    testWidgets('SettingRow without onTap: enabled false, no tap action', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        SettingRow(
          icon: AppIcons.settings,
          badgeColor: Colors.blue,
          title: 'Notifications',
        ),
      );
      final data = _data(tester, find.byType(SettingRow));
      expect(data.flagsCollection.isEnabled.name, 'isFalse');
      expect(data.hasAction(SemanticsAction.tap), isFalse);
      handle.dispose();
    });

    testWidgets('SettingRow with onTap: enabled true, exact label', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        SettingRow(
          icon: AppIcons.settings,
          badgeColor: Colors.blue,
          title: 'Notifications',
          value: 'On',
          onTap: () {},
        ),
      );
      final data = _data(tester, find.byType(SettingRow));
      expect(data.flagsCollection.isEnabled.name, 'isTrue');
      expect(data.label, 'Notifications');
      expect(data.value, 'On');
      handle.dispose();
    });

    testWidgets('ThemeCard without onTap: enabled false', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        const ThemeCard(
          scheme: AppColorScheme.earth,
          brightness: Brightness.light,
          label: 'Earth',
          selected: false,
          onTap: null,
        ),
      );
      final data = _data(tester, find.byType(ThemeCard));
      expect(data.flagsCollection.isEnabled.name, 'isFalse');
      expect(data.hasAction(SemanticsAction.tap), isFalse);
      handle.dispose();
    });

    testWidgets('ThemeCard with onTap: enabled true', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        ThemeCard(
          scheme: AppColorScheme.earth,
          brightness: Brightness.light,
          label: 'Earth',
          selected: true,
          onTap: () {},
        ),
      );
      expect(
        _data(tester, find.byType(ThemeCard)).flagsCollection.isEnabled.name,
        'isTrue',
      );
      handle.dispose();
    });

    testWidgets('SuggestionRow: exact merged label, enabled true', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        SuggestionRow(
          main: 'Central Park',
          secondary: 'New York, NY',
          onTap: () {},
        ),
      );
      final data = _data(tester, find.byType(SuggestionRow));
      expect(data.label, 'Central Park\nNew York, NY');
      expect(data.flagsCollection.isEnabled.name, 'isTrue');
      handle.dispose();
    });
  });
}

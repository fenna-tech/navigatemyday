import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/settings/models/app_color_scheme.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
import 'package:navigatemyday/theme/app_palette.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/ui/app_radio_row.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/ui/event_row.dart';
import 'package:navigatemyday/ui/invite_qr.dart';
import 'package:navigatemyday/ui/large_title_bar.dart';
import 'package:navigatemyday/ui/pin_button.dart';
import 'package:navigatemyday/ui/place_row.dart';
import 'package:navigatemyday/ui/setting_row.dart';
import 'package:navigatemyday/ui/theme_card.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'support/semantics_probe.dart';
import 'support/ui_harness.dart';

const _small = Size(320, 640);
const _badgeBlue = Color(0xFF3366CC);

/// Registers one test per text scale and direction on 320x640 that pumps
/// [build] inside a scroll view and expects no overflow (V-GLB-6, V-GLB-7).
void _overflowMatrix(String name, Widget Function() build) {
  for (final scale in [1.0, 1.3, 2.0]) {
    for (final dir in TextDirection.values) {
      testWidgets('$name: no overflow at scale $scale ${dir.name} on 320x640', (
        tester,
      ) async {
        await pumpUi(
          tester,
          SingleChildScrollView(child: build()),
          size: _small,
          textScale: scale,
          textDirection: dir,
          center: false,
        );
        expectNoOverflow(tester);
      });
    }
  }
}

Finder _byLabel(String label) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.label == label,
  description: 'Semantics "$label"',
);

Finder _hasInkWellTap() => find.byWidgetPredicate(
  (w) => w is InkWell && w.onTap != null,
  description: 'InkWell with onTap',
);

BoxDecoration _decorationWhere(
  WidgetTester t,
  Finder of,
  bool Function(BoxDecoration d) test,
) {
  for (final box in t.widgetList<DecoratedBox>(
    find.descendant(of: of, matching: find.byType(DecoratedBox)),
  )) {
    final d = box.decoration;
    if (d is BoxDecoration && test(d)) return d;
  }
  throw StateError('No matching DecoratedBox under $of');
}

void main() {
  setUpAll(loadUiFonts);

  group('LargeTitleBar (Figma 119:129)', () {
    testWidgets('title is a header', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        const LargeTitleBar(title: 'Settings'),
        center: false,
      );
      final data = tester
          .getSemantics(find.text('Settings'))
          .getSemanticsData();
      expect(data.flagsCollection.isHeader, isTrue);
      expect(data.label, 'Settings');
      handle.dispose();
    });

    testWidgets('back button is 48x48, labelled "Back" and calls onBack', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var backs = 0;
      await pumpUi(
        tester,
        LargeTitleBar(title: 'Places', onBack: () => backs++),
        center: false,
      );
      expect(
        tester.getSize(_byLabel('Back')),
        const Size(AppSizes.minTapTarget, AppSizes.minTapTarget),
      );
      final data = tester.getSemantics(_byLabel('Back')).getSemanticsData();
      expect(data.label, 'Back');
      expect(data.flagsCollection.isButton, isTrue);
      await tester.tap(_byLabel('Back'));
      await tester.pump();
      expect(backs, 1);
      handle.dispose();
    });

    testWidgets('without onBack there is no back button', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, const LargeTitleBar(title: 'Places'), center: false);
      expect(_byLabel('Back'), findsNothing);
      expect(find.byIcon(AppIcons.back.regular), findsNothing);
      handle.dispose();
    });

    testWidgets('back glyph mirrors under RTL and not under LTR', (
      tester,
    ) async {
      await pumpUi(
        tester,
        LargeTitleBar(title: 'Places', onBack: () {}),
        center: false,
      );
      final icon = tester.widget<Icon>(find.byIcon(AppIcons.back.regular));
      expect(icon.icon!.matchTextDirection, isTrue);
      expect(
        find.descendant(
          of: find.byIcon(AppIcons.back.regular),
          matching: find.byType(Transform),
        ),
        findsNothing,
      );

      await pumpUi(
        tester,
        LargeTitleBar(title: 'Places', onBack: () {}),
        center: false,
        textDirection: TextDirection.rtl,
      );
      final mirror = tester.widget<Transform>(
        find.descendant(
          of: find.byIcon(AppIcons.back.regular),
          matching: find.byType(Transform),
        ),
      );
      expect(mirror.transform.entry(0, 0), -1, reason: 'flipped on x');
    });

    testWidgets('back button sits at the leading edge (right in RTL)', (
      tester,
    ) async {
      await pumpUi(
        tester,
        LargeTitleBar(title: 'Places', onBack: () {}),
        center: false,
      );
      expect(tester.getTopLeft(_byLabel('Back')).dx, 0);
      await pumpUi(
        tester,
        LargeTitleBar(title: 'Places', onBack: () {}),
        center: false,
        textDirection: TextDirection.rtl,
      );
      expect(tester.getTopRight(_byLabel('Back')).dx, 393);
    });

    testWidgets('action: 48x48, label and tap', (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await pumpUi(
        tester,
        LargeTitleBar(
          title: 'Places',
          actions: [
            LargeTitleBarAction(
              icon: AppIcons.add,
              semanticLabel: 'Add place',
              onPressed: () => taps++,
            ),
          ],
        ),
        center: false,
      );
      expect(
        tester.getSize(_byLabel('Add place')),
        const Size(AppSizes.minTapTarget, AppSizes.minTapTarget),
      );
      final data = tester
          .getSemantics(_byLabel('Add place'))
          .getSemanticsData();
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.flagsCollection.isEnabled.name, 'isTrue');
      await tester.tap(_byLabel('Add place'));
      await tester.pump();
      expect(taps, 1);
      handle.dispose();
    });

    testWidgets('a disabled action is dimmed, disabled in semantics and '
        'ignores taps', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        const LargeTitleBar(
          title: 'Places',
          actions: [
            LargeTitleBarAction(
              icon: AppIcons.add,
              semanticLabel: 'Add place',
              onPressed: null,
            ),
          ],
        ),
        center: false,
      );
      final opacity = tester.widget<Opacity>(
        find.descendant(
          of: find.byType(LargeTitleBarAction),
          matching: find.byType(Opacity),
        ),
      );
      expect(opacity.opacity, AppOpacity.disabled);
      final data = tester
          .getSemantics(_byLabel('Add place'))
          .getSemanticsData();
      expect(data.flagsCollection.isEnabled.name, 'isFalse');
      expect(data.hasAction(SemanticsAction.tap), isFalse);
      handle.dispose();
    });

    testWidgets('back and action meet tap target guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        LargeTitleBar(
          title: 'Places',
          onBack: () {},
          actions: [
            LargeTitleBarAction(
              icon: AppIcons.add,
              semanticLabel: 'Add place',
              onPressed: () {},
            ),
          ],
        ),
        center: false,
      );
      await expectTapTargetGuidelines(tester);
      handle.dispose();
    });

    testWidgets('a long title wraps at scale 2.0 without overflow', (
      tester,
    ) async {
      await pumpUi(
        tester,
        const SingleChildScrollView(
          child: LargeTitleBar(title: 'Calendar accounts'),
        ),
        size: _small,
        textScale: 2.0,
        center: false,
      );
      expectNoOverflow(tester);
      final wrapped = tester.getSize(find.text('Calendar accounts')).height;
      await pumpUi(
        tester,
        const SingleChildScrollView(child: LargeTitleBar(title: 'A')),
        size: _small,
        textScale: 2.0,
        center: false,
      );
      final oneLine = tester.getSize(find.text('A')).height;
      expect(wrapped, greaterThan(oneLine), reason: 'title wraps');
    });

    _overflowMatrix(
      'LargeTitleBar with back and two actions',
      () => LargeTitleBar(
        title: 'Notification preferences',
        onBack: () {},
        actions: [
          LargeTitleBarAction(
            icon: AppIcons.add,
            semanticLabel: 'Add',
            onPressed: () {},
          ),
          LargeTitleBarAction(
            icon: AppIcons.more,
            semanticLabel: 'More',
            onPressed: () {},
          ),
        ],
      ),
    );
  });

  group('EventRow (V-EV-2, Figma 121:236)', () {
    String? sizeOrder(WidgetTester t, List<String> texts) {
      final tops = [for (final s in texts) t.getTopLeft(find.text(s)).dy];
      for (var i = 1; i < tops.length; i++) {
        if (!(tops[i] > tops[i - 1])) return '$texts tops $tops not ascending';
      }
      return null;
    }

    testWidgets('events variant stacks time, title, location', (tester) async {
      await pumpUi(
        tester,
        const EventRow(
          title: 'Standup',
          time: '09:00',
          location: 'Room 4',
          variant: EventRowVariant.events,
        ),
        center: false,
      );
      expect(sizeOrder(tester, ['09:00', 'Standup', 'Room 4']), isNull);
    });

    testWidgets('home variant stacks title, time, location', (tester) async {
      await pumpUi(
        tester,
        const EventRow(
          title: 'Standup',
          time: '09:00',
          location: 'Room 4',
          variant: EventRowVariant.home,
        ),
        center: false,
      );
      expect(sizeOrder(tester, ['Standup', '09:00', 'Room 4']), isNull);
    });

    testWidgets('location is optional', (tester) async {
      await pumpUi(
        tester,
        const EventRow(title: 'Standup', time: '09:00'),
        center: false,
      );
      expect(find.text('Standup'), findsOneWidget);
      expect(find.text('09:00'), findsOneWidget);
    });

    testWidgets('minimum height is AppSizes.rowEvent', (tester) async {
      await pumpUi(
        tester,
        const EventRow(title: 'Standup', time: '09:00'),
        center: true,
      );
      expect(
        tester.getSize(find.byType(EventRow)).height,
        greaterThanOrEqualTo(AppSizes.rowEvent),
      );
    });

    testWidgets('read-only badge shows a lock and "Read-only"', (tester) async {
      await pumpUi(
        tester,
        const EventRow(
          title: 'Standup',
          time: '09:00',
          badge: EventRowReadOnlyBadge(),
        ),
        center: false,
      );
      expect(find.text('Read-only'), findsOneWidget);
      expect(find.byIcon(AppIcons.lock.regular), findsOneWidget);
    });

    testWidgets('group badge shows the group icon and label', (tester) async {
      await pumpUi(
        tester,
        const EventRow(
          title: 'Standup',
          time: '09:00',
          badge: EventRowGroupBadge('Family'),
        ),
        center: false,
      );
      expect(find.text('Family'), findsOneWidget);
      expect(find.byIcon(AppIcons.users.regular), findsOneWidget);
    });

    testWidgets('ETA badge shows the mode icon and label', (tester) async {
      await pumpUi(
        tester,
        EventRow(
          title: 'Standup',
          time: '09:00',
          badge: EventRowEtaBadge(modeIcon: AppIcons.car, label: '12 min'),
        ),
        center: false,
      );
      expect(find.text('12 min'), findsOneWidget);
      expect(find.byIcon(AppIcons.car.regular), findsOneWidget);
    });

    testWidgets('no badge shows no lock, group or ETA content', (tester) async {
      await pumpUi(
        tester,
        const EventRow(title: 'Standup', time: '09:00'),
        center: false,
      );
      expect(find.text('Read-only'), findsNothing);
      expect(find.byIcon(AppIcons.lock.regular), findsNothing);
      expect(find.byIcon(AppIcons.users.regular), findsNothing);
    });

    testWidgets('the badge is read-only: tapping it only triggers the row', (
      tester,
    ) async {
      var taps = 0;
      await pumpUi(
        tester,
        EventRow(
          title: 'Standup',
          time: '09:00',
          badge: const EventRowReadOnlyBadge(),
          onTap: () => taps++,
        ),
        center: false,
      );
      await tester.tap(find.text('Read-only'));
      await tester.pump();
      expect(taps, 1, reason: 'badge has no own tap handler');
      expect(_hasInkWellTap(), findsOneWidget);
    });

    testWidgets('chevron shows only with onTap', (tester) async {
      await pumpUi(
        tester,
        const EventRow(title: 'Standup', time: '09:00'),
        center: false,
      );
      expect(find.byIcon(AppIcons.chevronForward.regular), findsNothing);
      await pumpUi(
        tester,
        EventRow(title: 'Standup', time: '09:00', onTap: () {}),
        center: false,
      );
      expect(find.byIcon(AppIcons.chevronForward.regular), findsOneWidget);
    });

    testWidgets('tap calls onTap', (tester) async {
      var taps = 0;
      await pumpUi(
        tester,
        EventRow(title: 'Standup', time: '09:00', onTap: () => taps++),
        center: false,
      );
      await tester.tap(find.byType(EventRow));
      await tester.pump();
      expect(taps, 1);
    });

    testWidgets('one merged semantics node, a button when tappable', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        EventRow(
          title: 'Standup',
          time: '09:00',
          location: 'Room 4',
          badge: const EventRowReadOnlyBadge(),
          onTap: () {},
        ),
        center: false,
      );
      final nodes = semanticsNodesLabelled(tester, 'Standup');
      expect(nodes, hasLength(1));
      final data = nodes.single.getSemanticsData();
      expect(data.label, 'Standup, 09:00, Room 4, Read-only');
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      expect(nodes.single.childrenCount, 0);
      handle.dispose();
    });

    testWidgets('without onTap it is not a button', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        const EventRow(title: 'Standup', time: '09:00'),
        center: false,
      );
      final data = semanticsNodesLabelled(
        tester,
        'Standup',
      ).single.getSemanticsData();
      expect(data.flagsCollection.isButton, isFalse);
      expect(data.hasAction(SemanticsAction.tap), isFalse);
      handle.dispose();
    });

    testWidgets('tappable row meets tap target guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        EventRow(title: 'Standup', time: '09:00', onTap: () {}),
        center: false,
      );
      await expectTapTargetGuidelines(tester);
      handle.dispose();
    });

    for (final variant in EventRowVariant.values) {
      _overflowMatrix(
        'EventRow ${variant.name} with long text and group badge',
        () => EventRow(
          variant: variant,
          title: 'Quarterly planning review with the whole extended team',
          time: 'Thursday 09:00 to 10:30',
          location: 'Conference Room 4, Building B, 12 Long Street, Town',
          badge: const EventRowGroupBadge('Family and friends'),
          onTap: () {},
        ),
      );
    }

    _overflowMatrix(
      'EventRow with ETA badge',
      () => EventRow(
        title: 'Dentist appointment',
        time: '14:30',
        badge: EventRowEtaBadge(modeIcon: AppIcons.car, label: '1 h 12 min'),
        onTap: () {},
      ),
    );

    _overflowMatrix(
      'EventRow with read-only badge',
      () => const EventRow(
        title: 'Dentist appointment',
        time: '14:30',
        badge: EventRowReadOnlyBadge(),
      ),
    );

    testWidgets('chevron mirrors under RTL', (tester) async {
      await pumpUi(
        tester,
        EventRow(title: 'Standup', time: '09:00', onTap: () {}),
        center: false,
        textDirection: TextDirection.rtl,
      );
      expect(
        tester
            .widget<Icon>(find.byIcon(AppIcons.chevronForward.regular))
            .icon!
            .matchTextDirection,
        isTrue,
      );
      expect(
        find.descendant(
          of: find.byIcon(AppIcons.chevronForward.regular),
          matching: find.byType(Transform),
        ),
        findsOneWidget,
      );
    });
  });

  group('PlaceRow (Figma 121:254)', () {
    testWidgets('shows name and address', (tester) async {
      await pumpUi(
        tester,
        const PlaceRow(
          icon: AppIcons.home,
          name: 'Home',
          address: '12 Long Street',
          pinned: false,
        ),
        center: false,
      );
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('12 Long Street'), findsOneWidget);
      expect(find.byIcon(AppIcons.home.regular), findsOneWidget);
    });

    testWidgets('address is optional', (tester) async {
      await pumpUi(
        tester,
        const PlaceRow(icon: AppIcons.home, name: 'Home', pinned: false),
        center: false,
      );
      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('minimum height is AppSizes.rowPlace', (tester) async {
      await pumpUi(
        tester,
        const PlaceRow(icon: AppIcons.home, name: 'Home', pinned: false),
        center: true,
      );
      expect(
        tester.getSize(find.byType(PlaceRow)).height,
        greaterThanOrEqualTo(AppSizes.rowPlace),
      );
    });

    testWidgets('pin button shows only with onPinChanged', (tester) async {
      await pumpUi(
        tester,
        const PlaceRow(icon: AppIcons.home, name: 'Home', pinned: false),
        center: false,
      );
      expect(find.byType(PinButton), findsNothing);
      await pumpUi(
        tester,
        PlaceRow(
          icon: AppIcons.home,
          name: 'Home',
          pinned: false,
          onPinChanged: (_) {},
        ),
        center: false,
      );
      expect(find.byType(PinButton), findsOneWidget);
    });

    testWidgets('pin button reflects the pinned state and place name', (
      tester,
    ) async {
      await pumpUi(
        tester,
        PlaceRow(
          icon: AppIcons.home,
          name: 'Home',
          pinned: true,
          onPinChanged: (_) {},
        ),
        center: false,
      );
      final pin = tester.widget<PinButton>(find.byType(PinButton));
      expect(pin.pinned, isTrue);
      expect(pin.placeName, 'Home');
    });

    testWidgets('chevron shows only with onTap', (tester) async {
      await pumpUi(
        tester,
        const PlaceRow(icon: AppIcons.home, name: 'Home', pinned: false),
        center: false,
      );
      expect(find.byIcon(AppIcons.chevronForward.regular), findsNothing);
      await pumpUi(
        tester,
        PlaceRow(
          icon: AppIcons.home,
          name: 'Home',
          pinned: false,
          onTap: () {},
        ),
        center: false,
      );
      expect(find.byIcon(AppIcons.chevronForward.regular), findsOneWidget);
    });

    testWidgets('tapping the row calls onTap, not onPinChanged', (
      tester,
    ) async {
      var taps = 0;
      bool? pinChange;
      await pumpUi(
        tester,
        PlaceRow(
          icon: AppIcons.home,
          name: 'Home',
          address: '12 Long Street',
          pinned: false,
          onTap: () => taps++,
          onPinChanged: (v) => pinChange = v,
        ),
        center: false,
      );
      await tester.tap(find.text('12 Long Street'));
      await tester.pump();
      expect(taps, 1);
      expect(pinChange, isNull);
    });

    testWidgets('tapping the pin calls onPinChanged(!pinned), not onTap', (
      tester,
    ) async {
      var taps = 0;
      bool? pinChange;
      await pumpUi(
        tester,
        PlaceRow(
          icon: AppIcons.home,
          name: 'Home',
          pinned: false,
          onTap: () => taps++,
          onPinChanged: (v) => pinChange = v,
        ),
        center: false,
      );
      await tester.tap(find.byType(PinButton));
      await tester.pump();
      expect(pinChange, isTrue);
      expect(taps, 0);
    });

    testWidgets('unpinning from a pinned row reports false', (tester) async {
      bool? pinChange;
      await pumpUi(
        tester,
        PlaceRow(
          icon: AppIcons.home,
          name: 'Home',
          pinned: true,
          onPinChanged: (v) => pinChange = v,
        ),
        center: false,
      );
      await tester.tap(find.byType(PinButton));
      await tester.pump();
      expect(pinChange, isFalse);
    });

    testWidgets('row body and pin are separate semantics nodes', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        PlaceRow(
          icon: AppIcons.home,
          name: 'Home',
          address: '12 Long Street',
          pinned: false,
          onTap: () {},
          onPinChanged: (_) {},
        ),
        center: false,
      );
      final body = semanticsNodesLabelled(tester, '12 Long Street').single;
      final pin = semanticsNodesLabelled(tester, 'Pin Home to Home').single;
      expect(body.id, isNot(pin.id));
      final bodyData = body.getSemanticsData();
      expect(bodyData.label, 'Home\n12 Long Street');
      expect(bodyData.label, isNot(contains('Pin to Home')));
      expect(bodyData.flagsCollection.isButton, isTrue);
      final pinData = pin.getSemanticsData();
      expect(pinData.flagsCollection.isButton, isTrue);
      expect(pinData.flagsCollection.isToggled.name, 'isFalse');
      handle.dispose();
    });

    testWidgets('semanticLabel replaces the merged name and address', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        PlaceRow(
          icon: AppIcons.home,
          name: 'Home',
          address: '12 Long Street',
          pinned: false,
          onTap: () {},
          onPinChanged: (_) {},
          semanticLabel: 'Home, 12 Long Street, Read-only',
        ),
        center: false,
      );
      final body = semanticsNodesLabelled(
        tester,
        'Home, 12 Long Street, Read-only',
      ).single;
      final data = body.getSemanticsData();
      expect(data.label, 'Home, 12 Long Street, Read-only');
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      // The pin stays its own node.
      final pin = semanticsNodesLabelled(tester, 'Pin Home to Home').single;
      expect(pin.id, isNot(body.id));
      // The default label no longer shows up on its own.
      expect(semanticsNodesLabelled(tester, 'Home\n12 Long Street'), isEmpty);
      handle.dispose();
    });

    testWidgets('semanticLabel on a row with no tap is not a button', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        const PlaceRow(
          icon: AppIcons.home,
          name: 'Home',
          pinned: false,
          semanticLabel: 'Custom label',
        ),
        center: false,
      );
      final data = semanticsNodesLabelled(
        tester,
        'Custom label',
      ).single.getSemanticsData();
      expect(data.flagsCollection.isButton, isFalse);
      handle.dispose();
    });

    group('limitLines', () {
      const name =
          'A very long place name that cannot fit on one line at all, '
          'not even on two lines at the largest text size, really';
      const address =
          'An extremely long address that cannot fit on one line at all, '
          'not even on two lines at the largest text size, really';

      Future<void> pumpLong(
        WidgetTester tester, {
        required bool limitLines,
        double scale = 1.0,
      }) => pumpUi(
        tester,
        PlaceRow(
          icon: AppIcons.home,
          name: name,
          address: address,
          pinned: false,
          limitLines: limitLines,
        ),
        size: _small,
        textScale: scale,
        center: false,
      );

      Text text(WidgetTester tester, String data) =>
          tester.widget<Text>(find.text(data));

      testWidgets('off by default: unbounded lines, no ellipsis', (
        tester,
      ) async {
        await pumpLong(tester, limitLines: false);
        for (final data in [name, address]) {
          expect(text(tester, data).maxLines, isNull);
          expect(text(tester, data).overflow, isNull);
        }
        expectNoOverflow(tester);
      });

      testWidgets('on: one line with an ellipsis below text scale 1.3', (
        tester,
      ) async {
        await pumpLong(tester, limitLines: true);
        for (final data in [name, address]) {
          expect(text(tester, data).maxLines, 1);
          expect(text(tester, data).overflow, TextOverflow.ellipsis);
        }
        expectNoOverflow(tester);
      });

      for (final scale in [1.3, 2.0]) {
        testWidgets('on: two lines with an ellipsis at text scale $scale', (
          tester,
        ) async {
          await pumpLong(tester, limitLines: true, scale: scale);
          for (final data in [name, address]) {
            expect(text(tester, data).maxLines, 2, reason: data);
            expect(text(tester, data).overflow, TextOverflow.ellipsis);
          }
          expectNoOverflow(tester);
        });
      }

      testWidgets('on: the row is shorter than the unbounded one', (
        tester,
      ) async {
        await pumpLong(tester, limitLines: false);
        final unbounded = tester.getSize(find.byType(PlaceRow)).height;
        await pumpLong(tester, limitLines: true);
        expect(
          tester.getSize(find.byType(PlaceRow)).height,
          lessThan(unbounded),
        );
      });
    });

    testWidgets('row and pin meet tap target guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        PlaceRow(
          icon: AppIcons.home,
          name: 'Home',
          address: '12 Long Street',
          pinned: true,
          onTap: () {},
          onPinChanged: (_) {},
        ),
        center: false,
      );
      expect(
        tester.getSize(find.byType(PinButton)),
        const Size(AppSizes.minTapTarget, AppSizes.minTapTarget),
      );
      await expectTapTargetGuidelines(tester);
      handle.dispose();
    });

    _overflowMatrix(
      'PlaceRow with long name, address, pin and chevron',
      () => PlaceRow(
        icon: AppIcons.briefcase,
        name: 'Community centre and public library',
        address: '1200 Long Boulevard, Building B, Floor 3, Springfield',
        pinned: true,
        onTap: () {},
        onPinChanged: (_) {},
      ),
    );
  });

  group('SettingRow (V-SET-1, Figma 121:272)', () {
    Widget row({String? value, VoidCallback? onTap}) => SettingRow(
      icon: AppIcons.appearance,
      badgeColor: _badgeBlue,
      title: 'Theme',
      value: value,
      onTap: onTap,
    );

    testWidgets('one button node: label is the title, value the value', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, row(value: 'Earth', onTap: () {}), center: false);
      final nodes = semanticsNodesLabelled(tester, 'Theme');
      expect(nodes, hasLength(1));
      final data = nodes.single.getSemanticsData();
      expect(data.label, 'Theme');
      expect(data.value, 'Earth');
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      expect(nodes.single.childrenCount, 0);
      handle.dispose();
    });

    testWidgets('tap calls onTap', (tester) async {
      var taps = 0;
      await pumpUi(
        tester,
        row(value: 'Earth', onTap: () => taps++),
        center: false,
      );
      await tester.tap(find.byType(SettingRow));
      await tester.pump();
      expect(taps, 1);
    });

    for (final scale in [1.0, 1.2]) {
      testWidgets('at text scale $scale the value is on the title line', (
        tester,
      ) async {
        await pumpUi(
          tester,
          row(value: 'Earth', onTap: () {}),
          textScale: scale,
          center: false,
        );
        final title = tester.getRect(find.text('Theme'));
        final value = tester.getRect(find.text('Earth'));
        expect(
          (title.center.dy - value.center.dy).abs(),
          lessThan(title.height / 2),
          reason: 'same dy band',
        );
        expect(value.left, greaterThan(title.right - 0.01));
      });
    }

    testWidgets('at text scale 1.3 the value is under the title', (
      tester,
    ) async {
      await pumpUi(
        tester,
        row(value: 'Earth', onTap: () {}),
        textScale: 1.3,
        center: false,
      );
      final title = tester.getRect(find.text('Theme'));
      final value = tester.getRect(find.text('Earth'));
      expect(value.top, greaterThanOrEqualTo(title.bottom - 0.01));
      expect(value.left, moreOrLessEquals(title.left));
    });

    testWidgets('value is end-aligned in the title row at 1.0', (tester) async {
      await pumpUi(tester, row(value: 'Earth', onTap: () {}), center: false);
      final value = tester.getRect(find.text('Earth'));
      final chevron = tester.getRect(
        find.byIcon(AppIcons.chevronForward.regular),
      );
      expect(value.right, lessThanOrEqualTo(chevron.left));
    });

    testWidgets('minimum height is AppSizes.rowSetting', (tester) async {
      // In a scroll view (unbounded height), as in the Settings list.
      await pumpUi(
        tester,
        SingleChildScrollView(child: row(onTap: () {})),
        center: false,
      );
      expect(
        tester.getSize(find.byType(SettingRow)).height,
        AppSizes.rowSetting,
      );
    });

    testWidgets(
      'row without a value keeps its natural height in a bounded parent',
      (tester) async {
        await pumpUi(tester, row(onTap: () {}));
        expect(
          tester.getSize(find.byType(SettingRow)).height,
          AppSizes.rowSetting,
        );
      },
    );

    testWidgets('without a value only the title shows', (tester) async {
      await pumpUi(tester, row(onTap: () {}), center: false);
      expect(find.text('Theme'), findsOneWidget);
      expect(find.byIcon(AppIcons.chevronForward.regular), findsOneWidget);
    });

    testWidgets('meets tap target guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, row(value: 'Earth', onTap: () {}), center: false);
      await expectTapTargetGuidelines(tester);
      handle.dispose();
    });

    _overflowMatrix(
      'SettingRow with long title and value',
      () => SettingRow(
        icon: AppIcons.appearance,
        badgeColor: _badgeBlue,
        title: 'Appearance and color scheme',
        value: 'Earth, follows the system setting',
        onTap: () {},
      ),
    );

    testWidgets('card: false draws no surface and keeps size and tap target', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await pumpUi(
        tester,
        SettingRow(
          icon: AppIcons.appearance,
          badgeColor: _badgeBlue,
          title: 'Theme',
          value: 'Earth',
          card: false,
          onTap: () => taps++,
        ),
        center: false,
      );
      expect(find.byKey(const ValueKey('setting-row-card')), findsNothing);
      expect(
        tester.getSize(find.byType(SettingRow)).height,
        AppSizes.rowSetting,
      );
      await tester.tap(find.byType(SettingRow));
      await tester.pump();
      expect(taps, 1);
      await expectTapTargetGuidelines(tester);
      handle.dispose();
    });

    testWidgets(
      'attention value uses the warning style and glyph; neutral has neither',
      (tester) async {
        await pumpUi(
          tester,
          SettingRow(
            icon: AppIcons.appearance,
            badgeColor: _badgeBlue,
            title: 'Calendars',
            value: 'Not connected',
            attention: true,
            onTap: () {},
          ),
          center: false,
        );
        final palette = Theme.of(tester.element(find.byType(SettingRow)))
            .extension<AppPalette>()!;
        final attention = tester.widget<Text>(find.text('Not connected'));
        expect(attention.style?.fontWeight, FontWeight.w500);
        expect(attention.style?.color, palette.warning);
        expect(
          find.byKey(const ValueKey('setting-row-attention-glyph')),
          findsOneWidget,
        );

        await pumpUi(
          tester,
          SettingRow(
            icon: AppIcons.appearance,
            badgeColor: _badgeBlue,
            title: 'Calendars',
            value: 'Checking…',
            onTap: () {},
          ),
          center: false,
        );
        final neutral = tester.widget<Text>(find.text('Checking…'));
        expect(neutral.style?.fontWeight, FontWeight.w400);
        expect(neutral.style?.color, palette.mutedForeground);
        expect(
          find.byKey(const ValueKey('setting-row-attention-glyph')),
          findsNothing,
        );
      },
    );

    testWidgets('chevron mirrors under RTL', (tester) async {
      await pumpUi(
        tester,
        row(value: 'Earth', onTap: () {}),
        center: false,
        textDirection: TextDirection.rtl,
      );
      expect(
        find.descendant(
          of: find.byIcon(AppIcons.chevronForward.regular),
          matching: find.byType(Transform),
        ),
        findsOneWidget,
      );
    });
  });

  group('AppRadioRow focusNode (a11y.md section 7)', () {
    testWidgets('a given focusNode takes focus', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await pumpUi(
        tester,
        AppRadioRow(
          title: 'Google',
          selected: true,
          onTap: () {},
          focusNode: node,
        ),
        center: false,
      );
      node.requestFocus();
      await tester.pump();
      expect(node.hasFocus, isTrue);
    });
  });

  group('ThemeCard (Figma 124:609)', () {
    Widget card(
      AppColorScheme scheme, {
      bool selected = false,
      Brightness brightness = Brightness.light,
      VoidCallback? onTap,
    }) => SizedBox(
      width: 150,
      child: ThemeCard(
        scheme: scheme,
        brightness: brightness,
        label: scheme.name,
        selected: selected,
        onTap: onTap ?? () {},
      ),
    );

    for (final brightness in Brightness.values) {
      for (final scheme in AppColorScheme.values) {
        testWidgets('${scheme.name} ${brightness.name}: preview uses that '
            "scheme's palette", (tester) async {
          await pumpUi(
            tester,
            card(scheme, brightness: brightness),
            // The card chrome uses another scheme on purpose.
            scheme: scheme == AppColorScheme.forest
                ? AppColorScheme.dusk
                : AppColorScheme.forest,
          );
          final preview = AppPalette.of(scheme, brightness);
          bool hasColor(Color c) =>
              find
                  .descendant(
                    of: find.byType(ThemeCard),
                    matching: find.byWidgetPredicate(
                      (w) =>
                          w is DecoratedBox &&
                          w.decoration is BoxDecoration &&
                          (w.decoration as BoxDecoration).color == c,
                    ),
                  )
                  .evaluate()
                  .length ==
              1;
          expect(hasColor(preview.primaryFill), isTrue, reason: 'primaryFill');
          expect(hasColor(preview.background), isTrue, reason: 'background');
        });
      }
    }

    testWidgets('selected: primary border of AppStroke.selected and a check', (
      tester,
    ) async {
      await pumpUi(tester, card(AppColorScheme.earth, selected: true));
      final palette = AppPalette.earthLight;
      final border =
          _decorationWhere(
                tester,
                find.byType(ThemeCard),
                (d) => d.border != null,
              ).border!
              as Border;
      expect(border.top.color, palette.primary);
      expect(border.top.width, AppStroke.selected);
      expect(find.byIcon(AppIcons.success.fill), findsOneWidget);
    });

    testWidgets('unselected: borderStrong hairline border and no check', (
      tester,
    ) async {
      await pumpUi(tester, card(AppColorScheme.earth));
      final palette = AppPalette.earthLight;
      final border =
          _decorationWhere(
                tester,
                find.byType(ThemeCard),
                (d) => d.border != null,
              ).border!
              as Border;
      expect(border.top.color, palette.borderStrong);
      expect(border.top.width, AppStroke.hairline);
      expect(find.byIcon(AppIcons.success.fill), findsNothing);
    });

    testWidgets('selected card in dark mode uses the dark primary', (
      tester,
    ) async {
      await pumpUi(
        tester,
        card(AppColorScheme.earth, selected: true),
        brightness: Brightness.dark,
      );
      final border =
          _decorationWhere(
                tester,
                find.byType(ThemeCard),
                (d) => d.border != null,
              ).border!
              as Border;
      expect(border.top.color, AppPalette.earthDark.primary);
    });

    testWidgets('semantics: button, selected, mutually exclusive, labelled', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, card(AppColorScheme.coast, selected: true));
      var data = tester.getSemantics(find.byType(ThemeCard)).getSemanticsData();
      expect(data.label, 'coast');
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.flagsCollection.isSelected.name, 'isTrue');
      expect(data.flagsCollection.isInMutuallyExclusiveGroup, isTrue);

      await pumpUi(tester, card(AppColorScheme.coast));
      data = tester.getSemantics(find.byType(ThemeCard)).getSemanticsData();
      expect(data.flagsCollection.isSelected.name, 'isFalse');
      expect(data.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
      handle.dispose();
    });

    testWidgets('tap calls onTap', (tester) async {
      var taps = 0;
      await pumpUi(tester, card(AppColorScheme.dusk, onTap: () => taps++));
      await tester.tap(find.byType(ThemeCard));
      await tester.pump();
      expect(taps, 1);
    });

    testWidgets('meets tap target guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpUi(tester, card(AppColorScheme.earth));
      await expectTapTargetGuidelines(tester);
      handle.dispose();
    });

    _overflowMatrix(
      'ThemeCard pair',
      () => Row(
        children: [
          Expanded(
            child: ThemeCard(
              scheme: AppColorScheme.earth,
              brightness: Brightness.light,
              label: 'Earth',
              selected: true,
              onTap: () {},
            ),
          ),
          Expanded(
            child: ThemeCard(
              scheme: AppColorScheme.forest,
              brightness: Brightness.light,
              label: 'Forest',
              selected: false,
              onTap: () {},
            ),
          ),
        ],
      ),
    );
  });

  group('InviteQr (Figma 138:4340)', () {
    testWidgets('renders a QrImageView of AppSizes.qr', (tester) async {
      await pumpUi(
        tester,
        const InviteQr(
          data: 'https://example.test/join/ABC',
          semanticLabel: 'QR',
        ),
      );
      final qr = tester.widget<QrImageView>(find.byType(QrImageView));
      expect(qr.size, AppSizes.qr);
      expect(
        tester.getSize(find.byType(QrImageView)),
        const Size(AppSizes.qr, AppSizes.qr),
      );
    });

    testWidgets('semantics is an image with the given label and no children', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpUi(
        tester,
        const InviteQr(data: 'abc', semanticLabel: 'Invite QR code'),
      );
      final node = tester.getSemantics(find.byType(InviteQr));
      final data = node.getSemanticsData();
      expect(data.label, 'Invite QR code');
      expect(data.flagsCollection.isImage, isTrue);
      expect(node.childrenCount, 0);
      handle.dispose();
    });

    forEachPalette((scheme, brightness) {
      testWidgets('tile and modules in ${scheme.name} ${brightness.name}', (
        tester,
      ) async {
        await pumpUi(
          tester,
          const InviteQr(data: 'abc', semanticLabel: 'QR'),
          scheme: scheme,
          brightness: brightness,
        );
        final p = AppPalette.of(scheme, brightness);
        final dark = brightness == Brightness.dark;
        final tile =
            tester
                    .widget<DecoratedBox>(
                      find
                          .ancestor(
                            of: find.byType(QrImageView),
                            matching: find.byType(DecoratedBox),
                          )
                          .first,
                    )
                    .decoration
                as BoxDecoration;
        expect(tile.color, dark ? p.foreground : p.surface);
        final qr = tester.widget<QrImageView>(find.byType(QrImageView));
        expect(qr.eyeStyle.color, dark ? p.background : p.foreground);
        expect(qr.dataModuleStyle.color, dark ? p.background : p.foreground);
      });
    });

    testWidgets('fits 320x640 at scale 2.0 and in RTL', (tester) async {
      await pumpUi(
        tester,
        const InviteQr(data: 'abc', semanticLabel: 'QR'),
        size: _small,
        textScale: 2.0,
        textDirection: TextDirection.rtl,
      );
      expectNoOverflow(tester);
    });
  });
}

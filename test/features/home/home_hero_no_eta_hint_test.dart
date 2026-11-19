// HomeHero's no-ETA hint (B9-R3): shown in the ETA row when there is no
// estimate, no lookup in flight, the stop has not started and location is on.
// Pumps HomeHero directly; `now` is fixed so the start-time rule is exact.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/features/events/event_time_format.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/home/widgets/home_hero.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_theme.dart';

import '../../ui/support/semantics_probe.dart';

final _l10nEn = lookupAppLocalizations(const Locale('en'));

final _now = DateTime.utc(2026, 11, 19, 15);

HomeStop _stop({
  required DateTime startsAt,
  int? etaMinutes,
  bool etaPending = false,
}) => HomeStop(
  eventId: 'dentist',
  title: 'Dentist Appointment',
  address: '123 Main St, Suite 400',
  startsAt: startsAt,
  endsAt: startsAt.add(const Duration(minutes: 45)),
  travelMode: TravelMode.driving,
  etaMinutes: etaMinutes,
  etaPending: etaPending,
);

Future<void> _pumpHero(
  WidgetTester tester,
  HomeStop stop, {
  bool locationOff = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: HomeHero(
          stop: stop,
          now: _now,
          timeFormat: EventTimeFormat(use24HourTime: false, locale: 'en_US'),
          locationOff: locationOff,
          onDirections: () {},
          onTap: () {},
        ),
      ),
    ),
  );
  // Not pumpAndSettle: the pending spinner animates forever.
  await tester.pump();
}

/// The hero's single labelled node (it starts with the overline "Next stop").
String _heroLabel(WidgetTester tester) {
  final hero = semanticsNodesWhere(
    tester,
    (_, data) => data.label.startsWith('Next stop'),
  );
  expect(hero, hasLength(1), reason: 'one labelled hero node');
  return hero.single.getSemanticsData().label;
}

void main() {
  final hint = _l10nEn.homeNoEtaHint;

  testWidgets('B9-R3: shows the hint when no ETA, not pending, future start, '
      'location on', (tester) async {
    final handle = tester.ensureSemantics();
    // Given no estimate, no lookup in flight, the stop starts in an hour, and
    // location is on.
    final stop = _stop(startsAt: _now.add(const Duration(hours: 1)));

    // When the hero is shown.
    await _pumpHero(tester, stop);

    // Then the hint is the only copy in the ETA row, with no clock icon, and
    // the spoken label ends with the hint sentence.
    expect(find.text(hint), findsOneWidget);
    expect(find.byIcon(AppIcons.clock.regular), findsNothing);
    expect(_heroLabel(tester), endsWith('$hint.'));
    handle.dispose();
  });

  testWidgets('B9-R3: no hint when an ETA is known', (tester) async {
    final handle = tester.ensureSemantics();
    // Given an estimate of 12 minutes for a stop that starts in an hour.
    final stop = _stop(
      startsAt: _now.add(const Duration(hours: 1)),
      etaMinutes: 12,
    );

    // When the hero is shown.
    await _pumpHero(tester, stop);

    // Then the hint is absent and the label does not speak it.
    expect(find.text(hint), findsNothing);
    expect(_heroLabel(tester), isNot(contains(hint)));
    handle.dispose();
  });

  testWidgets('B9-R3: no hint while pending', (tester) async {
    final handle = tester.ensureSemantics();
    // Given the first ETA lookup is in flight (no estimate yet) for a stop
    // that starts in an hour.
    final stop = _stop(
      startsAt: _now.add(const Duration(hours: 1)),
      etaPending: true,
    );

    // When the hero is shown.
    await _pumpHero(tester, stop);

    // Then the spinner row wins: the hint is absent and not spoken.
    expect(find.text(hint), findsNothing);
    expect(_heroLabel(tester), isNot(contains(hint)));
    handle.dispose();
  });

  testWidgets('B9-R3: no hint when location is off or the stop has started', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    // PARAM:suppress. Both rows have no estimate and are not pending.
    final cases = <({String name, HomeStop stop, bool locationOff})>[
      (
        name: 'location off, future start',
        stop: _stop(startsAt: _now.add(const Duration(hours: 1))),
        locationOff: true,
      ),
      (
        name: 'location on, started 10 minutes ago',
        stop: _stop(startsAt: _now.subtract(const Duration(minutes: 10))),
        locationOff: false,
      ),
    ];

    for (final c in cases) {
      // When the hero is shown for this case.
      await _pumpHero(tester, c.stop, locationOff: c.locationOff);

      // Then the hint is absent and the label does not speak it.
      expect(find.text(hint), findsNothing, reason: c.name);
      expect(_heroLabel(tester), isNot(contains(hint)), reason: c.name);
    }
    handle.dispose();
  });
}

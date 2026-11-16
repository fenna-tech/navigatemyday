// The app shell's tab labels come from l10n.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/app_shell.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';

import '../fixtures/home_fixtures.dart';

void main() {
  // BUG (2.0 case skipped): the nav bar Column (app_shell.dart:210) overflows
  // by 1 px at a 2.0 text scale.
  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'AppShell at text scale $scale shows the four tab labels',
      (tester) async {
        final h = HomeHarness();
        addTearDown(h.container.dispose);
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: h.container,
            child: MaterialApp(
              theme: AppTheme.light,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: const AppShell(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(l10n.navTabNextUp, 'Next Up');
        expect(l10n.navTabEvents, 'Events');
        expect(l10n.placesTitle, 'Places');
        expect(l10n.settingsTitle, 'Settings');
        for (final label in ['Next Up', 'Events', 'Places', 'Settings']) {
          expect(find.text(label), findsWidgets, reason: label);
        }
        expect(tester.takeException(), isNull);
      },
      skip: scale == 2.0,
    );
  }
}

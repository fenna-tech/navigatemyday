// The disconnect confirmation sheet (R11-R14, R11-R31): plain and fallback
// body, and a result of true only on "Disconnect".
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/features/settings/widgets/disconnect_calendar_account_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_button.dart';

final _l10nEn = lookupAppLocalizations(const Locale('en'));

/// Opens the sheet from a button and records every resolved result in
/// [results].
Widget _host({
  required List<bool> results,
  required String sourceName,
  String? fallbackName,
}) {
  return MaterialApp(
    theme: AppTheme.light,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: Center(
        child: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              final confirmed = await showDisconnectCalendarAccountSheet(
                context,
                sourceName: sourceName,
                fallbackName: fallbackName,
              );
              results.add(confirmed);
            },
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
}

/// The sheet's action buttons, matched by their label. Matching on the text
/// would also hit the hidden loading copy `AppButton` keeps in the tree.
Finder _action(String label) => find.byWidgetPredicate(
  (widget) => widget is AppButton && widget.label == label,
);

Future<void> _open(WidgetTester tester) async {
  // Tall enough that the Cancel action sits inside the test viewport.
  await tester.binding.setSurfaceSize(const Size(800, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'R11-R31: the plain body, the title and the confirm label show when there '
    'is no fallback',
    (tester) async {
      final results = <bool>[];
      await tester.pumpWidget(_host(results: results, sourceName: 'Google'));
      await _open(tester);

      expect(
        find.text(_l10nEn.calendarDisconnectConfirmTitle('Google')),
        findsOne,
      );
      expect(find.text(_l10nEn.calendarDisconnectConfirmBody), findsOne);
      expect(
        find.textContaining('will become your calendar source'),
        findsNothing,
      );
      expect(_action(_l10nEn.calendarDisconnect), findsOne);
      expect(find.text('Disconnect Google?'), findsOne);
    },
  );

  testWidgets(
    'R11-R31: the fallback body names the fallback source when one is given',
    (tester) async {
      final results = <bool>[];
      await tester.pumpWidget(
        _host(
          results: results,
          sourceName: 'Google',
          fallbackName: 'Microsoft',
        ),
      );
      await _open(tester);

      expect(
        find.text(_l10nEn.calendarDisconnectConfirmBodyFallback('Microsoft')),
        findsOne,
      );
      expect(find.text(_l10nEn.calendarDisconnectConfirmBody), findsNothing);
      expect(
        find.text(_l10nEn.calendarDisconnectConfirmTitle('Google')),
        findsOne,
      );
      expect(_action(_l10nEn.calendarDisconnect), findsOne);
    },
  );

  testWidgets('R11-R14: resolves true only when "Disconnect" is tapped', (
    tester,
  ) async {
    final results = <bool>[];
    await tester.pumpWidget(_host(results: results, sourceName: 'Google'));
    await _open(tester);

    await tester.tap(_action(_l10nEn.calendarDisconnect));
    await tester.pumpAndSettle();

    expect(results, [true]);
  });

  testWidgets('R11-R14: Cancel resolves false and keeps the account', (
    tester,
  ) async {
    final results = <bool>[];
    await tester.pumpWidget(_host(results: results, sourceName: 'Google'));
    await _open(tester);

    await tester.tap(_action(_l10nEn.commonCancel));
    await tester.pumpAndSettle();

    expect(results, [false]);
  });

  testWidgets('R11-R14: back resolves false', (tester) async {
    final results = <bool>[];
    await tester.pumpWidget(_host(results: results, sourceName: 'Google'));
    await _open(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(results, [false]);
  });
}

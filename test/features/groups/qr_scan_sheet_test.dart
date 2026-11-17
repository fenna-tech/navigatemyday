// The v2 QR scanner sheet (V-GR-8, A11Y-GR-7): what it returns for each kind of
// QR payload, and how the Join sheet applies the result. The rule-level
// checks (prefill without joining, denied camera, semantics) are in
// groups_v2_rules_test.dart and groups_v2_a11y_test.dart.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/features/groups/groups_hub_page.dart';
import 'package:navigatemyday/features/groups/widgets/join_group_sheet.dart';
import 'package:navigatemyday/features/groups/widgets/qr_scan_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_button.dart';

import 'support/groups_v2_harness.dart';

Finder _button(String label) =>
    find.byWidgetPredicate((w) => w is AppButton && w.label == label);

/// `testWidgets` that clears the announcer's de-duplication timers before the
/// framework checks for pending timers.
void _scanTest(String name, Future<void> Function(WidgetTester tester) body) {
  testWidgets(name, (tester) async {
    A11yAnnouncer.reset();
    try {
      await body(tester);
    } finally {
      A11yAnnouncer.reset();
    }
  });
}

void main() {
  group('QrScanSheet result', () {
    late ValueChanged<String> detect;
    QrScanResult? result;
    var closed = false;
    var pops = 0;

    Future<void> open(WidgetTester tester) async {
      result = null;
      closed = false;
      pops = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  result = await showModalBottomSheet<QrScanResult>(
                    context: ctx,
                    isScrollControlled: true,
                    builder: (_) => QrScanSheet(
                      scannerOverride: (onRaw) {
                        detect = onRaw;
                        return const SizedBox.expand();
                      },
                    ),
                  );
                  closed = true;
                },
                child: const Text('Open'),
              ),
            ),
          ),
          navigatorObservers: [_PopCounter(() => pops++)],
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
    }

    _scanTest('QrScanSheet pops the code for an invite URL', (tester) async {
      await open(tester);
      detect('https://fenna.tech/join/abc123');
      await tester.pumpAndSettle();
      expect(closed, isTrue);
      expect((result as QrScannedCode).code, 'ABC123');
    });

    _scanTest('QrScanSheet pops the code for a bare code', (tester) async {
      await open(tester);
      detect(' xk92p4 ');
      await tester.pumpAndSettle();
      expect((result as QrScannedCode).code, 'XK92P4');
    });

    _scanTest(
      'QrScanSheet shows the not-invite message for junk, stays open, then a '
      'valid scan pops',
      (tester) async {
        await open(tester);
        detect('https://evil.com/join/ABC123');
        await tester.pump();
        expect(find.text(l10n.qrScanNotInvite), findsOneWidget);
        expect(closed, isFalse);
        detect('hello there');
        await tester.pump();
        expect(closed, isFalse);
        detect('https://fenna.tech/join/ABC123');
        await tester.pumpAndSettle();
        expect(closed, isTrue);
        expect((result as QrScannedCode).code, 'ABC123');
      },
    );

    _scanTest('QrScanSheet keeps the not-invite message until the next scan', (
      tester,
    ) async {
      await open(tester);
      detect('junk!');
      await tester.pump();
      expect(find.text(l10n.qrScanNotInvite), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      expect(find.text(l10n.qrScanNotInvite), findsOneWidget);
      expect(find.text(l10n.qrScanHint), findsNothing);
    });

    _scanTest('QrScanSheet shows the hint before any scan', (tester) async {
      await open(tester);
      expect(find.text(l10n.qrScanHint), findsOneWidget);
      expect(find.text(l10n.qrScanNotInvite), findsNothing);
    });

    _scanTest('QrScanSheet returns QrManualEntry for "Enter code instead"', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(_button(l10n.qrScanEnterCode));
      await tester.pumpAndSettle();
      expect(result, isA<QrManualEntry>());
    });

    _scanTest('QrScanSheet returns null for Cancel', (tester) async {
      await open(tester);
      await tester.tap(find.text(l10n.qrScanCancel));
      await tester.pumpAndSettle();
      expect(closed, isTrue);
      expect(result, isNull);
    });

    _scanTest('QrScanSheet pops once when the same code is detected twice', (
      tester,
    ) async {
      await open(tester);
      final before = pops;
      detect('https://fenna.tech/join/ABC123');
      detect('https://fenna.tech/join/ABC123');
      await tester.pumpAndSettle();
      expect(pops - before, 1);
      expect((result as QrScannedCode).code, 'ABC123');
    });
  });

  group('Join sheet scan handling', () {
    late ValueChanged<String> detectHub;

    Future<void> openScanFromJoinSheet(WidgetTester tester) async {
      await pumpHub(tester, V2GroupsRepository());
      unawaited(
        showJoinGroupSheet(
          tester.element(find.byType(GroupsHubPage)),
          qrScannerOverride: (onRaw) {
            detectHub = onRaw;
            return const SizedBox.expand();
          },
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(_button(l10n.groupsScanQr));
      await tester.pumpAndSettle();
    }

    String codeText(WidgetTester tester) =>
        tester.widget<TextField>(find.byType(TextField)).controller!.text;

    shellTest('join sheet focuses the code field after "Enter code instead"', (
      tester,
    ) async {
      await openScanFromJoinSheet(tester);
      await tester.tap(_button(l10n.qrScanEnterCode));
      await tester.pumpAndSettle();
      expect(_button(l10n.qrScanEnterCode), findsNothing);
      expect(
        tester.widget<TextField>(find.byType(TextField)).focusNode?.hasFocus,
        isTrue,
      );
    });

    shellTest('join sheet leaves the code field unchanged after Cancel', (
      tester,
    ) async {
      await openScanFromJoinSheet(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(QrScanSheet),
          matching: find.text(l10n.qrScanCancel),
        ),
      );
      await tester.pumpAndSettle();
      expect(_button(l10n.qrScanEnterCode), findsNothing);
      expect(codeText(tester), isEmpty);
    });

    shellTest(
      'join sheet fills the code field after a non-invite then a valid scan',
      (tester) async {
        await openScanFromJoinSheet(tester);
        detectHub('https://evil.com/join/ABC123');
        await tester.pump();
        expect(_button(l10n.qrScanEnterCode), findsOneWidget);
        expect(codeText(tester), isEmpty);
        detectHub('https://fenna.tech/join/xk92p4');
        await tester.pumpAndSettle();
        expect(codeText(tester), 'XK92P4');
      },
    );
  });
}

class _PopCounter extends NavigatorObserver {
  _PopCounter(this.onPop);
  final VoidCallback onPop;
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => onPop();
}

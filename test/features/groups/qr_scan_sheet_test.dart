import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/features/groups/groups_hub_page.dart';
import 'package:navigatemyday/features/groups/widgets/qr_scan_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';

import 'support/groups_test_support.dart';

void main() {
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
                      detect = (v) {
                        onRaw(v);
                      };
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

  const notInvite = "This QR code isn't a NavigateMyDay invite.";

  testWidgets('QrScanSheet pops the code for an invite URL', (tester) async {
    await open(tester);
    detect('https://fenna.tech/join/abc123');
    await tester.pumpAndSettle();
    expect(closed, isTrue);
    expect((result as QrScannedCode).code, 'ABC123');
  });

  testWidgets('QrScanSheet pops the code for a bare code', (tester) async {
    await open(tester);
    detect(' xk92p4 ');
    await tester.pumpAndSettle();
    expect((result as QrScannedCode).code, 'XK92P4');
  });

  testWidgets(
    'QrScanSheet shows the not-invite message for junk, stays open, then a valid scan pops',
    (tester) async {
      await open(tester);
      detect('https://evil.com/join/ABC123');
      await tester.pump();
      expect(find.text(notInvite), findsOneWidget);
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

  testWidgets('QrScanSheet hides the not-invite message after a while', (
    tester,
  ) async {
    await open(tester);
    detect('junk!');
    await tester.pump();
    expect(find.text(notInvite), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    expect(find.text(notInvite), findsNothing);
  });

  testWidgets('QrScanSheet returns QrManualEntry for "Enter code instead"', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('Enter code instead'));
    await tester.pumpAndSettle();
    expect(result, isA<QrManualEntry>());
  });

  testWidgets('QrScanSheet returns null for Cancel', (tester) async {
    await open(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
    expect(result, isNull);
  });

  testWidgets('QrScanSheet pops once when the same code is detected twice', (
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

  group('GroupsHubPage scan handling', () {
    late ValueChanged<String> detectHub;

    Future<void> openHub(WidgetTester tester) async {
      await pumpGroupsApp(
        tester,
        GroupsHubPage(
          qrScannerOverride: (onRaw) {
            detectHub = onRaw;
            return const SizedBox.expand();
          },
        ),
        repo: FakeGroupsRepository(),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Scan QR code'));
      await tester.pumpAndSettle();
    }

    CupertinoTextField codeField(WidgetTester tester) =>
        tester.widget<CupertinoTextField>(find.byType(CupertinoTextField).last);

    testWidgets('hub focuses the code field after "Enter code instead"', (
      tester,
    ) async {
      await openHub(tester);
      await tester.tap(find.text('Enter code instead'));
      await tester.pumpAndSettle();
      expect(find.text('Enter code instead'), findsNothing);
      expect(codeField(tester).focusNode?.hasFocus, isTrue);
    });

    testWidgets('hub leaves the code field unchanged after Cancel', (
      tester,
    ) async {
      await openHub(tester);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Enter code instead'), findsNothing);
      expect(codeField(tester).controller!.text, isEmpty);
    });

    testWidgets(
      'hub fills the code field after a non-invite then a valid scan',
      (tester) async {
        await openHub(tester);
        detectHub('https://evil.com/join/ABC123');
        await tester.pump();
        expect(find.text('Enter code instead'), findsOneWidget);
        expect(codeField(tester).controller!.text, isEmpty);
        detectHub('https://fenna.tech/join/xk92p4');
        await tester.pumpAndSettle();
        expect(codeField(tester).controller!.text, 'XK92P4');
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

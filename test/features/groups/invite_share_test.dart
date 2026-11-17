// Sharing and copying the invite link from the v2 invite sheet (V-GR-5,
// V-GR-16, G-R29): what is handed to the share sheet, the clipboard and the QR.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/toast_controller_provider.dart';
import 'package:navigatemyday/data/fakes/sample_groups.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'support/groups_v2_harness.dart';

class _ThrowingShare extends RecordingShare {
  @override
  Future<void> shareInvite({
    required String text,
    required String subject,
    Rect? origin,
  }) async => throw Exception('no share sheet');
}

class _PendingShare extends RecordingShare {
  final Completer<void> completer = Completer<void>();

  @override
  Future<void> shareInvite({
    required String text,
    required String subject,
    Rect? origin,
  }) {
    super.shareInvite(text: text, subject: subject, origin: origin);
    return completer.future;
  }
}

Finder _button(String label) =>
    find.byWidgetPredicate((w) => w is AppButton && w.label == label);

void main() {
  final url = 'https://fenna.tech/join/$sampleGroupJoinCode';
  const groupName = 'Family Care';

  /// Opens the owner detail of the sample group and its Invite sheet.
  Future<ShellHarness> openSheet(
    WidgetTester tester, {
    RecordingShare? share,
  }) async {
    final h = await pumpDetail(
      tester,
      V2GroupsRepository(seeded: true),
      sampleGroupId,
      share: share,
    );
    await tester.tap(_button(l10n.groupsInvite));
    await tester.pumpAndSettle();
    return h;
  }

  shellTest('invite sheet Share sends the https link and group name once', (
    tester,
  ) async {
    final share = RecordingShare();
    await openSheet(tester, share: share);
    await tester.tap(_button(l10n.groupsShare));
    await tester.pump();
    expect(share.calls, hasLength(1));
    expect(share.calls.single.text, contains(url));
    expect(share.calls.single.text, contains(groupName));
    expect(share.calls.single.subject, contains(groupName));
    expect(share.calls.single.text, isNot(contains('navigatemyday://')));
    expect(share.calls.single.origin, isNotNull);
    expect(share.calls.single.origin!.isEmpty, isFalse);
  });

  shellTest('invite sheet Share shows the failure toast when sharing throws', (
    tester,
  ) async {
    final h = await openSheet(tester, share: _ThrowingShare());
    await tester.tap(_button(l10n.groupsShare));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text(l10n.inviteShareFailed), findsOneWidget);
    expect(
      h.container.read(toastControllerProvider).current?.kind,
      AppStatusKind.error,
    );
    expect(tester.takeException(), isNull);
    await drainToasts(tester);
  });

  shellTest('invite sheet Share ignores a second tap while one is pending', (
    tester,
  ) async {
    final pending = _PendingShare();
    await openSheet(tester, share: pending);
    await tester.tap(_button(l10n.groupsShare));
    await tester.pump();
    await tester.tap(_button(l10n.groupsShare));
    await tester.pump();
    expect(pending.calls, hasLength(1));
    pending.completer.complete();
    await tester.pump();
  });

  shellTest('invite sheet Copy puts the https URL on the clipboard', (
    tester,
  ) async {
    final copied = mockClipboard(tester);
    final share = RecordingShare();
    await openSheet(tester, share: share);
    await tester.tap(_button(l10n.groupsCopy));
    await tester.pump();
    expect(copied, [url]);
    expect(share.calls, isEmpty);
    await drainToasts(tester);
  });

  shellTest('invite sheet shows a QR of the https URL and no legacy link', (
    tester,
  ) async {
    await openSheet(tester);
    // QrImageView does not expose its data, so the rendered pixels of its
    // painter are compared with a reference painter for the https URL
    // (and, as a control, for another URL).
    final painter = tester
        .widgetList<CustomPaint>(
          find.descendant(
            of: find.byType(QrImageView),
            matching: find.byType(CustomPaint),
          ),
        )
        .map((c) => c.painter)
        .whereType<QrPainter>()
        .single;
    Future<List<int>> pixels(QrPainter p) async {
      final image = await p.toImage(200);
      final bytes = await image.toByteData();
      return bytes!.buffer.asUint8List().toList();
    }

    QrPainter reference(String data) => QrPainter(
      data: data,
      version: QrVersions.auto,
      gapless: painter.gapless,
      eyeStyle: painter.eyeStyle,
      dataModuleStyle: painter.dataModuleStyle,
    );

    final actual = await tester.runAsync(() => pixels(painter));
    final expected = await tester.runAsync(() => pixels(reference(url)));
    final other = await tester.runAsync(
      () => pixels(reference('https://fenna.tech/join/ZZZZZZ')),
    );
    expect(actual, expected);
    expect(actual, isNot(other));
    expect(find.textContaining('navigatemyday://'), findsNothing);
  });
}

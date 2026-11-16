import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/fakes/sample_groups.dart';
import 'package:navigatemyday/data/groups/groups_repository_provider.dart';
import 'package:navigatemyday/data/links/invite_share_service.dart';
import 'package:navigatemyday/features/groups/widgets/group_invite_members_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../fixtures/settings_fixtures.dart';

class _ThrowingShare implements InviteShareService {
  @override
  Future<void> shareInvite({
    required String text,
    required String subject,
    Rect? origin,
  }) async => throw Exception('no share sheet');
}

class _PendingShare extends _RecordingShare {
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

class _RecordingShare implements InviteShareService {
  final List<({String text, String subject, Rect? origin})> calls = [];

  @override
  Future<void> shareInvite({
    required String text,
    required String subject,
    Rect? origin,
  }) async {
    calls.add((text: text, subject: subject, origin: origin));
  }
}

void main() {
  final url = 'https://fenna.tech/join/$sampleGroupJoinCode';

  late _RecordingShare share;
  late String groupName;

  Future<void> openSheet(
    WidgetTester tester, {
    _RecordingShare? fake,
    InviteShareService? service,
  }) async {
    share = fake ?? _RecordingShare();
    final repo = FakeGroupsRepository();
    final group = repo.groups.firstWhere((g) => g.id == sampleGroupId);
    groupName = group.name;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          groupsRepositoryProvider.overrideWithValue(repo),
          inviteShareServiceProvider.overrideWithValue(service ?? share),
          ...fxSettingsOverrides(settings: fxDemoSettings()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () =>
                    GroupInviteMembersSheet.show(ctx, group: group),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets('invite sheet Share sends the https link and group name once', (
    tester,
  ) async {
    await openSheet(tester);
    await tester.tap(find.text('Share'));
    await tester.pump();
    expect(share.calls, hasLength(1));
    expect(share.calls.single.text, contains(url));
    expect(share.calls.single.text, contains(groupName));
    expect(share.calls.single.subject, contains(groupName));
    expect(share.calls.single.text, isNot(contains('navigatemyday://')));
    expect(share.calls.single.origin, isNotNull);
    expect(share.calls.single.origin!.isEmpty, isFalse);
  });

  testWidgets(
    'invite sheet Share shows the failure SnackBar when sharing throws',
    (tester) async {
      await openSheet(tester, service: _ThrowingShare());
      await tester.tap(find.text('Share'));
      await tester.pump();
      await tester.pump();
      expect(
        find.text("Couldn't open the share sheet. Use Copy link instead."),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('invite sheet Share ignores a second tap while one is pending', (
    tester,
  ) async {
    final pending = _PendingShare();
    await openSheet(tester, fake: pending);
    await tester.tap(find.text('Share'));
    await tester.pump();
    await tester.tap(find.text('Share'));
    await tester.pump();
    expect(pending.calls, hasLength(1));
    pending.completer.complete();
    await tester.pump();
  });

  testWidgets('invite sheet Copy link puts the https URL on the clipboard', (
    tester,
  ) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await openSheet(tester);
    await tester.tap(find.text('Copy link'));
    await tester.pump();
    expect(copied, [url]);
    expect(share.calls, isEmpty);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('invite sheet shows a QR of the https URL and no legacy link', (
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

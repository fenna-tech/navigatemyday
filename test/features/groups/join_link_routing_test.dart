// Invite links (https, legacy scheme, cold start, before onboarding) end on
// one Groups hub with the Join sheet open and the code prefilled, and never
// join by themselves (V-GR-18, V-NAV-19). The real app runs over fakes.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/app_router.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/data/groups/groups_repository_provider.dart';
import 'package:navigatemyday/data/links/deep_link_providers.dart';
import 'package:navigatemyday/data/links/deep_link_source.dart';
import 'package:navigatemyday/features/groups/groups_hub_page.dart';
import 'package:navigatemyday/features/onboarding/onboarding_flow.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/ui/sheet_container.dart';

import 'support/groups_v2_harness.dart';

/// Emits [uri] as soon as it is listened to, like a cold-start link.
class _ColdLinks implements DeepLinkSource {
  _ColdLinks(this.uri);
  final Uri uri;

  @override
  Stream<Uri> get links => Stream<Uri>.multi((c) {
    c.add(uri);
  });
}

const _link = 'https://fenna.tech/join/ABC123';

String _codeField(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).controller!.text;

void main() {
  late V2GroupsRepository repo;

  /// Pumps the app on `/home` (or onboarding) over a repository that counts
  /// joins.
  Future<ShellHarness> pumpApp(
    WidgetTester tester, {
    bool hasOnboarded = true,
    DeepLinkSource? links,
  }) async {
    repo = V2GroupsRepository();
    final h = ShellHarness(
      hasOnboarded: hasOnboarded,
      links: links,
      overrides: [groupsRepositoryProvider.overrideWithValue(repo)],
    );
    await h.pump(tester);
    return h;
  }

  shellTest('invite link when onboarded opens the hub with the code', (
    tester,
  ) async {
    final h = await pumpApp(tester);
    expect(find.byType(GroupsHubPage), findsNothing);
    await h.sendLink(tester, _link);
    expect(find.byType(GroupsHubPage), findsOneWidget);
    expect(h.location, AppRoutes.groups);
    expect(find.byType(SheetContainer), findsOneWidget);
    expect(_codeField(tester), 'ABC123');
    expect(h.container.read(pendingJoinCodeProvider), isNull);
  });

  shellTest('legacy scheme link opens the hub with the uppercased code', (
    tester,
  ) async {
    final h = await pumpApp(tester);
    await h.sendLink(tester, 'navigatemyday://join/abc123');
    expect(find.byType(GroupsHubPage), findsOneWidget);
    expect(_codeField(tester), 'ABC123');
  });

  shellTest('invite link never joins automatically', (tester) async {
    final h = await pumpApp(tester);
    await h.sendLink(tester, _link);
    expect(repo.joinCalls, isEmpty);
  });

  shellTest(
    'invite link while the hub is open keeps one hub and updates the field',
    (tester) async {
      final h = await pumpApp(tester);
      await h.sendLink(tester, _link);
      await h.sendLink(tester, 'https://fenna.tech/join/ZZZZ99');
      expect(find.byType(GroupsHubPage), findsOneWidget);
      expect(find.byType(SheetContainer), findsOneWidget);
      expect(_codeField(tester), 'ZZZZ99');
      expect(repo.joinCalls, isEmpty);
    },
  );

  shellTest(
    'invite link from a route above the hub pops back to the single hub',
    (tester) async {
      final h = await pumpApp(tester);
      await h.sendLink(tester, _link);
      final navigator = rootNavigatorKey.currentState!;
      unawaited(
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Dummy above hub')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Dummy above hub'), findsOneWidget);

      await h.sendLink(tester, 'https://fenna.tech/join/QQQQ77');
      expect(find.text('Dummy above hub'), findsNothing);
      expect(find.byType(GroupsHubPage), findsOneWidget);
      expect(_codeField(tester), 'QQQQ77');
    },
  );

  shellTest(
    'invite link before onboarding keeps the code, finishes onboarding, then '
    'shows the hub (V-NAV-19)',
    (tester) async {
      final h = await pumpApp(tester, hasOnboarded: false);
      expect(h.container.read(settingsNotifierProvider).hasOnboarded, isFalse);
      await h.sendLink(tester, _link);
      // Onboarding stays up with the code kept; nothing joined.
      expect(h.location, AppRoutes.onboarding);
      expect(find.byType(OnboardingFlow), findsOneWidget);
      expect(h.container.read(pendingJoinCodeProvider), 'ABC123');
      expect(find.byType(GroupsHubPage), findsNothing);

      h.settings.completeOnboarding();
      await tester.pumpAndSettle();
      expect(h.container.read(settingsNotifierProvider).hasOnboarded, isTrue);
      expect(h.location, AppRoutes.groups);
      expect(find.byType(GroupsHubPage), findsOneWidget);
      expect(_codeField(tester), 'ABC123');
      expect(repo.joinCalls, isEmpty);
    },
  );

  shellTest('a link that is not an invite changes nothing', (tester) async {
    final h = await pumpApp(tester);
    await h.sendLink(tester, 'https://fenna.tech/other/ABC123');
    await h.sendLink(tester, 'https://evil.com/join/ABC123');
    expect(find.byType(GroupsHubPage), findsNothing);
    expect(h.container.read(pendingJoinCodeProvider), isNull);
  });

  shellTest('cold-start link when onboarded opens the hub with the code', (
    tester,
  ) async {
    await pumpApp(tester, links: _ColdLinks(Uri.parse(_link)));
    expect(find.byType(GroupsHubPage), findsOneWidget);
    expect(_codeField(tester), 'ABC123');
    expect(repo.joinCalls, isEmpty);
  });

  shellTest(
    'cold-start link before onboarding keeps the code, then shows the hub '
    'once onboarding completes',
    (tester) async {
      final h = await pumpApp(
        tester,
        hasOnboarded: false,
        links: _ColdLinks(Uri.parse(_link)),
      );
      expect(h.location, AppRoutes.onboarding);
      expect(h.container.read(pendingJoinCodeProvider), 'ABC123');

      h.settings.completeOnboarding();
      await tester.pumpAndSettle();
      expect(find.byType(GroupsHubPage), findsOneWidget);
      expect(_codeField(tester), 'ABC123');
      expect(repo.joinCalls, isEmpty);
    },
  );

  shellTest(
    'invite link with a modal sheet above the hub closes it and sets the code',
    (tester) async {
      final h = await pumpApp(tester);
      await h.sendLink(tester, _link);
      // Close the Join sheet so the probe sheet is the only one.
      await tester.tap(find.text(l10n.groupsCancel).last);
      await tester.pumpAndSettle();
      final navigator = rootNavigatorKey.currentState!;
      Object? sheetResult = 'unset';
      unawaited(
        showModalBottomSheet<String>(
          context: navigator.context,
          useRootNavigator: true,
          builder: (_) => const SizedBox(height: 200, child: Text('A sheet')),
        ).then((r) => sheetResult = r),
      );
      await tester.pumpAndSettle();
      expect(find.text('A sheet'), findsOneWidget);

      await h.sendLink(tester, 'https://fenna.tech/join/MODAL9');
      expect(find.text('A sheet'), findsNothing);
      expect(sheetResult, isNull);
      expect(find.byType(GroupsHubPage), findsOneWidget);
      expect(_codeField(tester), 'MODAL9');
    },
  );

  shellTest(
    'invite link with a non-hub route on top and no hub pushes exactly one hub',
    (tester) async {
      final h = await pumpApp(tester);
      final navigator = rootNavigatorKey.currentState!;
      unawaited(
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Dummy page')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(GroupsHubPage), findsNothing);

      await h.sendLink(tester, _link);
      expect(find.byType(GroupsHubPage), findsOneWidget);
      expect(_codeField(tester), 'ABC123');
    },
  );
}

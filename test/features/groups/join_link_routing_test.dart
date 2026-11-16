import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_catalog.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/fakes/fake_secure_store.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/groups_repository_provider.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/links/deep_link_providers.dart';
import 'package:navigatemyday/data/links/deep_link_source.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/storage/secure_store_provider.dart';
import 'package:navigatemyday/features/groups/groups_hub_page.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/main.dart';

import '../../fixtures/settings_fixtures.dart';

class _FakeLinks implements DeepLinkSource {
  final StreamController<Uri> controller = StreamController<Uri>.broadcast();

  @override
  Stream<Uri> get links => controller.stream;
}

/// Emits [uri] as soon as it is listened to, like a cold-start link.
class _ColdLinks implements DeepLinkSource {
  _ColdLinks(this.uri);
  final Uri uri;

  @override
  Stream<Uri> get links => Stream<Uri>.multi((c) {
    c.add(uri);
  });
}

class _CountingGroups extends FakeGroupsRepository {
  _CountingGroups() : super.empty();

  int joinCalls = 0;

  @override
  Future<Result<SharedGroup, AppFailure>> joinGroup({
    required String code,
    bool asViewer = false,
  }) {
    joinCalls++;
    return super.joinGroup(code: code, asViewer: asViewer);
  }
}

void main() {
  late _FakeLinks links;
  late _CountingGroups repo;
  late ProviderContainer container;

  Future<void> pumpApp(
    WidgetTester tester, {
    bool hasOnboarded = true,
    DeepLinkSource? source,
  }) async {
    GroupsHubPage.resetColdStartForTest();
    links = _FakeLinks();
    repo = _CountingGroups();
    addTearDown(links.controller.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...fxSettingsOverrides(
            settings: fxDemoSettings(hasOnboarded: hasOnboarded),
            catalog: FakeCalendarCatalog.empty(),
          ),
          secureStoreProvider.overrideWithValue(FakeSecureStore()),
          deepLinkSourceProvider.overrideWithValue(source ?? links),
          groupsRepositoryProvider.overrideWithValue(repo),
        ],
        child: const NavigateMyDayApp(),
      ),
    );
    container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> send(WidgetTester tester, String url) async {
    links.controller.add(Uri.parse(url));
    await tester.pumpAndSettle();
  }

  String codeField(WidgetTester tester) => tester
      .widget<CupertinoTextField>(find.byType(CupertinoTextField))
      .controller!
      .text;

  const link = 'https://fenna.tech/join/ABC123';

  testWidgets('invite link when onboarded opens the hub with the code', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.byType(GroupsHubPage), findsNothing);
    await send(tester, link);
    expect(find.byType(GroupsHubPage), findsOneWidget);
    expect(codeField(tester), 'ABC123');
    expect(container.read(pendingJoinCodeProvider), isNull);
  });

  testWidgets('legacy scheme link opens the hub with the uppercased code', (
    tester,
  ) async {
    await pumpApp(tester);
    await send(tester, 'navigatemyday://join/abc123');
    expect(find.byType(GroupsHubPage), findsOneWidget);
    expect(codeField(tester), 'ABC123');
  });

  testWidgets('invite link never joins automatically', (tester) async {
    await pumpApp(tester);
    await send(tester, link);
    expect(repo.joinCalls, 0);
  });

  testWidgets(
    'invite link while the hub is open keeps one hub and updates the field',
    (tester) async {
      await pumpApp(tester);
      await send(tester, link);
      await send(tester, 'https://fenna.tech/join/ZZZZ99');
      expect(find.byType(GroupsHubPage), findsOneWidget);
      expect(codeField(tester), 'ZZZZ99');
      expect(repo.joinCalls, 0);
    },
  );

  testWidgets(
    'invite link from a route above the hub pops back to the single hub',
    (tester) async {
      await pumpApp(tester);
      await send(tester, link);
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Dummy above hub')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Dummy above hub'), findsOneWidget);

      await send(tester, 'https://fenna.tech/join/QQQQ77');
      expect(find.text('Dummy above hub'), findsNothing);
      expect(find.byType(GroupsHubPage), findsOneWidget);
      expect(codeField(tester), 'QQQQ77');
    },
  );

  testWidgets('invite link before onboarding completes it and shows the hub', (
    tester,
  ) async {
    await pumpApp(tester, hasOnboarded: false);
    expect(container.read(settingsNotifierProvider).hasOnboarded, isFalse);
    await send(tester, link);
    expect(container.read(settingsNotifierProvider).hasOnboarded, isTrue);
    expect(find.byType(GroupsHubPage), findsOneWidget);
    expect(codeField(tester), 'ABC123');
    expect(repo.joinCalls, 0);
  });

  testWidgets('a link that is not an invite changes nothing', (tester) async {
    await pumpApp(tester);
    await send(tester, 'https://fenna.tech/other/ABC123');
    await send(tester, 'https://evil.com/join/ABC123');
    expect(find.byType(GroupsHubPage), findsNothing);
    expect(container.read(pendingJoinCodeProvider), isNull);
  });

  testWidgets('cold-start link when onboarded opens the hub with the code', (
    tester,
  ) async {
    await pumpApp(tester, source: _ColdLinks(Uri.parse(link)));
    expect(find.byType(GroupsHubPage), findsOneWidget);
    expect(codeField(tester), 'ABC123');
    expect(repo.joinCalls, 0);
  });

  testWidgets(
    'cold-start link before onboarding completes it and shows the hub',
    (tester) async {
      await pumpApp(
        tester,
        hasOnboarded: false,
        source: _ColdLinks(Uri.parse(link)),
      );
      expect(container.read(settingsNotifierProvider).hasOnboarded, isTrue);
      expect(find.byType(GroupsHubPage), findsOneWidget);
      expect(codeField(tester), 'ABC123');
    },
  );

  testWidgets(
    'invite link with a modal sheet above the hub closes it and sets the code',
    (tester) async {
      await pumpApp(tester);
      await send(tester, link);
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      Object? sheetResult = 'unset';
      unawaited(
        showModalBottomSheet<String>(
          context: navigator.context,
          builder: (_) => const SizedBox(height: 200, child: Text('A sheet')),
        ).then((r) => sheetResult = r),
      );
      await tester.pumpAndSettle();
      expect(find.text('A sheet'), findsOneWidget);

      await send(tester, 'https://fenna.tech/join/MODAL9');
      expect(find.text('A sheet'), findsNothing);
      expect(sheetResult, isNull);
      expect(find.byType(GroupsHubPage), findsOneWidget);
      expect(codeField(tester), 'MODAL9');
    },
  );

  testWidgets(
    'invite link with a non-hub route on top and no hub pushes exactly one hub',
    (tester) async {
      await pumpApp(tester);
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Dummy page')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(GroupsHubPage), findsNothing);

      await send(tester, link);
      expect(find.byType(GroupsHubPage), findsOneWidget);
      expect(codeField(tester), 'ABC123');
    },
  );
}

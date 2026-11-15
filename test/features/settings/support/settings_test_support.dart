// Shared helpers for the Settings and onboarding rule tests (M7).
//
// No real network: the Groups repository is always the in-memory fake.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_groups_repository.dart';
import 'package:navigatemyday/data/groups/groups_repository_provider.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';

/// A localized, themed `MaterialApp` around [child].
Widget settingsTestApp(Widget child, {ThemeData? theme}) {
  return MaterialApp(
    theme: theme ?? AppTheme.light,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  );
}

/// [settingsTestApp] inside a `ProviderScope` with an empty in-memory Groups
/// repository unless [overrides] are supplied.
Widget scopedSettingsTestApp(Widget child, {List<Override>? overrides}) {
  return ProviderScope(
    overrides:
        overrides ??
        [
          groupsRepositoryProvider.overrideWithValue(
            FakeGroupsRepository.empty(),
          ),
        ],
    child: settingsTestApp(child),
  );
}

/// Tall enough that every row of a long `ListView` is built.
Future<void> useTallSurface(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(800, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

/// Fails with a pointer to the missing M7 API. Used as the body of target
/// tests that cannot compile against today's code (they are always skipped).
Never targetNotBuildable(String what) =>
    fail('M7 target not buildable against current code: $what');

/// The switch in the row titled [title] (nearest enclosing `Row`).
Finder switchInRow(String title) => find.descendant(
  of: find.ancestor(of: find.text(title), matching: find.byType(Row)).first,
  matching: find.byType(CupertinoSwitch),
);

/// A skipped widget test with a string skip reason (`testWidgets` only takes
/// a bool). Reported as `<description> (target)`.
void skippedWidgetTest(
  String description,
  WidgetTesterCallback body, {
  required String skip,
}) {
  group(description, () {
    testWidgets('(target)', body);
  }, skip: skip);
}

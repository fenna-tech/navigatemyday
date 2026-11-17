import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/fakes/fake_settings_repository.dart';
import 'package:navigatemyday/data/settings/settings_repository_provider.dart';
import 'package:navigatemyday/features/settings/appearance_page.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';

import '../../fixtures/settings_fixtures.dart';
import 'support/settings_test_support.dart';

/// Pumps the Appearance page over [t] and a fake repository [repo].
Future<void> _pumpPage(WidgetTester tester, TestSettings t) async {
  await tester.binding.setSurfaceSize(const Size(800, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(t.app(const AppearancePage()));
}

/// Replicates the theme lines of `NavigateMyDayApp.build` in `lib/main.dart`
/// (the real root widget pulls in the whole app shell, which needs many more
/// fakes than this test is about).
class _ThemeHarness extends ConsumerWidget {
  const _ThemeHarness({required this.themeMode, required this.onPalette});

  final ThemeMode themeMode;
  final void Function(AppPalette?) onPalette;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsNotifierProvider);
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.build(settings.colorScheme, Brightness.light),
      darkTheme: AppTheme.build(settings.colorScheme, Brightness.dark),
      themeMode: themeMode,
      home: Builder(
        builder: (context) {
          onPalette(Theme.of(context).extension<AppPalette>());
          return const SizedBox();
        },
      ),
    );
  }
}

void main() {
  late FakeSettingsRepository repo;
  late TestSettings t;

  setUp(() {
    repo = FakeSettingsRepository(stored: fxDemoSettings());
    t = TestSettings(
      overrides: [settingsRepositoryProvider.overrideWithValue(repo)],
    );
  });

  group('Colour scheme picker', () {
    testWidgets('shows four segments with Earth selected by default', (
      tester,
    ) async {
      await _pumpPage(tester, t);

      for (final label in ['Earth', 'Forest', 'Coast', 'Dusk']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(t.state.colorScheme, AppColorScheme.earth);
    });

    testWidgets('tapping Dusk updates the setting and saves it', (
      tester,
    ) async {
      await _pumpPage(tester, t);

      await tester.tap(find.text('Dusk'));
      await tester.pumpAndSettle();

      expect(t.state.colorScheme, AppColorScheme.dusk);
      expect(repo.saved, isNotEmpty);
      expect(repo.saved.last.colorScheme, AppColorScheme.dusk);
    });

    // V-SET-14 / A11Y-SET-3: the old "Color scheme" segmented label became
    // the "Color theme" radio group of four theme cards.
    testWidgets('the four cards are one radio group labelled "Color theme"', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pumpPage(tester, t);

      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.label == 'Color theme' &&
              w.properties.role == SemanticsRole.radioGroup,
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    for (final (mode, expected) in [
      (ThemeMode.light, AppPalette.forestLight),
      (ThemeMode.dark, AppPalette.forestDark),
    ]) {
      testWidgets('switching to forest gives the ${mode.name} forest palette', (
        tester,
      ) async {
        AppPalette? seen;
        await tester.pumpWidget(
          t.scope(_ThemeHarness(themeMode: mode, onPalette: (p) => seen = p)),
        );
        expect(
          seen,
          mode == ThemeMode.light
              ? AppPalette.earthLight
              : AppPalette.earthDark,
        );

        t.notifier.setColorScheme(AppColorScheme.forest);
        await tester.pumpAndSettle();

        expect(seen, expected);
      });
    }
  });
}

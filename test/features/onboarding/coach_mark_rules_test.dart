// Rule tests for the one-time Home coach mark (docs/design/v2/spec.md section
// 8.3: V-ONB-9, V-ONB-16; docs/design/v2/a11y.md: A11Y-ONB-9, A11Y-NAV-6).
//
// The real `NavigateMyDayApp` runs over fakes (test/app/support/shell_harness
// .dart). `ShellHarness` starts with `coachMarkSeen: true`; these tests opt in
// with `coachMarkSeen: false`. Time is the test clock.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/data/fakes/fake_settings_repository.dart';
import 'package:navigatemyday/data/settings/settings_repository_provider.dart';
import 'package:navigatemyday/features/onboarding/coach_mark.dart';
import 'package:navigatemyday/features/onboarding/coach_mark_host.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/ui/nav_pill.dart';

import '../../app/support/shell_harness.dart';
import '../../ui/support/semantics_probe.dart';

final AppLocalizations _l10n = lookupAppLocalizations(const Locale('en'));

/// Finder of the bubble.
Finder get _mark => find.byType(CoachMark);

/// The "Got it" button inside the bubble.
Finder get _gotIt => find.descendant(
  of: _mark,
  matching: find.widgetWithText(AppButton, _l10n.coachMarkGotIt),
);

/// The `visible` flag the shell passes to the pill (false = auto-hidden).
bool _pillShown(WidgetTester tester) =>
    tester.widget<NavPill>(pillFinder).visible;

bool _seen(ShellHarness h) =>
    h.container.read(settingsNotifierProvider).coachMarkSeen;

/// `coachMarkSeen` as the settings repository stores it.
bool? _storedSeen(ShellHarness h) => (h.container.read(
  settingsRepositoryProvider,
) as FakeSettingsRepository).stored?.coachMarkSeen;

void _setAccessibleNavigation(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(accessibleNavigation: true);
}

/// A harness for a fresh, onboarded install that has not seen the mark.
ShellHarness _fresh({
  bool alwaysShowNavigation = false,
  bool assistedCare = false,
  bool showPageBar = false,
}) => ShellHarness(
  coachMarkSeen: false,
  alwaysShowNavigation: alwaysShowNavigation,
  assistedCare: assistedCare,
  showPageBar: showPageBar,
);

void main() {
  setUp(A11yAnnouncer.reset);

  group('V-ONB-9 when the coach mark shows', () {
    shellTest('V-ONB-9: a fresh onboarded install sees it on Home, with its '
        'title, hint and Got it', (tester) async {
      final h = _fresh();
      await h.pump(tester);
      expect(_mark, findsOneWidget);
      expect(find.text(_l10n.coachMarkTitle), findsOneWidget);
      expect(find.text(_l10n.coachMarkHint), findsOneWidget);
      expect(_gotIt, findsOneWidget);
      expect(_seen(h), isFalse, reason: 'showing does not mark it seen');
    });

    shellTest('V-ONB-9: finishing onboarding on a fresh install lands on Home '
        'with the coach mark', (tester) async {
      final h = ShellHarness(hasOnboarded: false, coachMarkSeen: false);
      await h.pump(tester);
      expect(h.location, AppRoutes.onboarding);
      expect(_mark, findsNothing);
      h.settings.completeOnboarding();
      await tester.pumpAndSettle();
      expect(h.location, AppRoutes.home);
      expect(_mark, findsOneWidget);
    });

    shellTest('V-ONB-9: an install that has seen it (coachMarkSeen) does not '
        'show it', (tester) async {
      final h = ShellHarness();
      await h.pump(tester);
      expect(_mark, findsNothing);
      expect(find.byType(CoachMarkHost), findsOneWidget);
    });

    shellTest(
      'V-ONB-9: replaying onboarding never shows it, and finishing the replay '
      'does not either',
      (tester) async {
        final h = ShellHarness();
        await h.pump(tester);
        h.settings.replayOnboarding();
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.onboarding);
        h.settings.completeOnboarding();
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.home);
        expect(_mark, findsNothing);
      },
    );

    shellTest('V-ONB-9: once dismissed it does not come back after leaving '
        'Home and returning', (tester) async {
      final h = _fresh();
      await h.pump(tester);
      await tester.tap(_gotIt);
      await tester.pumpAndSettle();
      h.router.go(AppRoutes.events);
      await tester.pumpAndSettle();
      h.router.go(AppRoutes.home);
      await tester.pumpAndSettle();
      expect(_mark, findsNothing);
    });

    shellTest(
      'V-ONB-9: it is shown only on Home, not on Places or Events, and is '
      'not marked seen there',
      (tester) async {
        final h = _fresh();
        await h.pump(tester);
        for (final path in [AppRoutes.places, AppRoutes.events]) {
          h.router.go(path);
          await tester.pumpAndSettle();
          expect(_mark, findsNothing, reason: path);
          expect(_seen(h), isFalse, reason: path);
        }
      },
    );

    shellTest('V-ONB-9: a sheet over the shell hides it without marking it '
        'seen, and closing the sheet shows it again', (tester) async {
      final h = _fresh();
      await h.pump(tester);
      await openRootSheet(tester);
      expect(_mark, findsNothing);
      expect(_seen(h), isFalse);
      await closeTopOverlay(tester);
      expect(_mark, findsOneWidget);
      expect(_seen(h), isFalse);
    });

    shellTest(
      'V-ONB-9: a pushed page over the shell hides it without marking it '
      'seen, and returning shows it again',
      (tester) async {
        final h = _fresh();
        await h.pump(tester, size: const Size(520, 852));
        h.router.go(AppRoutes.settings);
        await tester.pumpAndSettle();
        expect(_mark, findsNothing);
        expect(_seen(h), isFalse);
        await closeTopOverlay(tester);
        expect(h.location, AppRoutes.home);
        expect(_mark, findsOneWidget);
        expect(_seen(h), isFalse);
      },
    );

    shellTest(
      'V-ONB-9: switching to another branch hides it without marking it seen, '
      'and Home shows it again',
      (tester) async {
        final h = _fresh();
        await h.pump(tester);
        h.router.go(AppRoutes.events);
        await tester.pumpAndSettle();
        expect(_mark, findsNothing);
        expect(_seen(h), isFalse);
        h.router.go(AppRoutes.home);
        await tester.pumpAndSettle();
        expect(_mark, findsOneWidget);
      },
    );

    shellTest(
      'V-ONB-9: in Assisted Care no-pill mode it is not shown and not marked '
      'seen',
      (tester) async {
        final h = _fresh(assistedCare: true);
        await h.pump(tester);
        expect(pillFinder, findsNothing);
        expect(_mark, findsNothing);
        expect(find.byType(CoachMarkHost), findsNothing);
        expect(_seen(h), isFalse);
      },
    );

    shellTest(
      'V-ONB-9: in Assisted Care with the page bar (pill on) it is shown',
      (tester) async {
        final h = _fresh(assistedCare: true, showPageBar: true);
        await h.pump(tester);
        expect(pillFinder, findsOneWidget);
        expect(_mark, findsOneWidget);
      },
    );
  });

  group('V-ONB-9 / A11Y-ONB-9 suppression', () {
    shellTest('A11Y-ONB-9: with accessibleNavigation on it is not shown and '
        'coachMarkSeen is set', (tester) async {
      _setAccessibleNavigation(tester);
      final h = _fresh();
      await h.pump(tester);
      expect(_mark, findsNothing);
      expect(_seen(h), isTrue);
      expect(_storedSeen(h), isTrue, reason: 'stored');
    });

    shellTest('A11Y-ONB-9: with Always show navigation on it is not shown and '
        'coachMarkSeen is set', (tester) async {
      final h = _fresh(alwaysShowNavigation: true);
      await h.pump(tester);
      expect(_mark, findsNothing);
      expect(_seen(h), isTrue);
    });

    shellTest(
      'A11Y-ONB-9: once suppressed it never appears later, even when the '
      'flag is switched off again',
      (tester) async {
        final h = _fresh(alwaysShowNavigation: true);
        await h.pump(tester);
        h.settings.setAlwaysShowNavigation(false);
        await tester.pumpAndSettle();
        expect(_mark, findsNothing);
      },
    );
  });

  group('V-ONB-9 / A11Y-NAV-6 the pill while the mark is shown', () {
    shellTest(
      'A11Y-NAV-6: the pill is held visible past 5 s and the idle timer '
      'does not run while the coach mark is shown',
      (tester) async {
        final h = _fresh();
        await h.pump(tester);
        expect(_mark, findsOneWidget);
        await tester.pump(AppMotion.pillIdle);
        await tester.pump(AppMotion.medium);
        expect(_pillShown(tester), isTrue, reason: 'past 5 s');
        await tester.pump(const Duration(seconds: 30));
        expect(_pillShown(tester), isTrue, reason: 'past 35 s');
        expect(pillOpacity(tester), 1.0);
        expect(_mark, findsOneWidget);
      },
    );

    shellTest('A11Y-NAV-6: after Got it the pill hides after a fresh 5 s', (
      tester,
    ) async {
      final h = _fresh();
      await h.pump(tester);
      await tester.pump(const Duration(seconds: 30));
      await tester.tap(_gotIt);
      await tester.pump();
      expect(_mark, findsNothing);
      await tester.pump(const Duration(milliseconds: 4000));
      expect(_pillShown(tester), isTrue, reason: 'still visible at 4 s');
      await tester.pump(const Duration(milliseconds: 1500));
      expect(_pillShown(tester), isFalse, reason: 'hidden after a fresh 5 s');
    });

    shellTest(
      'A11Y-NAV-6: covering the shell hands the pill back; closing the cover '
      'shows the mark and holds it again',
      (tester) async {
        final h = _fresh();
        await h.pump(tester);
        await openRootSheet(tester);
        await closeTopOverlay(tester);
        expect(_mark, findsOneWidget);
        await tester.pump(const Duration(seconds: 30));
        expect(_pillShown(tester), isTrue);
      },
    );
  });

  group('V-ONB-9 dismissal', () {
    shellTest('V-ONB-9: Got it dismisses it and sets coachMarkSeen', (
      tester,
    ) async {
      final h = _fresh();
      await h.pump(tester);
      await tester.tap(_gotIt);
      await tester.pumpAndSettle();
      expect(_mark, findsNothing);
      expect(_seen(h), isTrue);
      expect(_storedSeen(h), isTrue, reason: 'stored');
    });

    shellTest('V-ONB-9: Escape dismisses it and sets coachMarkSeen', (
      tester,
    ) async {
      final h = _fresh();
      await h.pump(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(_mark, findsNothing);
      expect(_seen(h), isTrue);
    });

    shellTest('V-ONB-9: a tap elsewhere dismisses it and sets coachMarkSeen', (
      tester,
    ) async {
      final h = _fresh();
      await h.pump(tester);
      await tester.tapAt(const Offset(2, 2));
      await tester.pumpAndSettle();
      expect(_mark, findsNothing);
      expect(_seen(h), isTrue);
    });

    shellTest(
      'V-ONB-9: a tap on the pill dismisses it and the pill still navigates',
      (tester) async {
        final h = _fresh();
        await h.pump(tester);
        await tester.tap(pillItem(_l10n.navPillEvents));
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.events);
        expect(_mark, findsNothing);
        expect(_seen(h), isTrue);
      },
    );

    shellTest(
      'V-ONB-9: any other key does not dismiss it, and Escape after it is '
      'gone does nothing',
      (tester) async {
        final h = _fresh();
        await h.pump(tester);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
        await tester.pump();
        expect(_mark, findsOneWidget);
        expect(_seen(h), isFalse);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        expect(_mark, findsNothing);
      },
    );

    shellTest(
      'V-ONB-9: a covered (hidden) mark does not react to a tap: it stays '
      'unseen',
      (tester) async {
        final h = _fresh();
        await h.pump(tester);
        h.router.go(AppRoutes.events);
        await tester.pumpAndSettle();
        await tester.tapAt(const Offset(2, 2));
        await tester.pumpAndSettle();
        expect(_seen(h), isFalse);
        h.router.go(AppRoutes.home);
        await tester.pumpAndSettle();
        expect(_mark, findsOneWidget);
      },
    );
  });

  group('V-ONB-16 / A11Y-ONB-9 semantics', () {
    shellTest('V-ONB-16: the coach mark is announced once, politely', (
      tester,
    ) async {
      final log = AnnouncementLog(tester);
      final h = _fresh();
      await h.pump(tester);
      final mine = log.entries
          .where((e) => e.message == _l10n.coachMarkAnnouncement)
          .toList();
      expect(mine, hasLength(1));
      expect(mine.single.assertive, isFalse);
    });

    shellTest(
      'V-ONB-16: hiding and showing it again does not announce it again',
      (tester) async {
        final log = AnnouncementLog(tester);
        final h = _fresh();
        await h.pump(tester);
        await openRootSheet(tester);
        await tester.pump(const Duration(seconds: 2));
        await closeTopOverlay(tester);
        expect(_mark, findsOneWidget);
        await tester.pump(const Duration(seconds: 2));
        expect(
          log.entries.where((e) => e.message == _l10n.coachMarkAnnouncement),
          hasLength(1),
        );
      },
    );

    semanticsTest(
      'V-ONB-16: the bubble is a semantics container, not a live region',
      (tester) async {
        final h = _fresh();
        await h.pump(tester);
        final nodes = semanticsNodesWhere(
          tester,
          (_, data) => data.label.contains(_l10n.coachMarkTitle),
        );
        expect(nodes, isNotEmpty);
        for (final node in nodes) {
          expect(node.getSemanticsData().flagsCollection.isLiveRegion, isFalse);
        }
        // Got it is a button.
        final gotIt = semanticsNodesWhere(
          tester,
          (_, data) =>
              data.label == _l10n.coachMarkGotIt &&
              data.flagsCollection.isButton,
        );
        expect(gotIt, hasLength(1));
      },
    );

    shellTest('A11Y-ONB-9: Got it is at least 48 dp high', (tester) async {
      final h = _fresh();
      await h.pump(tester);
      final size = tester.getSize(_gotIt);
      expect(size.height, greaterThanOrEqualTo(48));
      expect(size.width, greaterThanOrEqualTo(48));
    });

    shellTest('A11Y-ONB-9: it takes no initial focus', (tester) async {
      final h = _fresh();
      await h.pump(tester);
      final focused = FocusManager.instance.primaryFocus?.context;
      expect(
        focused?.findAncestorWidgetOfExactType<CoachMark>(),
        isNull,
        reason: 'nothing in the bubble has focus',
      );
    });

    shellTest(
      'A11Y-ONB-9: it sits in traversal just before the pill (earlier in the '
      'shell stack)',
      (tester) async {
        final h = _fresh();
        await h.pump(tester);
        final order = tester.allWidgets.toList();
        final host = order.indexWhere((w) => w is CoachMarkHost);
        final pill = order.indexWhere((w) => w is NavPill);
        expect(host, isNonNegative);
        expect(pill, greaterThan(host));
      },
    );

    shellTest(
      'A11Y-ONB-9: it is non-modal: a tap on the Home gear dismisses it and '
      'still opens Settings',
      (tester) async {
        final h = _fresh();
        await h.pump(tester, size: const Size(520, 852));
        final gear = find.ancestor(
          of: find.byIcon(AppIcons.settings.regular),
          matching: find.byType(AppPressable),
        );
        await tester.tap(gear);
        await tester.pumpAndSettle();
        expect(h.location, AppRoutes.settings);
        expect(_seen(h), isTrue);
      },
    );
  });

  group('B8', () {
    shellTest(
      'B8-R2: coach mark title and hint in the real shell render without the '
      'fallback underline',
      (tester) async {
        final h = _fresh();
        await h.pump(tester);
        expect(_mark, findsOneWidget);
        final family = Theme.of(tester.element(_mark))
            .textTheme
            .bodyMedium
            ?.fontFamily;
        for (final text in [_l10n.coachMarkTitle, _l10n.coachMarkHint]) {
          final label = find.descendant(of: _mark, matching: find.text(text));
          expect(label, findsOneWidget);
          final rich = tester.widget<RichText>(
            find.descendant(of: label, matching: find.byType(RichText)),
          );
          final style = rich.text.style!;
          expect(
            style.decoration,
            anyOf(isNull, TextDecoration.none),
            reason: '$text decoration',
          );
          expect(
            style.decorationStyle,
            isNot(TextDecorationStyle.double),
            reason: '$text decorationStyle',
          );
          expect(
            style.decorationColor,
            isNot(const Color(0xFFFFFF00)),
            reason: '$text decorationColor is the fallback yellow',
          );
          expect(
            style.fontFamily,
            family,
            reason: '$text fontFamily is the theme family, not the fallback',
          );
        }
      },
    );
  });
}

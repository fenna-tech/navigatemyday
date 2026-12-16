// Harness for the onboarding rule tests: `OnboardingFlow` (or the whole app)
// over fake settings, fake calendar accounts and a fake permission service.
// Nothing here touches the network or a platform plugin.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/data/fakes/fake_permission_service.dart';
import 'package:navigatemyday/data/fakes/fake_settings_repository.dart';
import 'package:navigatemyday/data/permissions/permission_service.dart';
import 'package:navigatemyday/data/settings/settings_repository_provider.dart';
import 'package:navigatemyday/features/onboarding/onboarding_flow.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/step_progress.dart';

import '../../../fixtures/onboarding_fixtures.dart';
import '../../../support/calendar_test_overrides.dart';
import '../../settings/support/settings_test_support.dart';

final AppLocalizations l10n = lookupAppLocalizations(const Locale('en'));

/// The six step headings, in order (V-ONB-1).
List<String> get stepHeadings => [
  l10n.onbWelcomeTitle,
  l10n.onbCalendarTitle,
  l10n.onbLocationTitle,
  l10n.onbNotificationsTitle,
  l10n.onbMapsTitle,
  l10n.onbThemeTitle,
];

/// A permission service whose location and notification prompts stay open
/// until [gate] completes (the "busy during the OS prompt" state).
class GatedPermissionService extends FakePermissionService {
  GatedPermissionService() : super.undecided();

  final Completer<void> gate = Completer<void>();

  @override
  Future<AppPermissionStatus> requestLocation() async {
    await gate.future;
    return super.requestLocation();
  }

  @override
  Future<AppPermissionStatus> requestNotifications() async {
    await gate.future;
    return super.requestNotifications();
  }
}

/// The fakes of one onboarding test.
///
/// Starts as a fresh install on the test platform (use [testWidgetsOn]'s
/// `platform`; [platform] here only shapes the stored defaults), nobody signed
/// in to a calendar, nothing granted yet.
class OnboardingHarness {
  OnboardingHarness({
    TargetPlatform platform = TargetPlatform.iOS,
    AppSettings? settings,
    FakePermissionService? permissions,
    Map<CalendarSource, AccountStatus>? accounts,
  }) : permissions = permissions ?? FakePermissionService.undecided() {
    settingsScope = TestSettings(
      settings: settings ?? fxOnboardingFreshSettings(platform: platform),
      permissions: this.permissions,
      calendar: fxCalendar(accounts: accounts ?? fxSignedOutAccounts()),
    );
  }

  late final TestSettings settingsScope;
  final FakePermissionService permissions;

  ProviderContainer get container => settingsScope.container;
  FakeCalendarAccounts get accounts => settingsScope.calendar.accounts;
  AppSettings get settings => settingsScope.state;

  /// What the settings repository holds (what a relaunch would load).
  AppSettings? get stored => (container.read(
    settingsRepositoryProvider,
  ) as FakeSettingsRepository).stored;

  /// Sizes the view (reset at teardown) and the text scale.
  void configureView(
    WidgetTester tester, {
    Size size = const Size(393, 852),
    double textScale = 1.0,
  }) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
    });
  }

  /// `OnboardingFlow` alone, in a themed, localized `MaterialApp`.
  Future<void> pumpFlow(
    WidgetTester tester, {
    Size size = const Size(393, 852),
    double textScale = 1.0,
    VoidCallback? onJoinGroup,
    bool settle = true,
  }) async {
    configureView(tester, size: size, textScale: textScale);
    await tester.pumpWidget(
      settingsScope.app(OnboardingFlow(onJoinGroup: onJoinGroup)),
    );
    if (settle) await settleStep(tester);
  }

  /// The whole app (router, theme from settings), at `/onboarding` while the
  /// settings say onboarding is not done.
  Future<void> pumpApp(
    WidgetTester tester, {
    Size size = const Size(393, 852),
    double textScale = 1.0,
    bool settle = true,
  }) async {
    configureView(tester, size: size, textScale: textScale);
    await tester.pumpWidget(settingsScope.root());
    if (settle) await settleStep(tester);
  }
}

/// Settles the entrance animation, then lets the announcer's 1 s de-duplication
/// pass so the next step's announcement is not dropped as a repeat.
Future<void> settleStep(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.pump(const Duration(seconds: 2));
}

/// The AppButton labelled [label].
Finder buttonLabelled(String label) =>
    find.widgetWithText(AppButton, label).first;

/// Taps the AppButton labelled [label] and settles.
Future<void> tapButton(WidgetTester tester, String label) async {
  await tester.ensureVisible(buttonLabelled(label));
  await tester.pumpAndSettle();
  await tester.tap(buttonLabelled(label));
  await settleStep(tester);
}

/// Taps the Back chevron and settles.
Future<void> tapBack(WidgetTester tester) async {
  await tester.tap(find.byIcon(AppIcons.back.regular));
  await settleStep(tester);
}

/// The step the progress bar shows (1 to 6).
int shownStep(WidgetTester tester) =>
    tester.widget<StepProgress>(find.byType(StepProgress)).step;

/// Expects step [n] (1 to 6): its progress and its heading.
void expectStep(WidgetTester tester, int n) {
  expect(shownStep(tester), n, reason: 'progress');
  expect(find.text(stepHeadings[n - 1]), findsOneWidget, reason: 'heading');
}

/// Walks a fresh flow forward from step 1 to step [n] with the default
/// choices (Continue on every step; on Location and Notifications it answers
/// the fake OS prompt).
Future<void> advanceTo(WidgetTester tester, int n) async {
  final actions = <String>[
    l10n.onboardingContinue, // Welcome
    l10n.onboardingContinue, // Calendar (connects)
    l10n.onboardingContinue, // Location (requests)
    l10n.onboardingContinue, // Notifications (requests)
    l10n.onboardingContinue, // Maps
  ];
  for (var i = shownStep(tester); i < n; i++) {
    await tapButton(tester, actions[i - 1]);
  }
}

/// A `testWidgets` on [platform] (iOS by default), with semantics on when
/// [semantics] is set. Like [testWidgetsOn], the platform override is set and
/// reset inside the test body.
void onbTest(
  String description,
  Future<void> Function(WidgetTester tester) body, {
  TargetPlatform platform = TargetPlatform.iOS,
  bool semantics = false,
}) {
  testWidgetsOn(description, (tester) async {
    final handle = semantics ? tester.ensureSemantics() : null;
    try {
      await body(tester);
    } finally {
      handle?.dispose();
    }
  }, platform: platform);
}

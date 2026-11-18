// Shared harness: the whole app (`NavigateMyDayApp` with the go_router shell)
// at a given location, for tests that need the shell, the nav pill or a
// pushed page.
//
// Usage:
//   final h = HomeHarness(events: threeStopsToday());
//   await pumpAppAt(tester, h.container);                       // /home
//   await pumpAppAt(tester, h.container, location: '/events');  // a branch
//   await goTo(tester, h.container, AppRoutes.settings);        // later
//
// Tests that build their own scope use [pumpAppWithOverrides], which returns
// the container it created.
import 'package:flutter/material.dart';

import 'override_utils.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:navigatemyday/app/app_router.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/main.dart';
import 'package:navigatemyday/ui/nav_pill.dart';

/// Sets the surface size (reset at teardown) and the text scale.
Future<void> _configureView(
  WidgetTester tester,
  Size size,
  double textScale,
) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Pumps `NavigateMyDayApp` over [container] and settles. When [location] is
/// not `/home` (the router's initial location), the router then goes there.
///
/// Redirects apply: with onboarding done, `/join/:code`, `/events/:id` and
/// `/home/event/:id` redirect as in the app.
Future<void> pumpAppAt(
  WidgetTester tester,
  ProviderContainer container, {
  String location = AppRoutes.home,
  Size size = const Size(800, 1400),
  double textScale = 1.0,
}) async {
  await _configureView(tester, size, textScale);
  // Unmount any earlier app first (a test may pump several).
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const NavigateMyDayApp(),
    ),
  );
  await tester.pumpAndSettle();
  if (location != AppRoutes.home) {
    await goTo(tester, container, location);
  }
}

/// Like [pumpAppAt] for a fresh container built from [overrides]; it is
/// disposed at teardown. Returns the container.
///
/// The container is owned by the test, not by a `ProviderScope`: when a scope
/// disposes its container on unmount, `AppShell`'s post-frame write to the
/// (then disposed) toast clearance notifier throws (see the BUG note in the
/// work report).
Future<ProviderContainer> pumpAppWithOverrides(
  WidgetTester tester,
  List<Override> overrides, {
  String location = AppRoutes.home,
  Size size = const Size(800, 1400),
  double textScale = 1.0,
}) async {
  final container = ProviderContainer(
    overrides: dedupeOverrides(overrides),
    retry: noProviderRetry,
  );
  addTearDown(container.dispose);
  await pumpAppAt(
    tester,
    container,
    location: location,
    size: size,
    textScale: textScale,
  );
  return container;
}

/// The container of the mounted app.
ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(NavigateMyDayApp)));

/// The app's router.
GoRouter routerOf(ProviderContainer container) =>
    container.read(appRouterProvider);

/// The router's current location (path plus query).
String currentLocation(ProviderContainer container) =>
    routerOf(container).routerDelegate.currentConfiguration.uri.toString();

/// `router.go(location)` (redirects apply), then settles.
Future<void> goTo(
  WidgetTester tester,
  ProviderContainer container,
  String location,
) async {
  routerOf(container).go(location);
  await tester.pumpAndSettle();
}

/// Taps the nav pill destination labelled [label] ("Places", "Home",
/// "Events") and settles.
Future<void> tapPill(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavPill), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/settings/models/app_color_scheme.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';

/// Loads the Phosphor icon fonts once so goldens show real glyphs (text stays Ahem).
Future<void> loadUiFonts() async {
  final regular = FontLoader('PhosphorRegular')
    ..addFont(rootBundle.load('assets/fonts/phosphor/Phosphor-Regular.ttf'));
  final fill = FontLoader('PhosphorFill')
    ..addFont(rootBundle.load('assets/fonts/phosphor/Phosphor-Fill.ttf'));
  await regular.load();
  await fill.load();
}

/// MaterialApp with the v2 theme, l10n delegates, and a MediaQuery override.
Widget uiApp(
  Widget child, {
  AppColorScheme scheme = AppColorScheme.earth,
  Brightness brightness = Brightness.light,
  double textScale = 1.0,
  TextDirection textDirection = TextDirection.ltr,
  bool disableAnimations = false,
}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.build(scheme, brightness),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, app) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
        disableAnimations: disableAnimations,
      ),
      child: Directionality(textDirection: textDirection, child: app!),
    ),
    home: child,
  );
}

/// Sets the surface size (default 393x852 logical, devicePixelRatio 1), pumps
/// uiApp(child in a Scaffold body, centered when [center]), and resets the
/// size on tearDown.
Future<void> pumpUi(
  WidgetTester tester,
  Widget child, {
  AppColorScheme scheme = AppColorScheme.earth,
  Brightness brightness = Brightness.light,
  double textScale = 1.0,
  TextDirection textDirection = TextDirection.ltr,
  bool disableAnimations = false,
  Size size = const Size(393, 852),
  bool center = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(
    uiApp(
      Scaffold(body: center ? Center(child: child) : child),
      scheme: scheme,
      brightness: brightness,
      textScale: textScale,
      textDirection: textDirection,
      disableAnimations: disableAnimations,
    ),
  );
  await tester.pump();
}

/// Runs body for the 8 palettes (4 schemes x light/dark).
void forEachPalette(
  void Function(AppColorScheme scheme, Brightness brightness) body,
) {
  for (final scheme in AppColorScheme.values) {
    for (final brightness in Brightness.values) {
      body(scheme, brightness);
    }
  }
}

/// Asserts tap targets and labeled tap targets on the current tree.
Future<void> expectTapTargetGuidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
}

/// Asserts no exceptions (overflow) were thrown during the last pump.
void expectNoOverflow(WidgetTester tester) {
  expect(tester.takeException(), isNull);
}

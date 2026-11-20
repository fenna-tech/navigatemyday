// Rule tests for the R11 settings polish (.qa/R11/test-plan.md section 2).
// One test per plan row; PARAM groups are one table-driven test. Named
// `R11-R<n>: <rule>` (merged rows carry all their IDs).
//
// The pages run on the harness in support/settings_v2_harness.dart (real
// pages, fake data layer). Copy is read through AppLocalizations, never as
// literals. Tests that show a spinner use `_settle` (a fixed pump), because
// pumpAndSettle never returns while a spinner animates.
//
// Expected to fail until the pages are rebuilt (R11-20/21): every page-level
// case. Unit cases (R11-R17, R11-R18, R11-R21 table) run on the real providers.
import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/core/provider_retry.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/calendars/apple/apple_calendar_provider.dart';
import 'package:navigatemyday/data/calendars/calendar_cache_provider.dart';
import 'package:navigatemyday/data/calendars/calendar_providers_provider.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_cache.dart';
import 'package:navigatemyday/data/fakes/fake_calendar_provider.dart';
import 'package:navigatemyday/data/calendars/models/provider_account.dart';
import 'package:navigatemyday/data/calendars/models/provider_events_page.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/settings/models/calendar_fallback.dart';
import 'package:navigatemyday/features/settings/providers/calendar_disconnect_controller.dart';
import 'package:navigatemyday/features/settings/providers/permission_status_provider.dart'
    show
        PermissionStatuses,
        PermissionStatusNotifier,
        permissionStatusNotifierProvider;
import 'package:navigatemyday/features/settings/providers/root_attention_provider.dart';
import 'package:navigatemyday/features/settings/widgets/settings_section_label.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_banner.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/setting_badge.dart';
import 'package:navigatemyday/ui/setting_row.dart';

import '../../data/calendars/calendar_test_support.dart';
import '../../ui/support/ui_harness.dart';
import 'support/settings_v2_harness.dart';

final _l10n = lookupAppLocalizations(const Locale('en'));

const _google = CalendarSource.google;
const _ms = CalendarSource.microsoft;
const _apple = CalendarSource.apple;

const _calendarsRoute = AppRoutes.settingsCalendars;

// -- helpers -----------------------------------------------------------------

String _name(CalendarSource s) => switch (s) {
  CalendarSource.apple => _l10n.calendarPickerSourceApple,
  CalendarSource.google => _l10n.calendarPickerSourceGoogle,
  CalendarSource.microsoft => _l10n.calendarPickerSourceMicrosoft,
};

Finder _disconnect(CalendarSource s) =>
    find.byKey(ValueKey('disconnect-${s.name}'));

Finder _sourceRow(CalendarSource s) =>
    find.byKey(ValueKey('source-row-${s.name}'));

Finder _settingRow(String title) => find.widgetWithText(SettingRow, title);

Finder _card() => find.byKey(const ValueKey('setting-row-card'));

Finder _glyph() => find.byKey(const ValueKey('setting-row-attention-glyph'));

Finder _manage() => find.byKey(const ValueKey('manage-ios-settings'));

Finder _action(String label) => find.byWidgetPredicate(
  (widget) => widget is AppButton && widget.label == label,
);

/// Lets spinners and sheet animations run (pumpAndSettle would never end).
/// A new ticker's first frame has zero elapsed time, so a sheet that is still
/// exiting needs a second frame before the page under it has semantics again.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
}

/// Scrolls the Settings list until [target] is built, then into view. The
/// account rows sit in a lazy SliverList, so off-screen rows are not built.
Future<void> _scrollIntoView(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    100,
    scrollable: find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.ensureVisible(target);
}

/// Centres [target] in its nearest scrollable (a lazy list or a sheet), so a
/// tall button is not cut off by the viewport edge. A tap on its centre then
/// lands on screen.
Future<void> _centreOnScreen(WidgetTester tester, Finder target) async {
  await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
  await tester.pump();
}

/// The Accounts-style section label [text] (uppercased on screen, exposed as
/// sentence case).
Finder _sectionLabel(String text) => find.byWidgetPredicate(
  (widget) => widget is SettingsSectionLabel && widget.text == text,
);

/// Turns semantics on. The test disposes the handle before its body ends:
/// Flutter fails a test that finishes with a live SemanticsHandle, and a
/// tearDown runs too late for that check.
SemanticsHandle _semantics(WidgetTester tester) => tester.ensureSemantics();

/// Accounts with the given connections; every other source is signed out.
Map<CalendarSource, AccountStatus> _conn([
  Map<CalendarSource, CalendarConnection> c = const {},
]) => {
  for (final s in CalendarSource.values)
    s: fxStatus(s, c[s] ?? CalendarConnection.signedOut),
};

/// Opens the disconnect sheet of [source] and confirms it.
Future<void> _disconnectViaSheet(
  WidgetTester tester,
  CalendarSource source,
) async {
  await tester.tap(_disconnect(source));
  await tester.pumpAndSettle();
  await tester.tap(_action(_l10n.calendarDisconnect));
  await _settle(tester);
}

/// The root row [title] carries [value] (semantics value and visible text)
/// and the attention glyph exactly when [glyph] is set.
void _expectRootRow(
  WidgetTester tester,
  String title, {
  required String? value,
  required bool glyph,
  String? reason,
}) {
  expect(
    nodeData(tester, title).value,
    value ?? '',
    reason: '$reason: semantics value of "$title"',
  );
  expect(
    find.descendant(of: _settingRow(title), matching: _glyph()),
    glyph ? findsOne : findsNothing,
    reason: '$reason: attention glyph of "$title"',
  );
}

bool _insideRect(Rect inner, Rect outer) =>
    inner.left >= outer.left - 0.5 &&
    inner.top >= outer.top - 0.5 &&
    inner.right <= outer.right + 0.5 &&
    inner.bottom <= outer.bottom + 0.5;

/// Natural single-line width of [text] at [scale] (the harness font).
double _measure(String text, TextStyle style, double scale) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textScaler: TextScaler.linear(scale),
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

// -- real accounts (R11-R17, R11-R18, R11-R29) -------------------------------

/// A sign-out that never answers.
class _HangingSignOut extends FakeCalendarProvider {
  _HangingSignOut({required super.source});

  @override
  Future<Result<void, AppFailure>> signOut() =>
      Completer<Result<void, AppFailure>>().future;
}

/// A permission-status notifier that never delivers a value (the loading
/// state of R11-R25).
class _LoadingPermissionStatusNotifier extends PermissionStatusNotifier {
  @override
  FutureOr<PermissionStatuses> build() =>
      Completer<PermissionStatuses>().future;
}

enum _Remote { ok, err, hangs }

FakeCalendarProvider _googleProvider(_Remote remote) {
  final FakeCalendarProvider provider = switch (remote) {
    _Remote.hangs => _HangingSignOut(source: _google),
    _Remote.ok => FakeCalendarProvider(source: _google),
    _Remote.err => FakeCalendarProvider(
      source: _google,
    )..signOutResult = const Err<void, AppFailure>(AppFailure.unknown()),
  };
  provider.account = accountOf(_google);
  return provider;
}

/// Overrides that run the real [CalendarAccounts] over fake providers, so the
/// remote sign-out really times out at 50 ms.
List<Override> _realAccounts({
  required _Remote remote,
  required bool microsoftConnected,
}) {
  final microsoft = FakeCalendarProvider(source: _ms);
  if (microsoftConnected) microsoft.account = accountOf(_ms);
  return [
    calendarProvidersProvider.overrideWithValue({
      _google: _googleProvider(remote),
      _ms: microsoft,
    }),
    calendarCacheProvider.overrideWithValue(FakeCalendarCache()),
    calendarDisconnectTimeoutProvider.overrideWithValue(
      const Duration(milliseconds: 50),
    ),
    calendarAccountsProvider.overrideWith(CalendarAccounts.new),
  ];
}

void main() {
  // R11-R1 -----------------------------------------------------------------
  settingsTest('R11-R1: the Calendars root value follows the active source '
      'state (PARAM:attention)', (tester) async {
    final semantics = _semantics(tester);
    final cases =
        <
          ({
            String name,
            CalendarSource active,
            TargetPlatform platform,
            Map<CalendarSource, AccountStatus> accounts,
            CalendarPermissionState apple,
            String? value,
            bool glyph,
          })
        >[
          (
            name: 'Google needsReauth',
            active: _google,
            platform: TargetPlatform.iOS,
            accounts: _conn({_google: CalendarConnection.needsReauth}),
            apple: CalendarPermissionState.fullAccess,
            value: _l10n.settingsAccountNeedsSignIn,
            glyph: true,
          ),
          (
            name: 'Google connecting',
            active: _google,
            platform: TargetPlatform.iOS,
            accounts: _conn({_google: CalendarConnection.connecting}),
            apple: CalendarPermissionState.fullAccess,
            value: _l10n.settingsAccountChecking,
            glyph: false,
          ),
          for (final c in [
            CalendarConnection.signedOut,
            CalendarConnection.notConfigured,
            CalendarConnection.denied,
            CalendarConnection.unavailable,
          ])
            (
              name: 'Google ${c.name}',
              active: _google,
              platform: TargetPlatform.iOS,
              accounts: _conn({_google: c}),
              apple: CalendarPermissionState.fullAccess,
              value: _l10n.settingsAccountNotConnected,
              glyph: true,
            ),
          (
            name: 'Google connected',
            active: _google,
            platform: TargetPlatform.iOS,
            accounts: _conn({_google: CalendarConnection.connected}),
            apple: CalendarPermissionState.fullAccess,
            value: null,
            glyph: false,
          ),
          (
            name: 'Google connected offline (no account yet)',
            active: _google,
            platform: TargetPlatform.iOS,
            accounts: {
              ..._conn(),
              _google: fxStatus(
                _google,
                CalendarConnection.connected,
                withAccount: false,
              ),
            },
            apple: CalendarPermissionState.fullAccess,
            value: null,
            glyph: false,
          ),
          (
            name: 'Apple full access',
            active: _apple,
            platform: TargetPlatform.iOS,
            accounts: _conn(),
            apple: CalendarPermissionState.fullAccess,
            value: null,
            glyph: false,
          ),
          (
            name: 'Apple denied',
            active: _apple,
            platform: TargetPlatform.iOS,
            accounts: _conn(),
            apple: CalendarPermissionState.denied,
            value: _l10n.settingsAccountNotConnected,
            glyph: true,
          ),
          (
            name: 'Apple not determined',
            active: _apple,
            platform: TargetPlatform.iOS,
            accounts: _conn(),
            apple: CalendarPermissionState.notDetermined,
            value: _l10n.settingsAccountNotConnected,
            glyph: true,
          ),
          (
            name: 'Android, stored Apple reads the Google account',
            active: _apple,
            platform: TargetPlatform.android,
            accounts: _conn({_google: CalendarConnection.needsReauth}),
            apple: CalendarPermissionState.fullAccess,
            value: _l10n.settingsAccountNeedsSignIn,
            glyph: true,
          ),
        ];

    for (final c in cases) {
      debugDefaultTargetPlatformOverride = c.platform;
      final h = SettingsV2Harness(
        settings: fxDemoSettings(activeSource: c.active),
        accounts: c.accounts,
        permissions: FakePermissionService(calendar: c.apple),
      );
      await withHarness(tester, h, (h) async {
        _expectRootRow(
          tester,
          _l10n.settingsRowCalendars,
          value: c.value,
          glyph: c.glyph,
          reason: c.name,
        );
      }, size: kPhone);
    }

    // connecting resolving to connected removes the value.
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final h = SettingsV2Harness(
      accounts: _conn({_google: CalendarConnection.connecting}),
    );
    await withHarness(tester, h, (h) async {
      _expectRootRow(
        tester,
        _l10n.settingsRowCalendars,
        value: _l10n.settingsAccountChecking,
        glyph: false,
        reason: 'connecting',
      );
      h.accounts.setConnection(_google, CalendarConnection.connected);
      await tester.pumpAndSettle();
      _expectRootRow(
        tester,
        _l10n.settingsRowCalendars,
        value: null,
        glyph: false,
        reason: 'connected after connecting',
      );
    }, size: kPhone);
    semantics.dispose();
  });

  // R11-R7 -----------------------------------------------------------------
  settingsTest('R11-R7: root rows without a value show no preview text '
      '(PARAM:novalue)', (tester) async {
    final semantics = _semantics(tester);
    final base = fxDemoSettings().copyWith(leaveByReminders: true);
    final scenarios = <({String name, AppSettings settings, int groups})>[
      (name: 'default', settings: base, groups: 0),
      (name: 'two groups', settings: base, groups: 2),
      (
        name: 'assisted care on',
        settings: base.copyWith(assistedCareEnabled: true),
        groups: 0,
      ),
      (
        name: 'assisted care off',
        settings: base.copyWith(assistedCareEnabled: false),
        groups: 0,
      ),
      for (final scheme in AppColorScheme.values)
        (
          name: 'scheme ${scheme.name}',
          settings: base.copyWith(colorScheme: scheme),
          groups: 0,
        ),
    ];
    final titles = [
      _l10n.settingsRowNavigation,
      _l10n.settingsRowGroups,
      _l10n.settingsRowAssistedCare,
      _l10n.settingsRowAppearance,
      _l10n.settingsRowAbout,
    ];

    for (final s in scenarios) {
      final h = SettingsV2Harness(settings: s.settings);
      for (var i = 0; i < s.groups; i++) {
        await h.addGroup('Group $i');
      }
      await withHarness(tester, h, (h) async {
        for (final title in titles) {
          expect(
            nodeData(tester, title).value,
            '',
            reason: '${s.name}: "$title" has no value',
          );
          // The title is the row's only text: no value widget at all.
          expect(
            find.descendant(
              of: _settingRow(title),
              matching: find.byType(Text),
            ),
            findsOne,
            reason: '${s.name}: "$title" row has no value text',
          );
        }
      }, size: kPhone);
    }
    semantics.dispose();
  });

  // R11-R8/R9/R10 ----------------------------------------------------------
  settingsTest('R11-R8/R9/R10: setting rows are cards with a tile, a '
      'trailing chevron and one tap target, mirrored in RTL', (tester) async {
    final semantics = _semantics(tester);
    for (final direction in TextDirection.values) {
      final rtl = direction == TextDirection.rtl;
      final h = SettingsV2Harness(
        accounts: _conn({_google: CalendarConnection.signedOut}),
      );
      await withHarness(
        tester,
        h,
        (h) async {
          final navCard = find.descendant(
            of: _settingRow(_l10n.settingsRowNavigation),
            matching: _card(),
          );
          final calCard = find.descendant(
            of: _settingRow(_l10n.settingsRowCalendars),
            matching: _card(),
          );
          final remCard = find.descendant(
            of: _settingRow(_l10n.settingsRowReminders),
            matching: _card(),
          );
          expect(calCard, findsOne, reason: 'R8: a card per row');

          final palette = tester.element(calCard).palette;
          final box =
              tester.widget<DecoratedBox>(calCard).decoration as BoxDecoration;
          expect(box.color, palette.surface, reason: 'R8: card fill');
          final border = box.border! as Border;
          expect(border.top.color, palette.border, reason: 'R8: hairline');
          expect(border.top.width, AppStroke.hairline, reason: 'R8: hairline');
          expect(
            box.borderRadius,
            BorderRadius.circular(AppRadius.md),
            reason: 'R8: radius',
          );
          final cardRect = tester.getRect(calCard);
          expect(cardRect.height, greaterThanOrEqualTo(AppSizes.rowSetting));
          expect(find.byType(Divider), findsNothing, reason: 'R8: no Divider');

          // Adjacent cards: 8 dp gap.
          expect(
            tester.getRect(remCard).top - tester.getRect(navCard).bottom,
            AppSpacing.sm,
            reason: 'R8: 8 dp gap',
          );

          // The whole card is the one tap target.
          final node = nodeData(tester, _l10n.settingsRowCalendars);
          expect(isButtonNode(node), isTrue, reason: 'R9: one button');
          expect(hasTap(node), isTrue, reason: 'R9: tap on the card');
          expect(
            nodesLabelled(
              tester,
              _l10n.settingsRowCalendars,
            ).single.hasChildren,
            isFalse,
            reason: 'R9: no child nodes',
          );

          // Tile: 32 dp, radius sm, glyph 20, 12 dp from the title, in the card.
          final tile = find.descendant(
            of: calCard,
            matching: find.byType(SettingBadge),
          );
          final tileRect = tester.getRect(tile);
          expect(tileRect.size, const Size.square(AppSizes.settingBadge));
          expect(
            _insideRect(tileRect, cardRect),
            isTrue,
            reason: 'R10: tile in card',
          );
          final tileBox =
              tester
                      .widget<DecoratedBox>(
                        find
                            .descendant(
                              of: tile,
                              matching: find.byType(DecoratedBox),
                            )
                            .first,
                      )
                      .decoration
                  as BoxDecoration;
          expect(tileBox.borderRadius, BorderRadius.circular(AppRadius.sm));
          expect(
            tester.getSize(
              find.descendant(of: tile, matching: find.byType(Icon)),
            ),
            const Size.square(AppSizes.iconMd),
          );
          final titleRect = tester.getRect(
            find.descendant(
              of: calCard,
              matching: find.text(_l10n.settingsRowCalendars),
            ),
          );
          if (rtl) {
            expect(cardRect.right - tileRect.right, AppSpacing.lg);
            expect(tileRect.left - titleRect.right, AppSpacing.md);
          } else {
            expect(tileRect.left - cardRect.left, AppSpacing.lg);
            expect(titleRect.left - tileRect.right, AppSpacing.md);
          }

          // Chevron: trailing inset, mirrored in RTL, with and without a value.
          for (final title in [
            _l10n.settingsRowNavigation,
            _l10n.settingsRowCalendars,
          ]) {
            final card = find.descendant(
              of: _settingRow(title),
              matching: _card(),
            );
            final rect = tester.getRect(card);
            final chevron = tester.getRect(
              find.descendant(
                of: card,
                matching: find.byWidgetPredicate(
                  (w) => w is Icon && w.icon == AppIcons.chevronForward.regular,
                ),
              ),
            );
            if (rtl) {
              expect(
                chevron.left - rect.left,
                AppSpacing.lg,
                reason: 'R10: $title chevron mirrored',
              );
            } else {
              expect(
                rect.right - chevron.right,
                AppSpacing.lg,
                reason: 'R10: $title chevron at trailing inset',
              );
            }
          }
        },
        size: kPhone,
        textDirection: direction,
      );
    }
    semantics.dispose();
  });

  // R11-R11 ----------------------------------------------------------------
  settingsTest('R11-R11: the value stays inline only when it fits '
      '(PARAM:fit)', (tester) async {
    final semantics = _semantics(tester);
    final cases = <({double width, double scale})>[
      (width: 393, scale: 1.0),
      (width: 320, scale: 1.0),
      (width: 393, scale: 1.3),
      (width: 393, scale: 2.0),
      (width: 393, scale: 3.0),
    ];
    for (final c in cases) {
      final reason = '${c.width} dp x ${c.scale}';
      final h = SettingsV2Harness(
        settings: fxDemoSettings().copyWith(leaveByReminders: true),
        permissions: FakePermissionService(
          notifications: AppPermissionStatus.denied,
        ),
        accounts: _conn(),
      );
      await withHarness(
        tester,
        h,
        (h) async {
          final rows = <({String title, String value})>[
            (
              title: _l10n.settingsRowReminders,
              value: _l10n.settingsRemindersValueNotificationsOff,
            ),
            (
              title: _l10n.settingsRowCalendars,
              value: _l10n.settingsAccountNotConnected,
            ),
          ];
          for (final row in rows) {
            // At 3.0 the lower rows are not built until scrolled to.
            await _scrollIntoView(tester, _settingRow(row.title));
            final card = find.descendant(
              of: _settingRow(row.title),
              matching: _card(),
            );
            final cardRect = tester.getRect(card);
            final palette = tester.element(card).palette;
            final scaler = TextScaler.linear(c.scale);
            final lineHeight = AppTextStyles.rowLineHeight(scaler);
            final titleStyle = AppTextStyles.rowTitle(
              palette,
              height: lineHeight,
            );
            final valueStyle = AppTextStyles.attentionValue(
              palette,
              height: lineHeight,
            );
            final available =
                cardRect.width -
                2 * AppSpacing.lg -
                AppSizes.settingBadge -
                AppSpacing.md -
                AppSpacing.xs -
                AppSizes.iconMd;
            final needed =
                _measure(row.title, titleStyle, c.scale) +
                AppSpacing.md +
                _measure(row.value, valueStyle, c.scale) +
                AppSizes.iconSm +
                AppSpacing.xs;
            final inline = c.scale < 1.3 && needed <= available;

            final titleRect = tester.getRect(
              find.descendant(of: card, matching: find.text(row.title)),
            );
            final valueText = find.descendant(
              of: card,
              matching: find.text(row.value),
            );
            final valueRect = tester.getRect(valueText);
            final observedInline = valueRect.top < titleRect.bottom;
            expect(
              observedInline,
              inline,
              reason: '$reason: "${row.title}" inline',
            );
            if (!inline) {
              // The value line starts with the glyph when there is one (spec
              // 1.1: glyph and text move together), so the line's leading
              // edge is the glyph's, not the value Text's.
              final glyph = find.descendant(of: card, matching: _glyph());
              final lineLeft = glyph.evaluate().isEmpty
                  ? valueRect.left
                  : tester.getRect(glyph).left;
              expect(
                lineLeft,
                closeTo(titleRect.left, 0.5),
                reason: '$reason: stacked value line is leading-aligned',
              );
            }
            expect(
              tester.widget<Text>(valueText).overflow,
              isNot(TextOverflow.ellipsis),
              reason: '$reason: no ellipsis',
            );
          }
          expect(tester.takeException(), isNull, reason: reason);
        },
        size: Size(c.width, 852),
        textScale: c.scale,
      );
    }
    semantics.dispose();
  });

  // R11-R11 (long title) ----------------------------------------------------
  // No English row title with a value is long enough to test the wrap, so the
  // row is pumped on its own with a long title (the page rows are unchanged).
  settingsTest('R11-R11: a long row title at 320 dp x 2.0 wraps and the value '
      'stacks below it without overflow', (tester) async {
    const title = 'Calendar accounts and how they sync with your day';
    final value = _l10n.settingsAccountNotConnected;
    await pumpUi(
      tester,
      Builder(
        builder: (context) => SettingRow(
          icon: AppIcons.calendar,
          badgeColor: context.palette.badgeRed,
          title: title,
          value: value,
        ),
      ),
      size: const Size(320, 852),
      textScale: 2.0,
      center: false,
    );
    expect(tester.takeException(), isNull, reason: 'no overflow');
    final rowRect = tester.getRect(find.byType(SettingRow));
    final titleRect = tester.getRect(find.text(title));
    final valueRect = tester.getRect(find.text(value));
    expect(
      valueRect.top,
      greaterThanOrEqualTo(titleRect.bottom - 0.5),
      reason: 'the value stacks below the title',
    );
    expect(_insideRect(titleRect, rowRect), isTrue, reason: 'title in row');
    expect(_insideRect(valueRect, rowRect), isTrue, reason: 'value in row');
    expect(
      tester.widget<Text>(find.text(value)).overflow,
      isNot(TextOverflow.ellipsis),
      reason: 'no ellipsis',
    );
  });

  // R11-R12/R26 ------------------------------------------------------------
  settingsTest('R11-R12/R26: a row reads as one button labelled by its title '
      'and valued by its value; the glyph is not read', (tester) async {
    final semantics = _semantics(tester);
    final cases =
        <
          ({
            String title,
            String? value,
            bool glyph,
            Map<CalendarSource, CalendarConnection>? conn,
            bool remindersOn,
            AppPermissionStatus notifications,
          })
        >[
          (
            title: _l10n.settingsRowNavigation,
            value: null,
            glyph: false,
            conn: null,
            remindersOn: false,
            notifications: AppPermissionStatus.granted,
          ),
          (
            title: _l10n.settingsRowCalendars,
            value: _l10n.settingsAccountNeedsSignIn,
            glyph: true,
            conn: {_google: CalendarConnection.needsReauth},
            remindersOn: false,
            notifications: AppPermissionStatus.granted,
          ),
          (
            title: _l10n.settingsRowCalendars,
            value: _l10n.settingsAccountNotConnected,
            glyph: true,
            conn: {_google: CalendarConnection.signedOut},
            remindersOn: false,
            notifications: AppPermissionStatus.granted,
          ),
          (
            title: _l10n.settingsRowCalendars,
            value: _l10n.settingsAccountChecking,
            glyph: false,
            conn: {_google: CalendarConnection.connecting},
            remindersOn: false,
            notifications: AppPermissionStatus.granted,
          ),
          (
            title: _l10n.settingsRowReminders,
            value: _l10n.settingsRemindersValueNotificationsOff,
            glyph: true,
            conn: null,
            remindersOn: true,
            notifications: AppPermissionStatus.denied,
          ),
        ];
    for (final direction in TextDirection.values) {
      final rtl = direction == TextDirection.rtl;
      for (final c in cases) {
        final h = SettingsV2Harness(
          settings: fxDemoSettings().copyWith(leaveByReminders: c.remindersOn),
          permissions: FakePermissionService(notifications: c.notifications),
          accounts: _conn(c.conn ?? const {}),
        );
        await withHarness(tester, h, (h) async {
          final node = nodeData(tester, c.title);
          final reason = '${c.title} / ${c.value} / $direction';
          expect(node.label, c.title, reason: reason);
          expect(node.value, c.value ?? '', reason: reason);
          expect(node.hint, '', reason: reason);
          expect(isButtonNode(node), isTrue, reason: reason);
          expect(
            nodesLabelled(tester, c.title).single.hasChildren,
            isFalse,
            reason: '$reason: tile, glyph and chevron are not in the tree',
          );
          // Scoped to the row: Calendars and Reminders can both show a glyph.
          final rowGlyph = find.descendant(
            of: _settingRow(c.title),
            matching: _glyph(),
          );
          expect(
            rowGlyph,
            c.glyph ? findsOne : findsNothing,
            reason: '$reason: glyph of the row',
          );
          if (c.glyph) {
            final glyph = tester.getRect(rowGlyph);
            final text = tester.getRect(
              find.descendant(
                of: _settingRow(c.title),
                matching: find.text(c.value!),
              ),
            );
            expect(glyph.size, const Size.square(AppSizes.iconSm));
            if (rtl) {
              expect(glyph.left - text.right, AppSpacing.xs, reason: reason);
            } else {
              expect(text.left - glyph.right, AppSpacing.xs, reason: reason);
            }
          }
        }, textDirection: direction);
      }
    }
    semantics.dispose();
  });

  // R11-R13 ----------------------------------------------------------------
  settingsTest('R11-R13: a disconnect button shows only for a connected, '
      're-auth or connecting account (PARAM:visibility)', (tester) async {
    for (final source in [_google, _ms]) {
      for (final c in CalendarConnection.values) {
        final shown =
            c == CalendarConnection.connected ||
            c == CalendarConnection.needsReauth ||
            c == CalendarConnection.connecting;
        final h = SettingsV2Harness(
          accounts: _conn({source: c, _apple: CalendarConnection.connected}),
        );
        await withHarness(tester, h, (h) async {
          final reason = '${source.name} ${c.name}';
          expect(
            _disconnect(source),
            shown ? findsOne : findsNothing,
            reason: reason,
          );
          expect(_disconnect(_apple), findsNothing, reason: reason);
        }, location: _calendarsRoute);
      }
    }
  });

  // R11-R14 ----------------------------------------------------------------
  settingsTest('R11-R14: the disconnect sheet replaces Remove; Cancel, scrim '
      'and back change nothing; Disconnect is the only confirm', (
    tester,
  ) async {
    final h = SettingsV2Harness();
    await withHarness(tester, h, (h) async {
      for (final dismiss in <Future<void> Function()>[
        () async => tester.tap(_action(_l10n.commonCancel)),
        () async => tester.tapAt(const Offset(5, 5)),
        () async => tester.binding.handlePopRoute(),
      ]) {
        await tester.tap(_disconnect(_google));
        await tester.pumpAndSettle();
        expect(
          find.text(_l10n.calendarDisconnectConfirmTitle(_name(_google))),
          findsOne,
        );
        expect(find.text('Remove calendar account?'), findsNothing);
        expect(find.text('Remove'), findsNothing);
        await dismiss();
        await tester.pumpAndSettle();
        expect(h.accounts.disconnectCalls, isEmpty);
        expect(
          h.accounts.state[_google]!.connection,
          CalendarConnection.connected,
        );
      }
      await _disconnectViaSheet(tester, _google);
      expect(h.accounts.disconnectCalls, [_google]);
    }, location: _calendarsRoute);

    final connecting = SettingsV2Harness(
      accounts: _conn({_google: CalendarConnection.connecting}),
    );
    await withHarness(tester, connecting, (h) async {
      await _disconnectViaSheet(tester, _google);
      expect(h.accounts.disconnectCalls, [
        _google,
      ], reason: 'connecting variant');
    }, location: _calendarsRoute);
  });

  // R11-R15/R28 -------------------------------------------------------------
  settingsTest('R11-R15/R28: a busy disconnect keeps its button, ignores taps '
      'and announces once', (tester) async {
    final semantics = _semantics(tester);
    final log = AnnouncementLog(tester);
    A11yAnnouncer.reset();
    addTearDown(A11yAnnouncer.reset);
    final h = SettingsV2Harness(
      accounts: _conn({
        _google: CalendarConnection.connected,
        _ms: CalendarConnection.connected,
      }),
    );
    h.accounts.disconnectGate = Completer<void>();
    await withHarness(tester, h, (h) async {
      final busyLabel = _l10n.settingsDisconnectingSource(_name(_google));
      final busyAnnounced = busyLabel.replaceAll('…', '');
      final before = tester.element(_disconnect(_google));
      await tester.tap(_disconnect(_google));
      await tester.pumpAndSettle();
      await tester.tap(_action(_l10n.calendarDisconnect));
      await _settle(tester);

      expect(find.text(busyLabel), findsOne);
      expect(find.byType(CircularProgressIndicator), findsWidgets);
      expect(
        identical(tester.element(_disconnect(_google)), before),
        isTrue,
        reason: 'same widget identity idle and busy',
      );
      expect(
        tester.getSize(_disconnect(_google)).height,
        greaterThanOrEqualTo(AppSizes.minTapTarget),
      );
      final busyNode = nodeData(tester, busyAnnounced);
      expect(isEnabledNode(busyNode), isFalse);
      expect(isButtonNode(busyNode), isTrue);

      // A second tap on the busy button opens no sheet and runs no disconnect.
      await tester.tap(_disconnect(_google), warnIfMissed: false);
      await _settle(tester);
      expect(_action(_l10n.calendarDisconnect), findsNothing);
      expect(h.accounts.disconnectCalls, hasLength(1));

      // The other source's button stays active.
      expect(
        isEnabledNode(
          nodeData(tester, _l10n.settingsDisconnectSource(_name(_ms))),
        ),
        isTrue,
      );

      // The controller refuses a second run while one is in flight.
      final first = h.container
          .read(calendarDisconnectControllerProvider.notifier)
          .run(_google);
      final second = await h.container
          .read(calendarDisconnectControllerProvider.notifier)
          .run(_google);
      expect(second, isNull);
      h.accounts.disconnectGate!.complete();
      await first;
      await _settle(tester);

      final busyEntries = log.entries
          .where((e) => e.message == busyAnnounced)
          .toList();
      expect(busyEntries, hasLength(1), reason: 'announced once');
      expect(busyEntries.single.assertive, isFalse, reason: 'polite');
    }, location: _calendarsRoute);
    semantics.dispose();
  });

  // R11-R16 ----------------------------------------------------------------
  settingsTest('R11-R16: a sign-in answer that arrives after a disconnect does '
      'not revive the source', (tester) async {
    final semantics = _semantics(tester);
    final h = SettingsV2Harness();
    h.accounts.connectGate = Completer<void>();
    await withHarness(tester, h, (h) async {
      unawaited(h.accounts.connect(_google));
      await _settle(tester);
      expect(_disconnect(_google), findsOne, reason: 'connecting shows it');

      await _disconnectViaSheet(tester, _google);
      expect(h.accounts.disconnectCalls, [_google]);

      h.accounts.connectGate!.complete();
      await _settle(tester);

      expect(
        find.descendant(
          of: _sourceRow(_google),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsNothing,
        reason: 'spinner stopped',
      );
      expect(
        find.descendant(
          of: _sourceRow(_google),
          matching: find.text(_l10n.settingsAccountNotConnected),
        ),
        findsOne,
      );
      expect(_disconnect(_google), findsNothing);
      expect(
        h.accounts.state[_google]!.connection,
        CalendarConnection.signedOut,
        reason: 'the late Ok does not make it connected',
      );

      // The page accepts a row tap again (the local connecting flag cleared).
      await tester.tap(_sourceRow(_google));
      await _settle(tester);
      expect(h.accounts.connectCalls, hasLength(2));
    }, location: _calendarsRoute);
    semantics.dispose();
  });

  // R11-R17 ----------------------------------------------------------------
  test('R11-R17: a remote sign-out that never answers is given up at the '
      'deadline', () async {
    final cache = FakeCalendarCache();
    final google = _HangingSignOut(source: _google)
      ..account = accountOf(_google);
    final container = ProviderContainer(
      overrides: [
        calendarProvidersProvider.overrideWithValue({
          _google: google,
          _ms: FakeCalendarProvider(source: _ms),
        }),
        calendarCacheProvider.overrideWithValue(cache),
        calendarDisconnectTimeoutProvider.overrideWithValue(
          const Duration(milliseconds: 50),
        ),
      ],
      retry: noProviderRetry,
    );
    addTearDown(container.dispose);
    final accounts = container.read(calendarAccountsProvider.notifier);
    await accounts.restoreAll();
    expect(
      container.read(calendarAccountsProvider)[_google]!.connection,
      CalendarConnection.connected,
    );

    final result = await accounts
        .disconnect(_google)
        .timeout(const Duration(seconds: 5));

    expect(result.isOk, isTrue);
    expect(
      container.read(calendarAccountsProvider)[_google]!.connection,
      CalendarConnection.signedOut,
    );
  });

  // R11-R18 ----------------------------------------------------------------
  test('R11-R18: a disconnect clears the cache of its source for every remote '
      'outcome (PARAM:remote-outcome)', () async {
    for (final remote in _Remote.values) {
      final cache = FakeCalendarCache();
      final container = ProviderContainer(
        overrides: [
          calendarProvidersProvider.overrideWithValue({
            _google: _googleProvider(remote),
            _ms: FakeCalendarProvider(source: _ms)..account = accountOf(_ms),
          }),
          calendarCacheProvider.overrideWithValue(cache),
          calendarDisconnectTimeoutProvider.overrideWithValue(
            const Duration(milliseconds: 50),
          ),
        ],
        retry: noProviderRetry,
      );
      addTearDown(container.dispose);
      final accounts = container.read(calendarAccountsProvider.notifier);
      await accounts.restoreAll();
      for (final source in [_google, _ms]) {
        await cache.applyPage(
          source,
          'cal-1',
          ProviderEventsPage(
            upserts: [timedEvent('${source.name}:e1')],
            nextSyncToken: 't',
            fullResync: true,
          ),
          window: (
            startUtc: DateTime.utc(2026, 11, 15, 8),
            endUtc: DateTime.utc(2026, 12, 16, 8),
          ),
        );
      }

      await accounts.disconnect(_google);

      final reason = remote.name;
      expect(
        await cache.eventsFor(_google, {'cal-1'}),
        isEmpty,
        reason: reason,
      );
      expect(await cache.syncState(_google, 'cal-1'), isNull, reason: reason);
      expect(
        await cache.eventsFor(_ms, {'cal-1'}),
        hasLength(1),
        reason: '$reason: Microsoft untouched',
      );
      expect(
        container.read(calendarAccountsProvider)[_google]!.connection,
        CalendarConnection.signedOut,
        reason: reason,
      );
    }
  });

  // R11-R19 ----------------------------------------------------------------
  settingsTest('R11-R19: a remote sign-out failure after disconnect shows no '
      'error (PARAM:remote-outcome)', (tester) async {
    final semantics = _semantics(tester);
    // The real disconnect answers only Ok or Err(storage) (notConfigured for
    // an unavailable source, which is not a remote failure), so only those.
    final outcomes = <AppFailure?>[null, const AppFailure.storage()];
    for (final failure in outcomes) {
      final h = SettingsV2Harness();
      h.accounts.disconnectResult = failure == null
          ? const Ok<void, AppFailure>(null)
          : Err<void, AppFailure>(failure);
      await withHarness(tester, h, (h) async {
        await _disconnectViaSheet(tester, _google);
        final reason = failure?.toString() ?? 'Ok';
        expect(h.toasts.current, isNull, reason: reason);
        expect(find.byType(SnackBar), findsNothing, reason: reason);
        expect(find.byType(AppBanner), findsNothing, reason: reason);
        expect(
          find.descendant(
            of: _sourceRow(_google),
            matching: find.text(_l10n.settingsAccountNotConnected),
          ),
          findsOne,
          reason: reason,
        );
      }, location: _calendarsRoute);
    }
    semantics.dispose();
  });

  // R11-R20 ----------------------------------------------------------------
  settingsTest('R11-R20: after a disconnect the source has no button and the '
      'others keep theirs', (tester) async {
    final semantics = _semantics(tester);
    final h = SettingsV2Harness(
      accounts: _conn({
        _google: CalendarConnection.connected,
        _ms: CalendarConnection.connected,
      }),
    );
    await withHarness(tester, h, (h) async {
      await _disconnectViaSheet(tester, _google);
      expect(_disconnect(_google), findsNothing);
      expect(
        find.descendant(
          of: _sourceRow(_google),
          matching: find.text(_l10n.settingsAccountNotConnected),
        ),
        findsOne,
      );
      expect(_disconnect(_ms), findsOne);
    }, location: _calendarsRoute);
    semantics.dispose();
  });

  // R11-R21 ----------------------------------------------------------------
  settingsTest('R11-R21: the fallback follows Google or Microsoft, then the '
      'platform default (PARAM:fallback); the confirm sets it', (tester) async {
    final semantics = _semantics(tester);
    final cases =
        <
          ({
            String name,
            CalendarSource source,
            CalendarSource active,
            TargetPlatform platform,
            Map<CalendarSource, CalendarConnection> conn,
            CalendarSource? expected,
          })
        >[
          (
            name: 'iOS Google active, Microsoft connected',
            source: _google,
            active: _google,
            platform: TargetPlatform.iOS,
            conn: {
              _google: CalendarConnection.connected,
              _ms: CalendarConnection.connected,
            },
            expected: _ms,
          ),
          (
            name: 'iOS Microsoft active, Google connected',
            source: _ms,
            active: _ms,
            platform: TargetPlatform.iOS,
            conn: {
              _google: CalendarConnection.connected,
              _ms: CalendarConnection.connected,
            },
            expected: _google,
          ),
          (
            name: 'iOS Google only',
            source: _google,
            active: _google,
            platform: TargetPlatform.iOS,
            conn: {_google: CalendarConnection.connected},
            expected: _apple,
          ),
          (
            name: 'Android Google only',
            source: _google,
            active: _google,
            platform: TargetPlatform.android,
            conn: {_google: CalendarConnection.connected},
            expected: null,
          ),
          (
            name: 'Android Microsoft active, Google needs re-auth',
            source: _ms,
            active: _ms,
            platform: TargetPlatform.android,
            conn: {
              _google: CalendarConnection.needsReauth,
              _ms: CalendarConnection.connected,
            },
            expected: _google,
          ),
          (
            name: 'iOS Google active, Microsoft connecting',
            source: _google,
            active: _google,
            platform: TargetPlatform.iOS,
            conn: {
              _google: CalendarConnection.connected,
              _ms: CalendarConnection.connecting,
            },
            expected: _apple,
          ),
          (
            name: 'disconnected source is not active',
            source: _google,
            active: _ms,
            platform: TargetPlatform.iOS,
            conn: {
              _google: CalendarConnection.connected,
              _ms: CalendarConnection.connected,
            },
            expected: null,
          ),
          (
            name: 'iOS Microsoft active, Google needs re-auth, Apple connected',
            source: _ms,
            active: _ms,
            platform: TargetPlatform.iOS,
            conn: {
              _google: CalendarConnection.needsReauth,
              _ms: CalendarConnection.connected,
              _apple: CalendarConnection.connected,
            },
            expected: _apple,
          ),
        ];
    for (final c in cases) {
      expect(
        disconnectFallback(
          source: c.source,
          activeSource: c.active,
          accounts: _conn(c.conn),
          platform: c.platform,
        ),
        c.expected,
        reason: c.name,
      );
    }

    // The confirm sets the active source to the fallback, and the root
    // Calendars value follows (R1).
    final h = SettingsV2Harness(
      accounts: _conn({
        _google: CalendarConnection.connected,
        _ms: CalendarConnection.connected,
      }),
    );
    await withHarness(tester, h, (h) async {
      await _disconnectViaSheet(tester, _google);
      expect(h.state.activeSource, _ms);
      expect(h.container.read(rootAttentionProvider).calendars, isNull);
    }, location: _calendarsRoute);
    semantics.dispose();
  });

  // R11-R22 ----------------------------------------------------------------
  settingsTest('R11-R22: falling back to an Apple calendar that is not asked '
      'does not prompt by itself', (tester) async {
    final semantics = _semantics(tester);
    final permissions = FakePermissionService(
      calendar: CalendarPermissionState.notDetermined,
    );
    final h = SettingsV2Harness(
      accounts: _conn({_google: CalendarConnection.connected}),
      permissions: permissions,
    );
    await withHarness(tester, h, (h) async {
      await _disconnectViaSheet(tester, _google);
      expect(permissions.requests, isEmpty, reason: 'no OS prompt');
      expect(h.accounts.connectCalls, isNot(contains(_apple)));

      // Root row, after a re-pump at the root.
      await h.pump(tester, size: kPhone);
      _expectRootRow(
        tester,
        _l10n.settingsRowCalendars,
        value: _l10n.settingsAccountNotConnected,
        glyph: true,
        reason: 'root after fallback',
      );

      await h.pump(tester, location: _calendarsRoute, size: kPhone);
      // Two pumps so the page finishes its route and banner animations
      // before the tap; the tap target is the AppButton, found by widget.
      await _settle(tester);
      await _settle(tester);
      final allow = find.descendant(
        of: find.byType(AppBanner),
        matching: _action(_l10n.calendarPickerAllow),
      );
      expect(allow, findsOne);
      expect(
        permissions.requests,
        isEmpty,
        reason: 'no OS prompt before the user taps Allow',
      );
      await tester.tap(allow);
      await _settle(tester);
      // Allow runs the same path as selecting Apple: connect(apple), which
      // requests EventKit access. The page never calls the permission service.
      expect(h.accounts.connectCalls, [_apple]);
    }, location: _calendarsRoute);
    semantics.dispose();
  });

  // R11-R23/R30 ------------------------------------------------------------
  settingsTest('R11-R23/R30: the Accounts section lists Manage, then the '
      'disconnect buttons, in order (PARAM:order)', (tester) async {
    final semantics = _semantics(tester);
    final cases =
        <
          ({
            String name,
            TargetPlatform platform,
            CalendarPermissionState apple,
            Map<CalendarSource, CalendarConnection> conn,
            List<String> order,
          })
        >[
          (
            name: 'iOS full access, both connected',
            platform: TargetPlatform.iOS,
            apple: CalendarPermissionState.fullAccess,
            conn: {
              _google: CalendarConnection.connected,
              _ms: CalendarConnection.connected,
            },
            order: [
              _l10n.settingsManageInIosSettings,
              _l10n.settingsDisconnectSource(_name(_google)),
              _l10n.settingsDisconnectSource(_name(_ms)),
            ],
          ),
          (
            name: 'iOS, Google only',
            platform: TargetPlatform.iOS,
            apple: CalendarPermissionState.fullAccess,
            conn: {_google: CalendarConnection.connected},
            order: [
              _l10n.settingsManageInIosSettings,
              _l10n.settingsDisconnectSource(_name(_google)),
            ],
          ),
          (
            name: 'Android, both connected',
            platform: TargetPlatform.android,
            apple: CalendarPermissionState.fullAccess,
            conn: {
              _google: CalendarConnection.connected,
              _ms: CalendarConnection.connected,
            },
            order: [
              _l10n.settingsDisconnectSource(_name(_google)),
              _l10n.settingsDisconnectSource(_name(_ms)),
            ],
          ),
        ];
    for (final c in cases) {
      debugDefaultTargetPlatformOverride = c.platform;
      final h = SettingsV2Harness(
        accounts: _conn(c.conn),
        permissions: FakePermissionService(calendar: c.apple),
      );
      await withHarness(tester, h, (h) async {
        final reason = c.name;
        expect(
          _sectionLabel(_l10n.settingsAccountsTitle),
          findsOne,
          reason: reason,
        );
        expect(
          nodesLabelled(
            tester,
            _l10n.settingsAccountsTitle,
          ).single.getSemanticsData().flagsCollection.isHeader,
          isTrue,
          reason: '$reason: header flag',
        );
        expect(verticalOrder(tester, c.order), c.order, reason: reason);
        final traversal = semanticsNodesWhere(
          tester,
          (_, d) => c.order.contains(d.label),
        ).map((n) => n.getSemanticsData().label).toList();
        expect(traversal, c.order, reason: '$reason: traversal order');
        final header = tester.getTopLeft(
          _sectionLabel(_l10n.settingsAccountsTitle),
        );
        for (final button in [
          if (c.order.contains(_l10n.settingsManageInIosSettings)) _manage(),
          _disconnect(_google),
          _disconnect(_ms),
        ].where((f) => f.evaluate().isNotEmpty)) {
          expect(tester.getTopLeft(button).dx, header.dx, reason: reason);
          expect(
            tester.getSize(button).height,
            greaterThanOrEqualTo(AppSizes.minTapTarget),
            reason: reason,
          );
        }
      }, location: _calendarsRoute);
    }

    // Nothing to show: no header.
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final empty = SettingsV2Harness(accounts: _conn());
    await withHarness(tester, empty, (h) async {
      expect(_sectionLabel(_l10n.settingsAccountsTitle), findsNothing);
    }, location: _calendarsRoute);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final hiddenManage = SettingsV2Harness(
      accounts: _conn(),
      permissions: FakePermissionService(
        calendar: CalendarPermissionState.notDetermined,
      ),
      settings: fxDemoSettings(activeSource: _apple),
    );
    await withHarness(tester, hiddenManage, (h) async {
      expect(_manage(), findsNothing);
      expect(_sectionLabel(_l10n.settingsAccountsTitle), findsNothing);
    }, location: _calendarsRoute);
    semantics.dispose();
  });

  // R11-R24 ----------------------------------------------------------------
  settingsTest('R11-R24: large text wraps the account buttons and keeps 48 dp '
      '(PARAM:scale)', (tester) async {
    final semantics = _semantics(tester);
    final heights = <double, double>{};
    for (final scale in [1.0, 1.3, 2.0, 3.0]) {
      final h = SettingsV2Harness(
        accounts: _conn({
          _google: CalendarConnection.connected,
          _ms: CalendarConnection.connected,
        }),
      );
      h.accounts.disconnectGate = Completer<void>();
      await withHarness(
        tester,
        h,
        (h) async {
          await tester.pump();
          await _scrollIntoView(tester, _disconnect(_ms));
          await _centreOnScreen(tester, _disconnect(_ms));
          await tester.tap(_disconnect(_ms));
          await tester.pumpAndSettle();
          // The sheet's confirm button is taller at 2.0 scale and sits below
          // the 640 dp viewport until its own scrollable brings it up.
          await _centreOnScreen(tester, _action(_l10n.calendarDisconnect));
          await tester.tap(_action(_l10n.calendarDisconnect));
          await _settle(tester);

          final busy = _l10n.settingsDisconnectingSource(_name(_ms));
          expect(tester.takeException(), isNull, reason: 'scale $scale');
          await _scrollIntoView(tester, _disconnect(_ms));
          final busyRect = tester.getRect(_disconnect(_ms));
          heights[scale] = busyRect.height;
          expect(
            busyRect.height,
            greaterThanOrEqualTo(AppSizes.minTapTarget),
            reason: 'scale $scale',
          );
          expect(
            tester.widget<Text>(find.text(busy)).overflow,
            isNot(TextOverflow.ellipsis),
            reason: 'scale $scale: no ellipsis',
          );
          final expectedHeight = scale >= 2.0 ? 1.4 : 1.2;
          expect(
            tester.widget<Text>(find.text(busy)).style?.height,
            expectedHeight,
            reason: 'scale $scale: buttonLabel line height',
          );
          await _scrollIntoView(tester, _manage());
          expect(_manage(), findsOne);
          expect(
            tester.getSize(_manage()).height,
            greaterThanOrEqualTo(AppSizes.minTapTarget),
          );
          h.accounts.disconnectGate!.complete();
          await _settle(tester);
        },
        size: kSmallPhone,
        textScale: scale,
        location: _calendarsRoute,
      );
    }
    expect(
      heights[3.0]!,
      greaterThan(heights[1.0]!),
      reason: 'the busy label wraps at 3.0',
    );
    semantics.dispose();
  });

  // R11-R25 ----------------------------------------------------------------
  settingsTest('R11-R25: the Reminders value shows only when leave-by is on '
      'and notifications are denied (PARAM:reminders)', (tester) async {
    final semantics = _semantics(tester);
    for (final leave in [true, false]) {
      for (final status in [
        AppPermissionStatus.denied,
        AppPermissionStatus.granted,
        AppPermissionStatus.notDetermined,
        null, // loading
      ]) {
        final permissions = FakePermissionService(
          notifications: status ?? AppPermissionStatus.granted,
        );
        final h = SettingsV2Harness(
          settings: fxDemoSettings().copyWith(leaveByReminders: leave),
          permissions: permissions,
          overrides: [
            if (status == null)
              permissionStatusNotifierProvider.overrideWith(
                _LoadingPermissionStatusNotifier.new,
              ),
          ],
        );
        final reason =
            'leave $leave, notifications ${status?.name ?? 'loading'}';
        await withHarness(tester, h, (h) async {
          final show = leave && status == AppPermissionStatus.denied;
          _expectRootRow(
            tester,
            _l10n.settingsRowReminders,
            value: show ? _l10n.settingsRemindersValueNotificationsOff : null,
            glyph: show,
            reason: reason,
          );

          // Allow it in iOS Settings and come back: the value goes.
          permissions.notifications = AppPermissionStatus.granted;
          await permissions.onAppResumed();
          await tester.pumpAndSettle();
          _expectRootRow(
            tester,
            _l10n.settingsRowReminders,
            value: null,
            glyph: false,
            reason: '$reason after resume',
          );

          await tester.tap(_settingRow(_l10n.settingsRowReminders));
          await tester.pumpAndSettle();
          expect(h.location, AppRoutes.settingsReminders, reason: reason);
        });
      }
    }
    semantics.dispose();
  });

  // R11-R27 ----------------------------------------------------------------
  settingsTest('R11-R27: focus stays on the source row after a disconnect', (
    tester,
  ) async {
    final semantics = _semantics(tester);
    final h = SettingsV2Harness(
      accounts: _conn({
        _google: CalendarConnection.connected,
        _ms: CalendarConnection.signedOut,
      }),
    );
    await withHarness(tester, h, (h) async {
      await _disconnectViaSheet(tester, _google);
      final focused = FocusManager.instance.primaryFocus?.context;
      expect(focused, isNotNull, reason: 'something has focus');
      var inRow = false;
      focused!.visitAncestorElements((element) {
        if (element.widget.key == const ValueKey('source-row-google')) {
          inRow = true;
          return false;
        }
        return true;
      });
      expect(inRow, isTrue, reason: 'focus is in source-row-google');
    }, location: _calendarsRoute);
    semantics.dispose();
  });

  settingsTest('R11-R27: a page left during a disconnect raises no error and '
      'takes no focus', (tester) async {
    final semantics = _semantics(tester);
    final h = SettingsV2Harness(
      accounts: _conn({_google: CalendarConnection.connected}),
    );
    h.accounts.disconnectGate = Completer<void>();
    await withHarness(tester, h, (h) async {
      await tester.tap(_disconnect(_google));
      await tester.pumpAndSettle();
      await tester.tap(_action(_l10n.calendarDisconnect));
      await _settle(tester);

      await tester.binding.handlePopRoute();
      await _settle(tester);
      expect(_sourceRow(_google), findsNothing);

      h.accounts.disconnectGate!.complete();
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(
        _sourceRow(_google),
        findsNothing,
        reason: 'no focus request brought the page back',
      );
    }, location: _calendarsRoute);
    semantics.dispose();
  });

  // R11-R29 ----------------------------------------------------------------
  settingsTest('R11-R29: one polite finish announcement names the applied '
      'source (PARAM:announce)', (tester) async {
    final semantics = _semantics(tester);
    final rows =
        <
          ({
            String name,
            TargetPlatform platform,
            CalendarSource active,
            bool msConnected,
            String? fallbackName,
            bool appleNotAsked,
          })
        >[
          (
            name: 'iOS Google active, Microsoft connected',
            platform: TargetPlatform.iOS,
            active: _google,
            msConnected: true,
            fallbackName: _name(_ms),
            appleNotAsked: false,
          ),
          (
            name: 'iOS Google only (Apple not asked)',
            platform: TargetPlatform.iOS,
            active: _google,
            msConnected: false,
            fallbackName: _name(_apple),
            appleNotAsked: true,
          ),
          (
            name: 'Android Google only',
            platform: TargetPlatform.android,
            active: _google,
            msConnected: false,
            fallbackName: null,
            appleNotAsked: false,
          ),
          (
            name: 'Android Microsoft active, Google connected',
            platform: TargetPlatform.android,
            active: _ms,
            msConnected: true,
            fallbackName: null,
            appleNotAsked: false,
          ),
          (
            name: 'iOS Microsoft active, Google connected',
            platform: TargetPlatform.iOS,
            active: _ms,
            msConnected: true,
            fallbackName: null,
            appleNotAsked: false,
          ),
        ];
    for (final remote in _Remote.values) {
      for (final r in rows) {
        final reason = '${r.name} / ${remote.name}';
        debugDefaultTargetPlatformOverride = r.platform;
        A11yAnnouncer.reset();
        final log = AnnouncementLog(tester);
        final h = SettingsV2Harness(
          settings: fxDemoSettings(activeSource: r.active),
          permissions: FakePermissionService(
            calendar: r.appleNotAsked
                ? CalendarPermissionState.notDetermined
                : CalendarPermissionState.fullAccess,
          ),
          overrides: _realAccounts(
            remote: remote,
            microsoftConnected: r.msConnected,
          ),
        );
        await withHarness(tester, h, (h) async {
          await h.container
              .read(calendarAccountsProvider.notifier)
              .restoreAll();
          await tester.pump();
          await _disconnectViaSheet(tester, _google);
          await tester.pump(const Duration(seconds: 1));

          final plain = _l10n.settingsSourceDisconnected(_name(_google));
          final fallbackText = r.fallbackName == null
              ? null
              : _l10n.settingsSourceDisconnectedFallback(
                  _name(_google),
                  r.fallbackName!,
                );
          final expected = fallbackText ?? plain;
          final finishes = log.entries
              .where((e) => e.message.contains('disconnected'))
              .toList();
          expect(finishes, hasLength(1), reason: reason);
          expect(finishes.single.message, expected, reason: reason);
          expect(finishes.single.assertive, isFalse, reason: reason);
          final busyIndex = log.entries.indexWhere(
            (e) => e.message.startsWith(
              _l10n
                  .settingsDisconnectingSource(_name(_google))
                  .replaceAll('…', ''),
            ),
          );
          expect(
            busyIndex,
            lessThan(log.entries.indexOf(finishes.single)),
            reason: '$reason: finish after "Disconnecting"',
          );
          if (r.appleNotAsked) {
            expect(
              find.text(_l10n.calendarPickerNotAllowed),
              findsOne,
              reason: '$reason: banner after the Apple fallback',
            );
          }
        }, location: _calendarsRoute);
        log.clear();
      }
    }
    semantics.dispose();
  });

  // R11-R31 ----------------------------------------------------------------
  settingsTest('R11-R31: the sheet names the fallback when there is one, and '
      'the confirm announces the applied one (PARAM:sheetbody)', (
    tester,
  ) async {
    final semantics = _semantics(tester);
    final cases =
        <
          ({
            String name,
            TargetPlatform platform,
            CalendarSource active,
            CalendarConnection googleConn,
            bool msConnected,
            String? bodyFallback,
          })
        >[
          (
            name: 'iOS Google active, Microsoft connected',
            platform: TargetPlatform.iOS,
            active: _google,
            googleConn: CalendarConnection.connected,
            msConnected: true,
            bodyFallback: 'Microsoft',
          ),
          (
            name: 'Google not active',
            platform: TargetPlatform.iOS,
            active: _ms,
            googleConn: CalendarConnection.connected,
            msConnected: true,
            bodyFallback: null,
          ),
          (
            name: 'Android Google only',
            platform: TargetPlatform.android,
            active: _google,
            googleConn: CalendarConnection.connected,
            msConnected: false,
            bodyFallback: null,
          ),
          (
            name: 'connecting and active, Microsoft connected',
            platform: TargetPlatform.iOS,
            active: _google,
            googleConn: CalendarConnection.connecting,
            msConnected: true,
            bodyFallback: 'Microsoft',
          ),
        ];
    for (final c in cases) {
      debugDefaultTargetPlatformOverride = c.platform;
      A11yAnnouncer.reset();
      final log = AnnouncementLog(tester);
      final h = SettingsV2Harness(
        settings: fxDemoSettings(activeSource: c.active),
        accounts: _conn({
          _google: c.googleConn,
          if (c.msConnected) _ms: CalendarConnection.connected,
        }),
      );
      await withHarness(tester, h, (h) async {
        await tester.tap(_disconnect(_google));
        await tester.pumpAndSettle();
        final body = c.bodyFallback == null
            ? _l10n.calendarDisconnectConfirmBody
            : _l10n.calendarDisconnectConfirmBodyFallback(c.bodyFallback!);
        expect(find.text(body), findsOne, reason: c.name);
        expect(
          find.text(_l10n.calendarDisconnectConfirmTitle(_name(_google))),
          findsOne,
          reason: c.name,
        );
        expect(_action(_l10n.calendarDisconnect), findsOne, reason: c.name);
        await tester.tap(_action(_l10n.calendarDisconnect));
        await _settle(tester);
        expect(
          log.entries.map((e) => e.message),
          contains(
            c.bodyFallback == null
                ? _l10n.settingsSourceDisconnected(_name(_google))
                : _l10n.settingsSourceDisconnectedFallback(
                    _name(_google),
                    c.bodyFallback!,
                  ),
          ),
          reason: c.name,
        );
      }, location: _calendarsRoute);
      log.clear();
    }

    // Fallback changes while the sheet is open: Microsoft signs out, so the
    // confirm announces Apple, not the Microsoft named at open.
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    A11yAnnouncer.reset();
    final log = AnnouncementLog(tester);
    final stale = SettingsV2Harness(
      settings: fxDemoSettings(activeSource: _google),
      accounts: _conn({
        _google: CalendarConnection.connected,
        _ms: CalendarConnection.connected,
      }),
    );
    await withHarness(tester, stale, (h) async {
      await tester.tap(_disconnect(_google));
      await tester.pumpAndSettle();
      expect(
        find.text(_l10n.calendarDisconnectConfirmBodyFallback('Microsoft')),
        findsOne,
      );
      h.accounts.setConnection(_ms, CalendarConnection.signedOut);
      await tester.pump();
      await tester.tap(_action(_l10n.calendarDisconnect));
      await _settle(tester);
      expect(
        log.entries.map((e) => e.message),
        contains(
          _l10n.settingsSourceDisconnectedFallback(
            _name(_google),
            _name(_apple),
          ),
        ),
      );
    }, location: _calendarsRoute);
    semantics.dispose();
  });

  // R11-R32 ----------------------------------------------------------------
  settingsTest('R11-R32: the Apple banner matches the permission state '
      '(PARAM:apple)', (tester) async {
    final semantics = _semantics(tester);
    final cases =
        <
          ({
            String name,
            CalendarPermissionState apple,
            bool appleActive,
            String? banner,
            String? action,
          })
        >[
          (
            name: 'not determined',
            apple: CalendarPermissionState.notDetermined,
            appleActive: true,
            banner: _l10n.calendarPickerNotAllowed,
            action: _l10n.calendarPickerAllow,
          ),
          (
            name: 'denied',
            apple: CalendarPermissionState.denied,
            appleActive: true,
            banner: _l10n.settingsCalendarAccessRestricted,
            action: _l10n.calendarPickerFixAccess,
          ),
          (
            name: 'write only',
            apple: CalendarPermissionState.writeOnly,
            appleActive: true,
            banner: _l10n.settingsCalendarAccessRestricted,
            action: _l10n.calendarPickerFixAccess,
          ),
          (
            name: 'full access',
            apple: CalendarPermissionState.fullAccess,
            appleActive: true,
            banner: null,
            action: null,
          ),
          (
            name: 'denied, Apple not active',
            apple: CalendarPermissionState.denied,
            appleActive: false,
            banner: null,
            action: null,
          ),
        ];
    for (final c in cases) {
      final h = SettingsV2Harness(
        settings: fxDemoSettings(
          activeSource: c.appleActive ? _apple : _google,
        ),
        permissions: FakePermissionService(calendar: c.apple),
        accounts: {
          ...fxConnectedAccounts(),
          // Apple signed out when it is not the active source (the row then
          // reads "Not connected"); otherwise the real Apple label
          // (AppleCalendarProvider.accountLabel) that the row shows.
          _apple: c.appleActive
              ? AccountStatus(
                  source: _apple,
                  connection: CalendarConnection.connected,
                  account: ProviderAccount(
                    source: _apple,
                    accountId: 'acct-apple',
                    label: AppleCalendarProvider.accountLabel,
                  ),
                )
              : fxStatus(_apple, CalendarConnection.signedOut),
        },
      );
      await withHarness(tester, h, (h) async {
        final reason = c.name;
        if (c.banner == null) {
          expect(find.byType(AppBanner), findsNothing, reason: reason);
        } else {
          expect(find.text(c.banner!), findsOne, reason: reason);
          expect(
            find.text(_l10n.calendarPickerNotSetUp),
            findsNothing,
            reason: reason,
          );
          if (c.action != null) {
            // The tappable AppButton is the target, not its 20 dp text.
            final action = find.descendant(
              of: find.byType(AppBanner),
              matching: _action(c.action!),
            );
            expect(action, findsOne, reason: reason);
            expect(
              tester.getSize(action).height,
              greaterThanOrEqualTo(AppSizes.minTapTarget),
              reason: reason,
            );
          }
          expect(
            h.permissions.requests,
            isEmpty,
            reason: '$reason: no OS prompt before a tap',
          );
        }
        if (c.apple == CalendarPermissionState.fullAccess && c.appleActive) {
          expect(
            find.descendant(
              of: _sourceRow(_apple),
              matching: find.text('iCloud'),
            ),
            findsOne,
            reason: reason,
          );
          expect(
            h.container.read(rootAttentionProvider).calendars,
            isNull,
            reason: reason,
          );
        }
        if (!c.appleActive) {
          expect(
            find.descendant(
              of: _sourceRow(_apple),
              matching: find.text(_l10n.settingsAccountNotConnected),
            ),
            findsOne,
            reason: reason,
          );
        }
        if (c.appleActive && c.apple != CalendarPermissionState.fullAccess) {
          expect(
            find.text(_l10n.settingsDefaultCalendarDisabledNote),
            findsOne,
            reason: reason,
          );
        }
      }, location: _calendarsRoute);
    }
    semantics.dispose();
  });

  // R11-R33 ----------------------------------------------------------------
  settingsTest('R11-R33: Manage in iOS Settings shows only when it helps '
      '(PARAM:manage)', (tester) async {
    final semantics = _semantics(tester);
    final cases =
        <
          ({
            String name,
            CalendarSource active,
            CalendarPermissionState apple,
            bool manage,
          })
        >[
          (
            name: 'Apple active, restricted',
            active: _apple,
            apple: CalendarPermissionState.denied,
            manage: false,
          ),
          (
            name: 'Apple active, not asked',
            active: _apple,
            apple: CalendarPermissionState.notDetermined,
            manage: false,
          ),
          (
            name: 'Apple active, full access',
            active: _apple,
            apple: CalendarPermissionState.fullAccess,
            manage: true,
          ),
          (
            name: 'Apple not active, denied',
            active: _google,
            apple: CalendarPermissionState.denied,
            manage: true,
          ),
          (
            name: 'Apple not active, full access',
            active: _google,
            apple: CalendarPermissionState.fullAccess,
            manage: true,
          ),
        ];
    for (final c in cases) {
      final h = SettingsV2Harness(
        settings: fxDemoSettings(activeSource: c.active),
        permissions: FakePermissionService(calendar: c.apple),
        accounts: _conn(),
      );
      await withHarness(tester, h, (h) async {
        expect(_manage(), c.manage ? findsOne : findsNothing, reason: c.name);
      }, location: _calendarsRoute);
    }

    // Google only, after a fallback to a restricted or not-asked Apple: no
    // Manage and no Accounts header left.
    for (final apple in [
      CalendarPermissionState.denied,
      CalendarPermissionState.notDetermined,
    ]) {
      final h = SettingsV2Harness(
        settings: fxDemoSettings(activeSource: _google),
        permissions: FakePermissionService(calendar: apple),
        accounts: _conn({_google: CalendarConnection.connected}),
      );
      await withHarness(tester, h, (h) async {
        await _disconnectViaSheet(tester, _google);
        expect(_manage(), findsNothing, reason: apple.name);
        expect(
          _sectionLabel(_l10n.settingsAccountsTitle),
          findsNothing,
          reason: apple.name,
        );
      }, location: _calendarsRoute);
    }
    semantics.dispose();
  });
}

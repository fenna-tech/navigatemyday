// DisconnectAccountButton (R11-R15, R11-R28): idle and busy look, the stable
// key and semantics, the 48 dp target, and taps ignored while busy.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/features/settings/widgets/disconnect_account_button.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_theme.dart';

final _l10nEn = lookupAppLocalizations(const Locale('en'));

const _googleKey = ValueKey('disconnect-google');

Widget _host(Widget child) {
  return MaterialApp(
    theme: AppTheme.light,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        // Mirrors the page: a start-aligned column gives the button loose
        // width, so its keyed root shrink-wraps the button.
        child: SizedBox(
          width: 320,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [child],
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('R11-R15: idle shows "Disconnect Google" with no spinner', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        DisconnectAccountButton(
          key: _googleKey,
          source: 'Google',
          busy: false,
          onPressed: () {},
        ),
      ),
    );

    expect(find.text(_l10nEn.settingsDisconnectSource('Google')), findsOne);
    expect(find.text('Disconnect Google'), findsOne);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('R11-R15: busy shows the spinner and "Disconnecting Google…"', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        DisconnectAccountButton(
          key: _googleKey,
          source: 'Google',
          busy: true,
          onPressed: () {},
        ),
      ),
    );

    expect(find.text(_l10nEn.settingsDisconnectingSource('Google')), findsOne);
    expect(find.text('Disconnecting Google…'), findsOne);
    expect(find.byType(CircularProgressIndicator), findsOne);
  });

  testWidgets('R11-R15: a tap while idle calls onPressed once', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        DisconnectAccountButton(
          key: _googleKey,
          source: 'Google',
          busy: false,
          onPressed: () => taps++,
        ),
      ),
    );

    await tester.tap(find.byKey(_googleKey));
    await tester.pump();

    expect(taps, 1);
  });

  testWidgets('R11-R15: taps do nothing while busy', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        DisconnectAccountButton(
          key: _googleKey,
          source: 'Google',
          busy: true,
          onPressed: () => taps++,
        ),
      ),
    );

    await tester.tap(find.byKey(_googleKey));
    await tester.tap(find.byKey(_googleKey));
    await tester.pump();

    expect(taps, 0);
  });

  testWidgets('R11-R28: the same key and element survive idle to busy', (
    tester,
  ) async {
    Widget button({required bool busy}) => _host(
      DisconnectAccountButton(
        key: _googleKey,
        source: 'Google',
        busy: busy,
        onPressed: () {},
      ),
    );

    await tester.pumpWidget(button(busy: false));
    final before = tester.element(find.byKey(_googleKey));

    await tester.pumpWidget(button(busy: true));
    final after = tester.element(find.byKey(_googleKey));

    expect(find.byKey(_googleKey), findsOne);
    expect(identical(before, after), isTrue);
  });

  testWidgets(
    'R11-R28: busy semantics are a disabled button labelled without the '
    'ellipsis',
    (tester) async {
      final handle = tester.ensureSemantics();

      await tester.pumpWidget(
        _host(
          DisconnectAccountButton(
            key: _googleKey,
            source: 'Google',
            busy: true,
            onPressed: () {},
          ),
        ),
      );

      expect(
        tester.getSemantics(find.bySemanticsLabel('Disconnecting Google')),
        matchesSemantics(
          label: 'Disconnecting Google',
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
        ),
      );
      handle.dispose();
    },
  );

  testWidgets(
    'R11-R15: idle semantics are an enabled button named "Disconnect Google"',
    (tester) async {
      final handle = tester.ensureSemantics();

      await tester.pumpWidget(
        _host(
          DisconnectAccountButton(
            key: _googleKey,
            source: 'Google',
            busy: false,
            onPressed: () {},
          ),
        ),
      );

      expect(
        tester.getSemantics(find.bySemanticsLabel('Disconnect Google')),
        matchesSemantics(
          label: 'Disconnect Google',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    },
  );

  testWidgets('R11-R15: the target is at least 48 dp tall in both states', (
    tester,
  ) async {
    for (final busy in [false, true]) {
      await tester.pumpWidget(
        _host(
          DisconnectAccountButton(
            key: _googleKey,
            source: 'Google',
            busy: busy,
            onPressed: () {},
          ),
        ),
      );

      final size = tester.getSize(find.byKey(_googleKey));
      expect(size.height, greaterThanOrEqualTo(AppSizes.minTapTarget));
      expect(size.width, greaterThanOrEqualTo(AppSizes.minTapTarget));
    }
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/data/settings/models/app_color_scheme.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_banner.dart';
import 'package:navigatemyday/ui/app_skeleton.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';
import 'package:navigatemyday/ui/app_toast.dart';
import 'package:navigatemyday/ui/event_row.dart';
import 'package:navigatemyday/ui/invite_qr.dart';
import 'package:navigatemyday/ui/large_title_bar.dart';
import 'package:navigatemyday/ui/place_row.dart';
import 'package:navigatemyday/ui/setting_row.dart';
import 'package:navigatemyday/ui/sheet_with_actions.dart';
import 'package:navigatemyday/ui/theme_card.dart';

import 'support/golden_skip.dart';
import 'support/ui_harness.dart';

const _gap = SizedBox(height: 16);

Widget _label(BuildContext context, String text) => Padding(
  padding: const EdgeInsets.only(bottom: 8),
  child: Text(
    text,
    style: TextStyle(fontSize: 13, color: context.palette.mutedForeground),
  ),
);

/// Banners, toasts, skeletons and a confirmation sheet rendered inline.
Widget _surfacesGallery() => Builder(
  builder: (context) {
    final p = context.palette;
    return SingleChildScrollView(
      key: const ValueKey('gallery'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _label(context, 'AppBanner'),
          for (final kind in AppStatusKind.values) ...[
            AppBanner(
              kind: kind,
              text: 'Banner text for ${kind.name}',
              actionLabel: kind == AppStatusKind.warning ? 'Fix' : null,
              onAction: kind == AppStatusKind.warning ? () {} : null,
            ),
            const SizedBox(height: 8),
          ],
          _gap,
          _label(context, 'AppToast'),
          for (final kind in AppStatusKind.values) ...[
            AppToast(
              kind: kind,
              text: 'Toast text for ${kind.name}',
              actionLabel: kind == AppStatusKind.info ? 'Undo' : null,
              onAction: kind == AppStatusKind.info ? () {} : null,
            ),
            const SizedBox(height: 8),
          ],
          _gap,
          _label(context, 'AppSkeleton'),
          const AppSkeleton(kind: AppSkeletonKind.line, width: 160),
          const SizedBox(height: 8),
          const Wrap(
            spacing: 8,
            children: [
              AppSkeleton(kind: AppSkeletonKind.pill),
              AppSkeleton(kind: AppSkeletonKind.pill, width: 110),
              AppSkeleton(kind: AppSkeletonKind.circle),
            ],
          ),
          const SizedBox(height: 8),
          const AppSkeleton(kind: AppSkeletonKind.hero),
          const SizedBox(height: 8),
          const AppSkeleton(kind: AppSkeletonKind.row),
          _gap,
          _label(context, 'SheetContainer + SheetWithActions'),
          DecoratedBox(
            decoration: BoxDecoration(color: p.scrim.withValues(alpha: 0.54)),
            child: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: SheetWithActions(
                kind: SheetActionKind.destructive,
                title: 'Delete event?',
                body: 'This removes it from your calendar.',
                actionLabel: 'Delete event',
                onAction: () {},
                onCancel: () {},
              ),
            ),
          ),
        ],
      ),
    );
  },
);

/// Title bar, rows, theme cards and the invite QR.
Widget _rowsGallery() => Builder(
  builder: (context) {
    return SingleChildScrollView(
      key: const ValueKey('gallery'),
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LargeTitleBar(
            title: 'Places',
            onBack: () {},
            actions: [
              LargeTitleBarAction(
                icon: AppIcons.add,
                semanticLabel: 'Add place',
                onPressed: () {},
              ),
              const LargeTitleBarAction(
                icon: AppIcons.more,
                semanticLabel: 'More',
                onPressed: null,
              ),
            ],
          ),
          _gap,
          for (final variant in EventRowVariant.values) ...[
            EventRow(
              variant: variant,
              title: 'Standup',
              time: '09:00',
              location: 'Room 4',
              badge: const EventRowReadOnlyBadge(),
              onTap: () {},
            ),
            EventRow(
              variant: variant,
              title: 'Family dinner',
              time: '18:30',
              badge: const EventRowGroupBadge('Family'),
              onTap: () {},
            ),
            EventRow(
              variant: variant,
              title: 'Dentist',
              time: '14:30',
              badge: EventRowEtaBadge(modeIcon: AppIcons.car, label: '12 min'),
              onTap: () {},
            ),
            EventRow(variant: variant, title: 'Focus time', time: '11:00'),
            _gap,
          ],
          PlaceRow(
            icon: AppIcons.home,
            name: 'Home',
            address: '12 Long Street',
            pinned: true,
            onTap: () {},
            onPinChanged: (_) {},
          ),
          PlaceRow(
            icon: AppIcons.briefcase,
            name: 'Office',
            address: '1 Market Square',
            pinned: false,
            onTap: () {},
            onPinChanged: (_) {},
          ),
          _gap,
          SettingRow(
            icon: AppIcons.appearance,
            badgeColor: context.palette.badgeBlue,
            title: 'Appearance',
            value: 'Earth',
            onTap: () {},
          ),
          SettingRow(
            icon: AppIcons.bell,
            badgeColor: context.palette.badgeRed,
            title: 'Reminders',
            onTap: () {},
          ),
          _gap,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final scheme in AppColorScheme.values)
                  SizedBox(
                    width: 170,
                    child: ThemeCard(
                      scheme: scheme,
                      brightness: Theme.of(context).brightness,
                      label: scheme.name,
                      selected: scheme == AppColorScheme.earth,
                      onTap: () {},
                    ),
                  ),
              ],
            ),
          ),
          _gap,
          const Center(
            child: InviteQr(
              data: 'https://example.test/join/ABC123',
              semanticLabel: 'Invite QR code',
            ),
          ),
        ],
      ),
    );
  },
);

void _golden(String name, Size surface, Widget Function() gallery) {
  for (final brightness in Brightness.values) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('$name gallery ${brightness.name} $scale matches golden', (
        tester,
      ) async {
        // Banners announce on mount; reset() below clears the announcer's
        // static timers before the framework checks for pending timers.
        await pumpUi(
          tester,
          gallery(),
          brightness: brightness,
          textScale: scale,
          size: surface,
          center: false,
        );
        // Guard: the gallery must fit the surface so the golden is complete.
        final scrollable = tester.state<ScrollableState>(
          find
              .descendant(
                of: find.byKey(const ValueKey('gallery')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(scrollable.position.maxScrollExtent, 0);
        expectNoOverflow(tester);
        A11yAnnouncer.reset();
        if (isGoldenPlatform) {
          await expectLater(
            find.byType(Scaffold),
            matchesGoldenFile(
              'goldens/${name}_${brightness.name}_${scale.toStringAsFixed(1)}.png',
            ),
          );
        }
      }, tags: ['golden']);
    }
  }
}

void main() {
  setUpAll(loadUiFonts);

  _golden('surfaces', const Size(393, 1700), _surfacesGallery);
  _golden('rows', const Size(393, 1900), _rowsGallery);
}

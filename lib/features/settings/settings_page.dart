import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/features/settings/providers/root_attention_provider.dart';
import 'package:navigatemyday/features/settings/widgets/settings_scaffold.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/setting_row.dart';

/// Settings v2 root (V-SET-1, V-SET-2, V-SET-12): a large title and seven
/// grouped rows, each opening its own page. Rows show a value only when they
/// need attention (R11-R1, R11-R25).
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final attention = ref.watch(rootAttentionProvider);

    final (calendarsValue, calendarsAttention) = switch (attention.calendars) {
      CalendarAttention.needsSignIn => (l10n.settingsAccountNeedsSignIn, true),
      CalendarAttention.notConnected => (
        l10n.settingsAccountNotConnected,
        true,
      ),
      CalendarAttention.checking => (l10n.settingsAccountChecking, false),
      null => (null, false),
    };

    final remindersNeedsAttention = attention.remindersNotificationsOff;

    final rows = <Widget>[
      SettingRow(
        icon: AppIcons.navigation,
        badgeColor: palette.badgeBlue,
        title: l10n.settingsRowNavigation,
        card: true,
        onTap: () => context.push(AppRoutes.settingsNavigation),
      ),
      SettingRow(
        icon: AppIcons.bell,
        badgeColor: palette.badgeAmber,
        title: l10n.settingsRowReminders,
        value: remindersNeedsAttention
            ? l10n.settingsRemindersValueNotificationsOff
            : null,
        attention: remindersNeedsAttention,
        card: true,
        onTap: () => context.push(AppRoutes.settingsReminders),
      ),
      SettingRow(
        icon: AppIcons.calendar,
        badgeColor: palette.badgeRed,
        title: l10n.settingsRowCalendars,
        value: calendarsValue,
        attention: calendarsAttention,
        card: true,
        onTap: () => context.push(AppRoutes.settingsCalendars),
      ),
      SettingRow(
        icon: AppIcons.groups,
        badgeColor: palette.badgeGreen,
        title: l10n.settingsRowGroups,
        card: true,
        onTap: () => context.go(AppRoutes.groups),
      ),
      SettingRow(
        icon: AppIcons.assistedCare,
        badgeColor: palette.badgePink,
        title: l10n.settingsRowAssistedCare,
        card: true,
        onTap: () => context.push(AppRoutes.settingsAssistedCare),
      ),
      SettingRow(
        icon: AppIcons.appearance,
        badgeColor: palette.badgeIndigo,
        title: l10n.settingsRowAppearance,
        card: true,
        onTap: () => context.push(AppRoutes.settingsAppearance),
      ),
      SettingRow(
        icon: AppIcons.info,
        badgeColor: palette.badgeSlate,
        title: l10n.settingsRowAbout,
        card: true,
        onTap: () => context.push(AppRoutes.settingsAbout),
      ),
    ];

    return SettingsScaffold(
      title: l10n.settingsTitle,
      fallbackLocation: AppRoutes.home,
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          rows[i],
        ],
      ],
    );
  }
}

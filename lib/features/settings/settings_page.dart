import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/settings/widgets/settings_scaffold.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/setting_row.dart';

/// Settings v2 root (V-SET-1, V-SET-2, V-SET-12): a large title and seven
/// grouped rows, each opening its own page.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final settings = ref.watch(settingsNotifierProvider);
    final groupsCount = ref.watch(
      groupsNotifierProvider.select((s) => s.groups.length),
    );

    final schemeName = switch (settings.colorScheme) {
      AppColorScheme.earth => l10n.appearanceColorSchemeEarth,
      AppColorScheme.forest => l10n.appearanceColorSchemeForest,
      AppColorScheme.coast => l10n.appearanceColorSchemeCoast,
      AppColorScheme.dusk => l10n.appearanceColorSchemeDusk,
    };

    final rows = <Widget>[
      _RootRow(
        icon: AppIcons.navigation,
        badgeColor: palette.badgeBlue,
        title: l10n.settingsRowNavigation,
        value: l10n.travelModeLabel(settings.defaultTravelMode),
        onTap: () => context.push(AppRoutes.settingsNavigation),
      ),
      _RootRow(
        icon: AppIcons.bell,
        badgeColor: palette.badgeAmber,
        title: l10n.settingsRowReminders,
        value: settings.leaveByReminders
            ? l10n.settingsRemindersValueOn(settings.leaveByLeadMinutes)
            : l10n.settingsValueOff,
        onTap: () => context.push(AppRoutes.settingsReminders),
      ),
      _RootRow(
        icon: AppIcons.calendar,
        badgeColor: palette.badgeRed,
        title: l10n.settingsRowCalendars,
        value: l10n.calendarSourceShortLabel(settings.activeSource),
        onTap: () => context.push(AppRoutes.settingsCalendars),
      ),
      _RootRow(
        icon: AppIcons.groups,
        badgeColor: palette.badgeGreen,
        title: l10n.settingsRowGroups,
        value: l10n.settingsGroupsCount(groupsCount),
        onTap: () => context.go(AppRoutes.groups),
      ),
      _RootRow(
        icon: AppIcons.assistedCare,
        badgeColor: palette.badgePink,
        title: l10n.settingsRowAssistedCare,
        value: settings.assistedCareEnabled
            ? l10n.settingsValueOn
            : l10n.settingsValueOff,
        onTap: () => context.push(AppRoutes.settingsAssistedCare),
      ),
      _RootRow(
        icon: AppIcons.appearance,
        badgeColor: palette.badgeIndigo,
        title: l10n.settingsRowAppearance,
        value: schemeName,
        onTap: () => context.push(AppRoutes.settingsAppearance),
      ),
      _RootRow(
        icon: AppIcons.info,
        badgeColor: palette.badgeSlate,
        title: l10n.settingsRowAbout,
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

/// One root row: a [SettingRow] read as a single button labelled
/// "title, value" (A11Y-SET-1); badge and chevron stay out of semantics.
class _RootRow extends StatelessWidget {
  const _RootRow({
    required this.icon,
    required this.badgeColor,
    required this.title,
    required this.onTap,
    this.value,
  });

  final AppIcon icon;
  final Color badgeColor;
  final String title;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = value == null
        ? title
        : l10n.settingsRowSemanticLabel(title, value!);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: SettingRow(
        icon: icon,
        badgeColor: badgeColor,
        title: title,
        value: value,
        onTap: onTap,
      ),
    );
  }
}

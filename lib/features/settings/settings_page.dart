import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:navigatemyday/core/theme/app_theme.dart';
import 'package:navigatemyday/features/groups/controllers/groups_controller.dart';
import 'package:navigatemyday/features/groups/groups_hub_page.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/features/settings/appearance_page.dart';
import 'package:navigatemyday/features/settings/calendar_picker_page.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';

/// Main settings hub organized into clean iOS grouped sections (S12).
class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.settingsController,
    required this.groupsController,
  });

  final SettingsController settingsController;
  final GroupsController groupsController;

  void _showTravelModeSheet(BuildContext context) {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Default Travel Mode'),
        message: const Text('Choose your primary transportation method'),
        actions: TravelMode.values.map((mode) {
          final isSelected = settingsController.defaultTravelMode == mode;
          return CupertinoActionSheetAction(
            onPressed: () {
              settingsController.setTravelMode(mode);
              Navigator.of(ctx).pop();
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  mode.label,
                  style: TextStyle(
                    fontWeight:
                        isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                if (isSelected) ...[
                  const SizedBox(width: 8),
                  const Icon(CupertinoIcons.checkmark, size: 18),
                ],
              ],
            ),
          );
        }).toList(),
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  void _showMapsAppSheet(BuildContext context) {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Maps Application'),
        message: const Text('Select which app launches when starting directions'),
        actions: MapsAppPreference.values.map((app) {
          final isSelected = settingsController.mapsApp == app;
          return CupertinoActionSheetAction(
            onPressed: () {
              settingsController.setMapsApp(app);
              Navigator.of(ctx).pop();
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  app.label,
                  style: TextStyle(
                    fontWeight:
                        isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                if (isSelected) ...[
                  const SizedBox(width: 8),
                  const Icon(CupertinoIcons.checkmark, size: 18),
                ],
              ],
            ),
          );
        }).toList(),
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge(<Listenable>[
            settingsController,
            groupsController,
          ]),
          builder: (context, _) {
            final activeGroupsCount = groupsController.groups.length;
            final groupsSubtitle = activeGroupsCount == 1
                ? '1 active group'
                : '$activeGroupsCount active groups';

            return ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              children: <Widget>[
                Text(
                  'Settings',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.5,
                    color: palette.foreground,
                  ),
                ),
                const SizedBox(height: 20),

                // NAVIGATION
                _buildSectionHeader(context, 'NAVIGATION'),
                _buildGroupedCard(
                  context,
                  children: <Widget>[
                    _SettingsNavRow(
                      badgeColor: const Color(0xFF2563EB),
                      icon: CupertinoIcons.car_detailed,
                      title: 'Travel mode',
                      trailingText: settingsController.defaultTravelMode.label,
                      onTap: () => _showTravelModeSheet(context),
                    ),
                    _buildDivider(context),
                    _SettingsNavRow(
                      badgeColor: const Color(0xFF10B981),
                      icon: CupertinoIcons.map_pin_ellipse,
                      title: 'Maps app',
                      trailingText: settingsController.mapsApp.label,
                      onTap: () => _showMapsAppSheet(context),
                    ),
                    _buildDivider(context),
                    _SettingsSwitchRow(
                      badgeColor: const Color(0xFFF59E0B),
                      icon: CupertinoIcons.bell_fill,
                      title: 'Leave-by alerts',
                      value: settingsController.leaveByReminders,
                      onChanged: settingsController.setLeaveByReminders,
                    ),
                    _buildDivider(context),
                    _SettingsSwitchRow(
                      badgeColor: const Color(0xFF06B6D4),
                      icon: CupertinoIcons.arrow_up_right_diamond_fill,
                      title: 'Auto-start navigation',
                      value: settingsController.autoStartNavigation,
                      onChanged: settingsController.setAutoStartNavigation,
                    ),
                    _buildDivider(context),
                    _SettingsSwitchRow(
                      badgeColor: const Color(0xFF8B5CF6),
                      icon: CupertinoIcons.speaker_2_fill,
                      title: 'Speak destination',
                      value: settingsController.speakDestination,
                      onChanged: settingsController.setSpeakDestination,
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // CALENDARS & GROUPS
                _buildSectionHeader(context, 'CALENDARS & GROUPS'),
                _buildGroupedCard(
                  context,
                  children: <Widget>[
                    _SettingsNavRow(
                      badgeColor: const Color(0xFFEF4444),
                      icon: CupertinoIcons.calendar,
                      title: 'Calendar source',
                      trailingText: settingsController.activeSource.shortLabel,
                      onTap: () {
                        Navigator.of(context).push(
                          CupertinoPageRoute<void>(
                            builder: (ctx) => CalendarPickerPage(
                              controller: settingsController,
                            ),
                          ),
                        );
                      },
                    ),
                    _buildDivider(context),
                    _SettingsNavRow(
                      badgeColor: const Color(0xFF3B82F6),
                      icon: CupertinoIcons.person_3_fill,
                      title: 'Shared groups',
                      subtitle: groupsSubtitle,
                      trailingText: '$activeGroupsCount',
                      onTap: () {
                        Navigator.of(context).push(
                          CupertinoPageRoute<void>(
                            builder: (ctx) => GroupsHubPage(
                              controller: groupsController,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // ASSISTED CARE
                _buildSectionHeader(context, 'ASSISTED CARE'),
                _buildGroupedCard(
                  context,
                  children: <Widget>[
                    _SettingsSwitchRow(
                      badgeColor: const Color(0xFFEC4899),
                      icon: CupertinoIcons.heart_fill,
                      title: 'Assisted Care',
                      value: settingsController.assistedCareEnabled,
                      onChanged: settingsController.setAssistedCareEnabled,
                    ),
                    if (settingsController.assistedCareEnabled) ...[
                      _buildDivider(context),
                      _SettingsSwitchRow(
                        badgeColor: const Color(0xFF3B82F6),
                        icon: CupertinoIcons.square_grid_2x2,
                        title: 'Simple display',
                        value: settingsController.simpleDisplay,
                        onChanged: settingsController.setSimpleDisplay,
                      ),
                      _buildDivider(context),
                      _SettingsSwitchRow(
                        badgeColor: const Color(0xFF10B981),
                        icon: CupertinoIcons.clock,
                        title: 'Show later today',
                        value: settingsController.showLaterToday,
                        onChanged: settingsController.setShowLaterToday,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 24),

                // APPEARANCE
                _buildSectionHeader(context, 'APPEARANCE'),
                _buildGroupedCard(
                  context,
                  children: <Widget>[
                    _SettingsNavRow(
                      badgeColor: const Color(0xFF6366F1),
                      icon: CupertinoIcons.paintbrush_fill,
                      title: 'Appearance & icon',
                      trailingText: settingsController.appIcon.label,
                      onTap: () {
                        Navigator.of(context).push(
                          CupertinoPageRoute<void>(
                            builder: (ctx) => AppearancePage(
                              controller: settingsController,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // SUPPORT & SETUP
                _buildSectionHeader(context, 'SUPPORT & SETUP'),
                _buildGroupedCard(
                  context,
                  children: <Widget>[
                    _SettingsNavRow(
                      badgeColor: const Color(0xFF64748B),
                      icon: CupertinoIcons.arrow_counterclockwise,
                      title: 'Replay onboarding',
                      onTap: () {
                        settingsController.replayOnboarding();
                      },
                    ),
                    _buildDivider(context),
                    _SettingsNavRow(
                      badgeColor: const Color(0xFFD97706),
                      icon: CupertinoIcons.shield_lefthalf_fill,
                      title: 'Permission recovery preview',
                      onTap: () {
                        PermissionRecoverySheet.show(
                          context,
                          controller: settingsController,
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 32),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String text) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: AppTextStyles.tabular(
          TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
            color: palette.mutedForeground,
          ),
        ),
      ),
    );
  }

  Widget _buildGroupedCard(
    BuildContext context, {
    required List<Widget> children,
  }) {
    final palette = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildDivider(BuildContext context) {
    final palette = context.palette;
    return Divider(
      height: 1,
      thickness: 1,
      indent: 54,
      color: palette.border,
    );
  }
}

class _SettingsBadge extends StatelessWidget {
  const _SettingsBadge({
    required this.color,
    required this.icon,
  });

  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Center(
        child: Icon(
          icon,
          size: 16,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _SettingsNavRow extends StatelessWidget {
  const _SettingsNavRow({
    required this.badgeColor,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailingText,
    required this.onTap,
  });

  final Color badgeColor;
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? trailingText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: <Widget>[
                _SettingsBadge(color: badgeColor, icon: icon),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: palette.foreground,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 1),
                        Text(
                          subtitle!,
                          style: TextStyle(
                            fontSize: 12,
                            color: palette.mutedForeground,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailingText != null) ...[
                  Text(
                    trailingText!,
                    style: TextStyle(
                      fontSize: 14,
                      color: palette.mutedForeground,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Icon(
                  CupertinoIcons.chevron_right,
                  size: 16,
                  color: palette.mutedForeground,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsSwitchRow extends StatelessWidget {
  const _SettingsSwitchRow({
    required this.badgeColor,
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final Color badgeColor;
  final IconData icon;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: <Widget>[
            _SettingsBadge(color: badgeColor, icon: icon),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: palette.foreground,
                ),
              ),
            ),
            SizedBox(
              height: 44,
              child: CupertinoSwitch(
                value: value,
                activeTrackColor: palette.primary,
                onChanged: onChanged,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
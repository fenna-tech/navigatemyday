import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/core/config/app_flavor_provider.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/groups/groups_hub_page.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/settings/appearance_page.dart';
import 'package:navigatemyday/features/settings/calendar_picker_page.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/providers/permission_status_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';

// Component dimensions with no spacing token.
const double _badgeSize = 28;
const double _badgeIconSize = 16;
const double _chevronSize = 16;
const double _checkSize = 18;
const double _switchBoxHeight = 44;

/// One action in a Cupertino action sheet: the label, bold with a check when
/// selected.
Widget _sheetOption(
  BuildContext context, {
  required String label,
  required bool isSelected,
  required VoidCallback onPressed,
}) {
  final textTheme = Theme.of(context).textTheme;
  return CupertinoActionSheetAction(
    onPressed: onPressed,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Flexible(
          child: Text(
            label,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
        if (isSelected) ...[
          const SizedBox(width: AppSpacing.sm),
          const Icon(CupertinoIcons.checkmark, size: _checkSize),
        ],
      ],
    ),
  );
}

/// Main settings hub organized into clean iOS grouped sections (S12).
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  /// True while a notification permission request (and the recovery sheet it
  /// may open) is pending: further requests are ignored.
  bool _requestingNotifications = false;

  /// The user's latest wish for the Leave-by switch, so a request that
  /// finishes after the switch was turned off does not turn it back on.
  bool _wantsLeaveBy = false;

  void _showTravelModeSheet(BuildContext context, WidgetRef ref) {
    final settings = ref.read(settingsNotifierProvider);
    final l10n = AppLocalizations.of(context);
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(l10n.settingsTravelModeSheetTitle),
        message: Text(l10n.settingsTravelModeSheetMessage),
        actions: TravelMode.values.map((mode) {
          return _sheetOption(
            ctx,
            label: l10n.travelModeLabel(mode),
            isSelected: settings.defaultTravelMode == mode,
            onPressed: () {
              ref
                  .read(settingsNotifierProvider.notifier)
                  .setDefaultTravelMode(mode);
              Navigator.of(ctx).pop();
            },
          );
        }).toList(),
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(l10n.commonCancel),
        ),
      ),
    );
  }

  void _showAssistedGroupSheet(
    BuildContext context,
    WidgetRef ref,
    List<SharedGroup> groups,
  ) {
    final storedId = ref.read(settingsNotifierProvider).assistedGroupId;
    final selectedId = groups.any((g) => g.id == storedId) ? storedId : null;
    final l10n = AppLocalizations.of(context);

    void choose(BuildContext ctx, String? id) {
      ref.read(settingsNotifierProvider.notifier).setAssistedGroupId(id);
      Navigator.of(ctx).pop();
    }

    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(l10n.settingsAssistedGroupSheetTitle),
        message: Text(l10n.settingsAssistedGroupSheetMessage),
        actions: <Widget>[
          _sheetOption(
            ctx,
            label: l10n.settingsAssistedGroupNone,
            isSelected: selectedId == null,
            onPressed: () => choose(ctx, null),
          ),
          for (final g in groups)
            _sheetOption(
              ctx,
              label: g.name,
              isSelected: g.id == selectedId,
              onPressed: () => choose(ctx, g.id),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(l10n.commonCancel),
        ),
      ),
    );
  }

  void _showMapsAppSheet(BuildContext context, WidgetRef ref) {
    final settings = ref.read(settingsNotifierProvider);
    final l10n = AppLocalizations.of(context);
    final options = MapsAppPreference.availableOn(defaultTargetPlatform);
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(l10n.settingsMapsSheetTitle),
        message: Text(l10n.settingsMapsSheetMessage),
        actions: options.map((app) {
          return _sheetOption(
            ctx,
            label: l10n.mapsAppLabel(app),
            isSelected: settings.mapsApp == app,
            onPressed: () {
              ref.read(settingsNotifierProvider.notifier).setMapsApp(app);
              Navigator.of(ctx).pop();
            },
          );
        }).toList(),
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(l10n.commonCancel),
        ),
      ),
    );
  }

  void _showLeadTimeSheet(BuildContext context, WidgetRef ref) {
    final settings = ref.read(settingsNotifierProvider);
    final l10n = AppLocalizations.of(context);
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(l10n.settingsLeaveByLeadPickerTitle),
        actions: kLeaveByLeadChoices.map((minutes) {
          return _sheetOption(
            ctx,
            label: l10n.settingsLeaveByLeadValue(minutes),
            isSelected: settings.leaveByLeadMinutes == minutes,
            onPressed: () {
              ref
                  .read(settingsNotifierProvider.notifier)
                  .setLeaveByLeadMinutes(minutes);
              Navigator.of(ctx).pop();
            },
          );
        }).toList(),
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(l10n.commonCancel),
        ),
      ),
    );
  }

  /// Asks for notification permission; true when granted. When it is not, the
  /// recovery sheet explains how to allow it in the OS settings.
  Future<bool> _requestNotifications(
    BuildContext context,
    WidgetRef ref,
  ) async {
    if (_requestingNotifications) return false;
    _requestingNotifications = true;
    try {
      final status = await ref
          .read(permissionStatusNotifierProvider.notifier)
          .requestNotifications();
      if (status.isGranted) return true;
      if (mounted) {
        await PermissionRecoverySheet.show(
          this.context,
          kind: PermissionRecoveryKind.notifications,
        );
      }
      return false;
    } finally {
      _requestingNotifications = false;
    }
  }

  Future<void> _onLeaveByChanged(
    BuildContext context,
    WidgetRef ref,
    bool enabled,
  ) async {
    final notifier = ref.read(settingsNotifierProvider.notifier);
    _wantsLeaveBy = enabled;
    if (!enabled) {
      notifier.setLeaveByReminders(false);
      return;
    }
    if (_requestingNotifications) return;
    final granted = await _requestNotifications(context, ref);
    if (granted && _wantsLeaveBy && mounted) {
      notifier.setLeaveByReminders(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final settings = ref.watch(settingsNotifierProvider);
    final notificationsStatus = ref.watch(
      permissionStatusNotifierProvider.select(
        (s) => s.valueOrNull?.notifications,
      ),
    );
    final showPermissionHint =
        settings.leaveByReminders &&
        notificationsStatus != null &&
        !notificationsStatus.isGranted;
    final notifier = ref.read(settingsNotifierProvider.notifier);
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final showDebug = showDebugControlsFor(ref.watch(appFlavorProvider));
    final showMapsPicker =
        MapsAppPreference.availableOn(defaultTargetPlatform).length > 1;

    final activeGroupsCount = ref.watch(
      groupsNotifierProvider.select((s) => s.groups.length),
    );

    final groups = ref.watch(groupsNotifierProvider.select((s) => s.groups));
    final sortedGroups = [...groups]
      ..sort((a, b) {
        final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
        return byName != 0 ? byName : a.id.compareTo(b.id);
      });
    SharedGroup? assistedGroup;
    for (final g in groups) {
      if (g.id == settings.assistedGroupId) assistedGroup = g;
    }

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          children: <Widget>[
            Text(
              l10n.settingsTitle,
              style: textTheme.headlineLarge?.copyWith(
                color: palette.foreground,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // NAVIGATION
            _buildSectionHeader(context, l10n.settingsSectionNavigation),
            _buildGroupedCard(
              context,
              children: <Widget>[
                _SettingsNavRow(
                  badgeColor: palette.badgeBlue,
                  icon: CupertinoIcons.car_detailed,
                  title: l10n.settingsTravelModeTitle,
                  trailingText: l10n.travelModeLabel(
                    settings.defaultTravelMode,
                  ),
                  onTap: () => _showTravelModeSheet(context, ref),
                ),
                if (showMapsPicker) ...[
                  _buildDivider(context),
                  _SettingsNavRow(
                    badgeColor: palette.badgeGreen,
                    icon: CupertinoIcons.map_pin_ellipse,
                    title: l10n.settingsMapsAppTitle,
                    trailingText: l10n.mapsAppLabel(settings.mapsApp),
                    onTap: () => _showMapsAppSheet(context, ref),
                  ),
                ],
                _buildDivider(context),
                _SettingsSwitchRow(
                  badgeColor: palette.badgeAmber,
                  icon: CupertinoIcons.bell_fill,
                  title: l10n.settingsLeaveByTitle,
                  value: settings.leaveByReminders,
                  onChanged: (value) => _onLeaveByChanged(context, ref, value),
                ),
                if (showPermissionHint) ...[
                  _buildDivider(context),
                  _SettingsPermissionHintRow(
                    text: l10n.settingsRemindersPermissionHint,
                    actionLabel: l10n.settingsRemindersPermissionAllow,
                    onAction: () => _requestNotifications(context, ref),
                  ),
                ],
                if (settings.leaveByReminders) ...[
                  _buildDivider(context),
                  Semantics(
                    button: true,
                    label:
                        '${l10n.settingsLeaveByLeadLabel}, '
                        '${l10n.settingsLeaveByLeadValue(settings.leaveByLeadMinutes)}',
                    excludeSemantics: true,
                    onTap: () => _showLeadTimeSheet(context, ref),
                    child: _SettingsNavRow(
                      badgeColor: palette.badgeAmber,
                      icon: CupertinoIcons.timer,
                      title: l10n.settingsLeaveByLeadLabel,
                      trailingText: l10n.settingsLeaveByLeadValue(
                        settings.leaveByLeadMinutes,
                      ),
                      onTap: () => _showLeadTimeSheet(context, ref),
                    ),
                  ),
                ],
                _buildDivider(context),
                _SettingsSwitchRow(
                  badgeColor: palette.badgeBlue,
                  icon: CupertinoIcons.speaker_2_fill,
                  title: l10n.settingsAnnounceDestination,
                  subtitle: l10n.settingsAnnounceDestinationSubtitle,
                  value: settings.announceDestination,
                  onChanged: notifier.setAnnounceDestination,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxl),

            // CALENDARS & GROUPS
            _buildSectionHeader(context, l10n.settingsSectionCalendarsGroups),
            _buildGroupedCard(
              context,
              children: <Widget>[
                _SettingsNavRow(
                  badgeColor: palette.badgeRed,
                  icon: CupertinoIcons.calendar,
                  title: l10n.settingsCalendarSourceTitle,
                  trailingText: l10n.calendarSourceShortLabel(
                    settings.activeSource,
                  ),
                  onTap: () {
                    Navigator.of(context).push(
                      CupertinoPageRoute<void>(
                        builder: (ctx) => const CalendarPickerPage(),
                      ),
                    );
                  },
                ),
                _buildDivider(context),
                _SettingsNavRow(
                  badgeColor: palette.badgeBlueLight,
                  icon: CupertinoIcons.person_3_fill,
                  title: l10n.settingsSharedGroupsTitle,
                  subtitle: l10n.settingsGroupsActive(activeGroupsCount),
                  trailingText: '$activeGroupsCount',
                  onTap: () {
                    Navigator.of(context).push(
                      CupertinoPageRoute<void>(
                        settings: const RouteSettings(
                          name: GroupsHubPage.routeName,
                        ),
                        builder: (ctx) => const GroupsHubPage(),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxl),

            // ASSISTED CARE
            _buildSectionHeader(context, l10n.settingsSectionAssistedCare),
            _buildGroupedCard(
              context,
              children: <Widget>[
                _SettingsSwitchRow(
                  badgeColor: palette.badgePink,
                  icon: CupertinoIcons.heart_fill,
                  title: l10n.settingsAssistedCareTitle,
                  value: settings.assistedCareEnabled,
                  onChanged: notifier.setAssistedCareEnabled,
                ),
                if (settings.assistedCareEnabled) ...[
                  _buildDivider(context),
                  _SettingsSwitchRow(
                    badgeColor: palette.badgeGreen,
                    icon: CupertinoIcons.clock,
                    title: l10n.settingsShowLaterTodayTitle,
                    value: settings.showLaterToday,
                    onChanged: notifier.setShowLaterToday,
                  ),
                  if (groups.isNotEmpty) ...[
                    _buildDivider(context),
                    _SettingsNavRow(
                      badgeColor: palette.badgeBlueLight,
                      icon: CupertinoIcons.person_2_fill,
                      title: l10n.settingsAssistedGroupTitle,
                      trailingText:
                          assistedGroup?.name ?? l10n.settingsAssistedGroupNone,
                      onTap: () =>
                          _showAssistedGroupSheet(context, ref, sortedGroups),
                    ),
                  ],
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.xxl),

            // APPEARANCE
            _buildSectionHeader(context, l10n.settingsSectionAppearance),
            _buildGroupedCard(
              context,
              children: <Widget>[
                _SettingsNavRow(
                  badgeColor: palette.badgeIndigo,
                  icon: CupertinoIcons.paintbrush_fill,
                  title: l10n.appearanceTitle,
                  onTap: () {
                    Navigator.of(context).push(
                      CupertinoPageRoute<void>(
                        builder: (ctx) => const AppearancePage(),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxl),

            // SUPPORT & SETUP
            _buildSectionHeader(context, l10n.settingsSectionSupport),
            _buildGroupedCard(
              context,
              children: <Widget>[
                _SettingsNavRow(
                  badgeColor: palette.badgeSlate,
                  icon: CupertinoIcons.arrow_counterclockwise,
                  title: l10n.settingsReplayOnboardingTitle,
                  onTap: notifier.replayOnboarding,
                ),
                if (showDebug) ...[
                  _buildDivider(context),
                  _SettingsNavRow(
                    badgeColor: palette.badgeAmber,
                    icon: CupertinoIcons.shield_lefthalf_fill,
                    title: l10n.settingsPermissionPreviewTitle,
                    onTap: () {
                      PermissionRecoverySheet.show(context);
                    },
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.xxxl),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String text) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpacing.xs,
        bottom: AppSpacing.sm,
      ),
      child: Text(
        text.toUpperCase(),
        style: AppTextStyles.tabular(
          Theme.of(context).textTheme.labelSmall!
              .copyWith(color: palette.mutedForeground),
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
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: palette.border),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildDivider(BuildContext context) {
    final palette = context.palette;
    return Divider(
      height: AppStroke.hairline,
      thickness: AppStroke.hairline,
      indent: AppSpacing.lg + _badgeSize + AppSpacing.md,
      color: palette.border,
    );
  }
}

class _SettingsBadge extends StatelessWidget {
  const _SettingsBadge({required this.color, required this.icon});

  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _badgeSize,
      height: _badgeSize,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Center(
        child: Icon(
          icon,
          size: _badgeIconSize,
          color: context.palette.onAccent,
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
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: <Widget>[
                _SettingsBadge(color: badgeColor, icon: icon),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Text(
                        title,
                        style: textTheme.titleSmall?.copyWith(
                          color: palette.foreground,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          subtitle!,
                          style: textTheme.bodySmall?.copyWith(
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
                    style: textTheme.bodyMedium?.copyWith(
                      color: palette.mutedForeground,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ],
                Icon(
                  CupertinoIcons.chevron_right,
                  size: _chevronSize,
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

class _SettingsPermissionHintRow extends StatelessWidget {
  const _SettingsPermissionHintRow({
    required this.text,
    required this.actionLabel,
    required this.onAction,
  });

  final String text;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: AppSpacing.lg + _badgeSize + AppSpacing.md,
          end: AppSpacing.sm,
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                text,
                style: textTheme.bodySmall?.copyWith(
                  color: palette.mutedForeground,
                ),
              ),
            ),
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                minimumSize: const Size(
                  AppSizes.minTapTarget,
                  AppSizes.minTapTarget,
                ),
                foregroundColor: palette.primary,
              ),
              child: Text(actionLabel),
            ),
          ],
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
    this.subtitle,
  });

  final Color badgeColor;
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: <Widget>[
              _SettingsBadge(color: badgeColor, icon: icon),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(color: palette.foreground),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        subtitle!,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: palette.mutedForeground),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(
                height: _switchBoxHeight,
                child: CupertinoSwitch(
                  value: value,
                  activeTrackColor: palette.primaryFill,
                  onChanged: onChanged,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

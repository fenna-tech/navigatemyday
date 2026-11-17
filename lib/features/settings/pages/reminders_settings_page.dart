import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/features/settings/providers/permission_status_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/settings/widgets/settings_scaffold.dart';
import 'package:navigatemyday/features/settings/widgets/turn_off_reminders_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/ui.dart';

/// Settings -> Reminders page (V-SET-5, V-SET-6, V-SET-7, V-SET-17,
/// V-SET-20, A11Y-SET-2, A11Y-SET-5, A11Y-SET-6).
///
/// Leave-by master toggle (turning it off needs the confirmation sheet), the
/// lead-time chips, and the notification permission state.
class RemindersSettingsPage extends ConsumerStatefulWidget {
  const RemindersSettingsPage({super.key});

  @override
  ConsumerState<RemindersSettingsPage> createState() =>
      _RemindersSettingsPageState();
}

class _RemindersSettingsPageState extends ConsumerState<RemindersSettingsPage> {
  /// Focus target of the toggle row; the sheet returns focus here.
  final FocusNode _toggleFocus = FocusNode(debugLabel: 'leaveByToggle');

  /// True while a notification permission request is running.
  bool _requesting = false;

  @override
  void dispose() {
    _toggleFocus.dispose();
    super.dispose();
  }

  Future<void> _onToggle(bool enabled) async {
    final notifier = ref.read(settingsNotifierProvider.notifier);
    if (!enabled) {
      // The switch stays on until "Turn off" confirms (A11Y-SET-6).
      final confirmed = await showTurnOffRemindersSheet(
        context,
        returnFocusTo: _toggleFocus,
      );
      if (confirmed && mounted) notifier.setLeaveByReminders(false);
      return;
    }
    // Turning on applies at once; the permission state shows below.
    notifier.setLeaveByReminders(true);
    final PermissionStatuses status;
    try {
      status = await ref.read(permissionStatusNotifierProvider.future);
    } catch (_) {
      // The status cannot be read: skip the request; the toggle stays on.
      return;
    }
    if (!mounted) return;
    if (status.notifications == AppPermissionStatus.notDetermined) {
      await _requestNotifications(announce: false);
    }
  }

  /// Asks for the notification permission. With [announce], one polite
  /// announcement says how the OS prompt ended (A11Y-SET-6).
  Future<void> _requestNotifications({required bool announce}) async {
    if (_requesting) return;
    _requesting = true;
    try {
      final status = await ref
          .read(permissionStatusNotifierProvider.notifier)
          .requestNotifications();
      if (!announce || !mounted) return;
      final l10n = AppLocalizations.of(context);
      A11yAnnouncer.announce(
        context,
        status.isGranted
            ? l10n.settingsNotificationsAllowedAnnouncement
            : l10n.settingsNotificationsOffAnnouncement,
      );
    } on Object catch (error) {
      // The prompt failed: nothing to announce; the banner keeps its state.
      debugPrint('Notification permission request threw: $error');
    } finally {
      _requesting = false;
    }
  }

  Future<void> _openOsSettings() async {
    // `false`: nothing happens, nothing shows, nothing is announced (V-SET-6).
    await ref.read(permissionStatusNotifierProvider.notifier).openAppSettings();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsNotifierProvider);
    final notifier = ref.read(settingsNotifierProvider.notifier);
    final notifications = ref.watch(
      permissionStatusNotifierProvider.select(
        (s) => s.valueOrNull?.notifications,
      ),
    );
    final enabled = settings.leaveByReminders;

    return SettingsScaffold(
      title: l10n.settingsRowReminders,
      children: [
        const SizedBox(height: AppSpacing.lg),
        SettingsToggleRow(
          focusNode: _toggleFocus,
          title: l10n.settingsLeaveByTitle,
          value: enabled,
          onChanged: _onToggle,
        ),
        _LeadTimeChips(
          selectedMinutes: settings.leaveByLeadMinutes,
          // Disabled (dimmed) while the master toggle is off (V-SET-5).
          onSelected: enabled ? notifier.setLeaveByLeadMinutes : null,
        ),
        const SizedBox(height: AppSpacing.lg),
        switch (notifications) {
          null => const SizedBox.shrink(),
          AppPermissionStatus.granted => const _NotificationsAllowedRow(),
          AppPermissionStatus.denied => AppBanner(
            kind: AppStatusKind.warning,
            text: l10n.settingsNotificationsDeniedBanner,
            actionLabel: l10n.homeOpenSettings,
            onAction: _openOsSettings,
          ),
          AppPermissionStatus.notDetermined => AppBanner(
            kind: AppStatusKind.info,
            text: l10n.settingsNotificationsNotAskedBanner,
            actionLabel: l10n.settingsRemindersPermissionAllow,
            onAction: () => _requestNotifications(announce: true),
          ),
        },
      ],
    );
  }
}

/// "Remind me" label and the lead-time chips (V-SET-5, A11Y-SET-5).
///
/// A radio group: the chips wrap onto more lines instead of overflowing at any
/// width and text scale (V-SET-20). Each chip keeps a 48 x 48 hit area.
class _LeadTimeChips extends StatelessWidget {
  const _LeadTimeChips({
    required this.selectedMinutes,
    required this.onSelected,
  });

  final int selectedMinutes;

  /// Null disables every chip.
  final ValueChanged<int>? onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final select = onSelected;
    return AppRadioGroup(
      label: l10n.settingsLeaveByLeadLabel,
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Text(
                l10n.settingsLeaveByLeadLabel,
                style: AppTextStyles.rowTitle(palette),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                for (final minutes in kLeaveByLeadChoices)
                  Semantics(
                    button: true,
                    inMutuallyExclusiveGroup: true,
                    selected: minutes == selectedMinutes,
                    enabled: select != null,
                    label: l10n.settingsLeadChipSemantic(minutes),
                    hint: select == null
                        ? l10n.settingsLeadChipsDisabledHint
                        : null,
                    onTap: select == null ? null : () => select(minutes),
                    excludeSemantics: true,
                    child: AppChip(
                      label: l10n.settingsLeadChip(minutes),
                      selected: minutes == selectedMinutes,
                      onSelected: select == null
                          ? null
                          : (_) => select(minutes),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// "Notifications / Allowed" status row with an icon: the state never relies
/// on color alone (V-SET-6, A11Y-SYS-2).
class _NotificationsAllowedRow extends StatelessWidget {
  const _NotificationsAllowedRow();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    return Semantics(
      label:
          '${l10n.settingsNotificationsRowTitle}, '
          '${l10n.settingsNotificationsAllowed}',
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              Icon(
                AppIcons.success.fill,
                size: AppSizes.iconLg,
                color: palette.success,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  l10n.settingsNotificationsRowTitle,
                  style: AppTextStyles.rowTitle(palette),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Text(
                l10n.settingsNotificationsAllowed,
                style: TextStyle(
                  fontSize: AppFontSize.callout,
                  color: palette.mutedForeground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/providers/calendars_provider.dart';
import 'package:navigatemyday/features/settings/providers/permission_status_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';

/// Calendar source picker and account management page (S13).
class CalendarPickerPage extends ConsumerWidget {
  const CalendarPickerPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final settings = ref.watch(settingsNotifierProvider);
    final notifier = ref.read(settingsNotifierProvider.notifier);
    final calendarPermission = ref
        .watch(permissionStatusNotifierProvider)
        .valueOrNull
        ?.calendar;
    final calendarsBySource = ref.watch(calendarsBySourceProvider);

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        backgroundColor: palette.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(CupertinoIcons.chevron_back, color: palette.foreground),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Calendar Source',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: palette.foreground,
          ),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: palette.border, height: 1),
        ),
      ),
      body: Builder(
        builder: (context) {
          final activeSource = settings.activeSource;
          final isRestricted =
              calendarPermission == CalendarPermissionState.writeOnly ||
              calendarPermission == CalendarPermissionState.denied;

          final hasCredentials = switch (activeSource) {
            CalendarSource.apple => true,
            CalendarSource.google => AppEnv.hasGoogleCredentials,
            CalendarSource.microsoft => AppEnv.hasMicrosoftCredentials,
          };

          final primaryId = settings.activeChoice.primaryId;
          final allCalendars = calendarsBySource.of(activeSource);
          final extraCalendars = allCalendars
              .where((c) => c.id != primaryId)
              .toList();

          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            children: <Widget>[
              // Sliding Segmented Control for Provider Source
              SizedBox(
                width: double.infinity,
                child: CupertinoSlidingSegmentedControl<CalendarSource>(
                  groupValue: activeSource,
                  backgroundColor: palette.border.withValues(alpha: 0.5),
                  thumbColor: palette.surface,
                  children: const <CalendarSource, Widget>{
                    CalendarSource.apple: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 10,
                      ),
                      child: Text(
                        'Apple',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    CalendarSource.google: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 10,
                      ),
                      child: Text(
                        'Google',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    CalendarSource.microsoft: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 10,
                      ),
                      child: Text(
                        'Microsoft',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  },
                  onValueChanged: (source) {
                    if (source != null) {
                      notifier.setActiveSource(source);
                    }
                  },
                ),
              ),
              const SizedBox(height: 16),

              // Non-blocking banner when OAuth credentials not configured in env
              if (!hasCredentials) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: palette.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: palette.primarySoftForeground.withValues(
                        alpha: 0.2,
                      ),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        CupertinoIcons.info_circle,
                        size: 20,
                        color: palette.primarySoftForeground,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'OAuth client ID not configured in env — using preview calendars',
                          style: TextStyle(
                            fontSize: 13,
                            color: palette.primarySoftForeground,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Inline Warning Banner when calendar permission is restricted
              if (isRestricted) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: palette.warningSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: palette.warning, width: 1),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        CupertinoIcons.exclamationmark_triangle_fill,
                        size: 20,
                        color: palette.warning,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Calendar access is restricted (${calendarPermission?.label ?? ''}).',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: palette.foreground,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 44,
                        child: CupertinoButton(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          color: palette.warning,
                          borderRadius: BorderRadius.circular(8),
                          onPressed: () {
                            PermissionRecoverySheet.show(context);
                          },
                          child: const Text(
                            'Fix access',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // PRIMARY CALENDAR Section
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  'PRIMARY CALENDAR',
                  style: AppTextStyles.tabular(
                    TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: palette.mutedForeground,
                    ),
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: palette.border),
                ),
                child: Column(
                  children: <Widget>[
                    for (int i = 0; i < allCalendars.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          thickness: 1,
                          indent: 44,
                          color: palette.border,
                        ),
                      _PrimaryCalendarRow(
                        calendar: allCalendars[i],
                        isSelected: allCalendars[i].id == primaryId,
                        onTap: () {
                          notifier.setPrimaryCalendar(allCalendars[i].id);
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // EXTRA CALENDARS Section
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  'EXTRA CALENDARS',
                  style: AppTextStyles.tabular(
                    TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: palette.mutedForeground,
                    ),
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: palette.border),
                ),
                child: extraCalendars.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(16),
                        child: Center(
                          child: Text(
                            'No additional calendars available.',
                            style: TextStyle(
                              fontSize: 14,
                              color: palette.mutedForeground,
                            ),
                          ),
                        ),
                      )
                    : Column(
                        children: <Widget>[
                          for (int i = 0; i < extraCalendars.length; i++) ...[
                            if (i > 0)
                              Divider(
                                height: 1,
                                thickness: 1,
                                indent: 44,
                                color: palette.border,
                              ),
                            _ExtraCalendarRow(
                              calendar: extraCalendars[i],
                              isEnabled: settings.activeChoice.extraIds
                                  .contains(extraCalendars[i].id),
                              onChanged: (val) {
                                notifier.toggleExtraCalendar(
                                  extraCalendars[i].id,
                                  enabled: val,
                                );
                              },
                            ),
                          ],
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PrimaryCalendarRow extends StatelessWidget {
  const _PrimaryCalendarRow({
    required this.calendar,
    required this.isSelected,
    required this.onTap,
  });

  final CalendarInfo calendar;
  final bool isSelected;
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
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: Color(calendar.colorValue),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Text(
                        calendar.name,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: palette.foreground,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        calendar.accountLabel,
                        style: TextStyle(
                          fontSize: 12,
                          color: palette.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  isSelected
                      ? CupertinoIcons.checkmark_circle_fill
                      : CupertinoIcons.circle,
                  color: isSelected ? palette.primary : palette.mutedForeground,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExtraCalendarRow extends StatelessWidget {
  const _ExtraCalendarRow({
    required this.calendar,
    required this.isEnabled,
    required this.onChanged,
  });

  final CalendarInfo calendar;
  final bool isEnabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          children: <Widget>[
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: Color(calendar.colorValue),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Row(
                children: <Widget>[
                  Flexible(
                    child: Text(
                      calendar.name,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: palette.foreground,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (!calendar.isWritable) ...[
                    const SizedBox(width: 6),
                    Icon(
                      CupertinoIcons.lock,
                      size: 14,
                      color: palette.mutedForeground,
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(
              height: 44,
              child: CupertinoSwitch(
                value: isEnabled,
                activeTrackColor: palette.primaryFill,
                onChanged: onChanged,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

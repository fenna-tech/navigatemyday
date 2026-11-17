import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/providers/calendars_provider.dart';
import 'package:navigatemyday/features/settings/providers/permission_status_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_icons.dart';

// Component dimensions with no spacing token.
const double _bannerIconSize = 20;
const double _dotSize = 12;
const double _radioIconSize = 22;
const double _lockIconSize = 14;
const double _switchBoxHeight = 44;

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
    final catalog = ref.watch(calendarsBySourceProvider);
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    final sources = CalendarSource.values
        .where((s) => s.isAvailableOn(defaultTargetPlatform))
        .toList();
    final activeSource = sources.contains(settings.activeSource)
        ? settings.activeSource
        : CalendarSource.platformDefault(defaultTargetPlatform);

    // The OS calendar permission only concerns the Apple source (S-R27).
    final isApple = activeSource == CalendarSource.apple;
    final isRestricted =
        isApple &&
        (calendarPermission == CalendarPermissionState.writeOnly ||
            calendarPermission == CalendarPermissionState.denied);
    // Asking for Apple access is the account section's "Allow calendar access".
    final needsAllow =
        isApple && calendarPermission == CalendarPermissionState.notDetermined;

    final primaryId = settings.activeChoice.primaryId;
    final allCalendars = catalog.of(activeSource);
    // Nothing to show once the catalog has loaded (S-R26, S-R39).
    final notSetUp = catalog.hasValue && allCalendars.isEmpty;
    final extraCalendars = allCalendars
        .where((c) => c.id != primaryId)
        .toList();

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        backgroundColor: palette.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(AppIcons.back.regular, color: palette.foreground),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          l10n.calendarPickerTitle,
          style: textTheme.titleLarge?.copyWith(color: palette.foreground),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(AppStroke.hairline),
          child: Container(color: palette.border, height: AppStroke.hairline),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: <Widget>[
          // Sliding Segmented Control for Provider Source
          SizedBox(
            width: double.infinity,
            child: CupertinoSlidingSegmentedControl<CalendarSource>(
              groupValue: activeSource,
              backgroundColor: palette.border.withValues(alpha: 0.5),
              thumbColor: palette.surface,
              children: <CalendarSource, Widget>{
                for (final source in sources)
                  source: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.md,
                    ),
                    child: Text(
                      l10n.calendarSourceShortLabel(source),
                      style: textTheme.labelMedium,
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
          const SizedBox(height: AppSpacing.lg),

          // Connect / disconnect the account of the active source.
          _AccountSection(source: activeSource, needsAppleAllow: needsAllow),

          // Neutral, non-blocking banner when the source has no calendars.
          if (notSetUp) ...[
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: palette.primarySoft,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: palette.primarySoftForeground.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    AppIcons.info.regular,
                    size: _bannerIconSize,
                    color: palette.primarySoftForeground,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      l10n.calendarPickerNotSetUp,
                      style: textTheme.bodyMedium?.copyWith(
                        color: palette.primarySoftForeground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],

          // Inline warning banner when calendar permission is restricted.
          if (isRestricted) ...[
            _PermissionBanner(
              message: l10n.calendarPickerRestricted(
                l10n.calendarPermissionLabel(calendarPermission!),
              ),
              actionLabel: l10n.calendarPickerFixAccess,
              onAction: () => PermissionRecoverySheet.show(context),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],

          // PRIMARY CALENDAR Section
          _buildSectionHeader(
            context,
            l10n.calendarPickerSectionPrimary.toUpperCase(),
          ),
          Container(
            decoration: _cardDecoration(palette),
            child: Column(
              children: <Widget>[
                for (int i = 0; i < allCalendars.length; i++) ...[
                  if (i > 0) _buildDivider(palette),
                  _PrimaryCalendarRow(
                    calendar: allCalendars[i],
                    isSelected: allCalendars[i].id == primaryId,
                    // Only writable calendars may be the primary (S-R28).
                    onTap: allCalendars[i].isWritable
                        ? () => notifier.setPrimaryCalendar(allCalendars[i].id)
                        : null,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),

          // EXTRA CALENDARS Section
          _buildSectionHeader(
            context,
            l10n.calendarPickerSectionExtra.toUpperCase(),
          ),
          Container(
            decoration: _cardDecoration(palette),
            child: extraCalendars.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Center(
                      child: Text(
                        l10n.calendarPickerNoExtras,
                        style: textTheme.bodyMedium?.copyWith(
                          color: palette.mutedForeground,
                        ),
                      ),
                    ),
                  )
                : Column(
                    children: <Widget>[
                      for (int i = 0; i < extraCalendars.length; i++) ...[
                        if (i > 0) _buildDivider(palette),
                        _ExtraCalendarRow(
                          calendar: extraCalendars[i],
                          isEnabled: settings.activeChoice.extraIds.contains(
                            extraCalendars[i].id,
                          ),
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
      ),
    );
  }

  BoxDecoration _cardDecoration(AppPalette palette) {
    return BoxDecoration(
      color: palette.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      border: Border.all(color: palette.border),
    );
  }

  Widget _buildDivider(AppPalette palette) {
    return Divider(
      height: AppStroke.hairline,
      thickness: AppStroke.hairline,
      indent: AppSpacing.lg + _dotSize + AppSpacing.lg,
      color: palette.border,
    );
  }

  Widget _buildSectionHeader(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpacing.xs,
        bottom: AppSpacing.sm,
      ),
      child: Text(
        text,
        style: AppTextStyles.tabular(
          Theme.of(context).textTheme.labelSmall!
              .copyWith(color: context.palette.mutedForeground),
        ),
      ),
    );
  }
}

/// Account controls of the active source (temporary UI): connect, disconnect,
/// sign in again; for Apple, the iOS access controls.
class _AccountSection extends ConsumerWidget {
  const _AccountSection({required this.source, required this.needsAppleAllow});

  final CalendarSource source;

  /// The OS has not been asked for Apple Calendar access yet.
  final bool needsAppleAllow;

  static bool _isAdminConsent(AppFailure? failure) =>
      failure is ForbiddenFailure &&
      failure.serverCode == 'admin_consent_required';

  Future<void> _connect(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final result = await ref
        .read(calendarAccountsProvider.notifier)
        .connect(source);
    if (source == CalendarSource.apple) {
      // Re-read the OS status so the access state follows the prompt.
      await ref.read(permissionStatusNotifierProvider.notifier).onAppResumed();
    }
    if (!context.mounted) return;
    if (result case Err(:final error)) {
      if (error is CancelledFailure || _isAdminConsent(error)) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.calendarConnectFailed),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _confirmDisconnect(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final provider = l10n.calendarSourceShortLabel(source);
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: Text(l10n.calendarDisconnectConfirmTitle(provider)),
        content: Text(l10n.calendarDisconnectConfirmBody),
        actions: <Widget>[
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            textStyle: TextStyle(color: dialogContext.palette.error),
            child: Text(l10n.calendarDisconnect),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final result = await ref
        .read(calendarAccountsProvider.notifier)
        .disconnect(source);
    if (result.isErr) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.calendarDisconnectFailed),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(
      calendarAccountsProvider.select((accounts) => accounts[source]),
    );
    if (status == null || status.connection == CalendarConnection.unavailable) {
      return const SizedBox.shrink();
    }
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final provider = l10n.calendarSourceShortLabel(source);
    final isApple = source == CalendarSource.apple;
    final connection = status.connection;

    Widget message(String text, {Color? color}) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Text(
        text,
        style: textTheme.bodyMedium?.copyWith(
          color: color ?? palette.foreground,
        ),
      ),
    );

    final children = <Widget>[];
    switch (connection) {
      case CalendarConnection.notConfigured:
        children.add(
          message(l10n.calendarPickerNotSetUp, color: palette.mutedForeground),
        );
      case CalendarConnection.connecting:
        children.add(
          _AccountButton(label: l10n.calendarConnecting, busy: true),
        );
      case CalendarConnection.connected:
        children.add(
          Semantics(
            container: true,
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    status.account?.label ?? provider,
                    style: textTheme.titleSmall?.copyWith(
                      color: palette.foreground,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (!isApple)
                  _AccountButton(
                    label: l10n.calendarDisconnect,
                    secondary: true,
                    onPressed: () => _confirmDisconnect(context, ref),
                  ),
              ],
            ),
          ),
        );
      case CalendarConnection.needsReauth:
        children
          ..add(message(l10n.calendarNeedsReauth(provider)))
          ..add(
            _AccountButton(
              label: l10n.calendarSignInAgain,
              onPressed: () => _connect(context, ref),
            ),
          );
      case CalendarConnection.signedOut || CalendarConnection.denied:
        // Apple: only "Allow" while access can still be asked for.
        if (!isApple) {
          children.add(
            _AccountButton(
              label: l10n.calendarConnect(provider),
              onPressed: () => _connect(context, ref),
            ),
          );
        } else if (connection == CalendarConnection.signedOut ||
            needsAppleAllow) {
          children.add(
            _AccountButton(
              label: l10n.calendarAllowAccess,
              onPressed: () => _connect(context, ref),
            ),
          );
        }
      case CalendarConnection.unavailable:
        break;
    }

    if (_isAdminConsent(status.lastFailure) && !isApple) {
      children.insert(
        0,
        message(l10n.calendarAdminConsent, color: palette.error),
      );
    }

    if (isApple) {
      if (children.isNotEmpty) {
        children.add(const SizedBox(height: AppSpacing.sm));
      }
      children.add(
        _AccountButton(
          label: l10n.calendarManageInSettings,
          secondary: true,
          onPressed: () => ref
              .read(permissionStatusNotifierProvider.notifier)
              .openAppSettings(),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: AppSpacing.xs,
              bottom: AppSpacing.sm,
            ),
            child: Text(
              l10n.calendarAccountSection.toUpperCase(),
              style: AppTextStyles.tabular(
                textTheme.labelSmall!.copyWith(color: palette.mutedForeground),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: palette.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

/// A button of the account section: filled, or [secondary] (text only);
/// [busy] shows a progress indicator and disables it.
class _AccountButton extends StatelessWidget {
  const _AccountButton({
    required this.label,
    this.onPressed,
    this.secondary = false,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool secondary;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final disabled = busy || onPressed == null;
    final Color textColor = secondary
        ? palette.primary
        : disabled
        ? palette.mutedForeground
        : palette.primaryForeground;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
      child: CupertinoButton(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        color: secondary ? null : palette.primaryFill,
        disabledColor: palette.border,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        minimumSize: const Size(AppSizes.minTapTarget, AppSizes.minTapTarget),
        onPressed: busy ? null : onPressed,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (busy) ...[
              const CupertinoActivityIndicator(),
              const SizedBox(width: AppSpacing.sm),
            ],
            Flexible(
              child: Text(
                label,
                style: textTheme.labelMedium?.copyWith(color: textColor),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Warning banner with one action button (restricted or not-yet-allowed
/// calendar access).
class _PermissionBanner extends StatelessWidget {
  const _PermissionBanner({
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: palette.warningSoft,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: palette.warning, width: AppStroke.hairline),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            AppIcons.warning.fill,
            size: _bannerIconSize,
            color: palette.warning,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              message,
              style: textTheme.bodyMedium?.copyWith(color: palette.foreground),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
            child: CupertinoButton(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              color: palette.warningSoft,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              onPressed: onAction,
              child: Text(
                actionLabel,
                style: textTheme.labelMedium?.copyWith(color: palette.warning),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CalendarDot extends StatelessWidget {
  const _CalendarDot(this.calendar);

  final CalendarInfo calendar;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _dotSize,
      height: _dotSize,
      decoration: BoxDecoration(
        color: Color(calendar.colorValue),
        shape: BoxShape.circle,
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

  /// Null for a read-only calendar, which cannot be the primary.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final enabled = onTap != null;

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
                _CalendarDot(calendar),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Text(
                        calendar.name,
                        style: textTheme.titleSmall?.copyWith(
                          color: enabled
                              ? palette.foreground
                              : palette.mutedForeground,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        calendar.accountLabel,
                        style: textTheme.bodySmall?.copyWith(
                          color: palette.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  isSelected
                      ? AppIcons.radioOn.fill
                      : AppIcons.radioOff.regular,
                  color: isSelected ? palette.primary : palette.mutedForeground,
                  size: _radioIconSize,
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
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: <Widget>[
            _CalendarDot(calendar),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Row(
                children: <Widget>[
                  Flexible(
                    child: Text(
                      calendar.name,
                      style: textTheme.titleSmall?.copyWith(
                        color: palette.foreground,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (!calendar.isWritable) ...[
                    const SizedBox(width: AppSpacing.sm),
                    Icon(
                      AppIcons.lock.regular,
                      size: _lockIconSize,
                      color: palette.mutedForeground,
                      semanticLabel: l10n.calendarPickerReadOnly,
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(
              height: _switchBoxHeight,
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

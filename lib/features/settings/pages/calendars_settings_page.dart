import 'package:flutter/foundation.dart'
    show TargetPlatform, debugPrint, defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/calendars/calendar_catalog.dart';
import 'package:navigatemyday/data/calendars/models/provider_account.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/providers/calendars_provider.dart';
import 'package:navigatemyday/features/settings/providers/permission_status_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/settings/widgets/default_calendar_sheet.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';
import 'package:navigatemyday/features/settings/widgets/disconnect_calendar_account_sheet.dart';
import 'package:navigatemyday/features/settings/widgets/settings_scaffold.dart';
import 'package:navigatemyday/features/settings/widgets/settings_section_label.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/ui.dart';

/// Settings -> Calendars page (V-SET-8, V-SET-9, V-SET-10, V-SET-11,
/// V-SET-16, A11Y-SET-4, A11Y-SET-7).
///
/// Source radio rows with the account state in the text, the "Default for new
/// events" and "Choose calendars" rows of the active source, and the
/// per-source account actions.
class CalendarsSettingsPage extends ConsumerStatefulWidget {
  const CalendarsSettingsPage({super.key});

  @override
  ConsumerState<CalendarsSettingsPage> createState() =>
      _CalendarsSettingsPageState();
}

class _CalendarsSettingsPageState extends ConsumerState<CalendarsSettingsPage> {
  /// The source whose interactive sign-in is running, if any.
  CalendarSource? _connecting;

  static bool _isAdminConsent(AppFailure? failure) =>
      failure is ForbiddenFailure &&
      failure.serverCode == 'admin_consent_required';

  void _showError(String text) {
    ToastController.maybeOf(context)
        ?.show(kind: AppStatusKind.error, text: text);
  }

  /// Selects [source]: a connected one becomes active at once; any other one
  /// is connected first (OS prompt for Apple, provider sign-in otherwise) and
  /// becomes active only on success. Cancel or failure keeps the previous
  /// source (V-SET-8).
  Future<void> _selectSource(
    CalendarSource source,
    CalendarConnection? connection,
  ) async {
    if (_connecting != null || connection == CalendarConnection.connecting) {
      return;
    }
    final settingsNotifier = ref.read(settingsNotifierProvider.notifier);
    if (connection == CalendarConnection.connected) {
      settingsNotifier.setActiveSource(source);
      return;
    }
    final l10n = AppLocalizations.of(context);
    final permissions = ref.read(permissionStatusNotifierProvider.notifier);
    setState(() => _connecting = source);
    final Result<ProviderAccount, AppFailure> result;
    try {
      result = await ref
          .read(calendarAccountsProvider.notifier)
          .connect(source);
    } on Object catch (error) {
      // A thrown platform error counts as a failed connect.
      debugPrint('Calendar connect for ${source.name} threw: $error');
      if (mounted) {
        setState(() => _connecting = null);
        _showError(l10n.calendarConnectFailed);
      }
      return;
    }
    try {
      if (source == CalendarSource.apple) {
        // Re-read the OS status so the access state follows the prompt.
        await permissions.onAppResumed();
      }
    } on Object catch (error) {
      // The connect result decides; the status re-reads on the next resume.
      debugPrint('Permission refresh after connect threw: $error');
    } finally {
      if (mounted) setState(() => _connecting = null);
    }
    if (result case Err(:final error)) {
      // A dismissed prompt is not an error; admin consent shows as a banner.
      if (error is CancelledFailure || _isAdminConsent(error)) return;
      if (mounted) _showError(l10n.calendarConnectFailed);
      return;
    }
    settingsNotifier.setActiveSource(source);
  }

  Future<void> _removeAccount(CalendarSource source) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDisconnectCalendarAccountSheet(
      context,
      sourceName: l10n.calendarSourceShortLabel(source),
    );
    if (!confirmed || !mounted) return;
    // The catalog reloads by itself when the accounts change.
    final result = await ref
        .read(calendarAccountsProvider.notifier)
        .disconnect(source);
    if (!mounted || result.isOk) return;
    // Sign-out can succeed and only the cache clean-up fail: the account is
    // gone then, so there is nothing to retry and no error to show.
    final connection = ref.read(calendarAccountsProvider)[source]?.connection;
    const stillThere = {
      CalendarConnection.connected,
      CalendarConnection.needsReauth,
    };
    if (stillThere.contains(connection)) {
      _showError(l10n.calendarDisconnectFailed);
    }
  }

  Future<void> _chooseDefault(
    List<CalendarInfo> candidates,
    String selectedId,
    CalendarSource activeSource,
  ) async {
    final id = await showDefaultCalendarSheet(
      context,
      candidates: candidates,
      selectedId: selectedId,
    );
    if (id == null || !mounted) return;
    ref
        .read(settingsNotifierProvider.notifier)
        .setDefaultCalendar(activeSource, id);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final settings = ref.watch(settingsNotifierProvider);
    final accounts = ref.watch(calendarAccountsProvider);
    final catalog = ref.watch(calendarsBySourceProvider);
    final calendarPermission = ref
        .watch(permissionStatusNotifierProvider)
        .value
        ?.calendar;

    final sources = CalendarSource.values
        .where((s) => s.isAvailableOn(defaultTargetPlatform))
        .toList();
    final activeSource = sources.contains(settings.activeSource)
        ? settings.activeSource
        : CalendarSource.platformDefault(defaultTargetPlatform);
    final choice =
        settings.choicesBySource[activeSource] ??
        const CalendarChoice(primaryId: '');
    final calendars = catalog.of(activeSource);

    // Banners (V-SET-11, S-R26, S-R27).
    final notSetUp = catalog.hasValue && calendars.isEmpty;
    final isRestricted =
        activeSource == CalendarSource.apple &&
        (calendarPermission == CalendarPermissionState.writeOnly ||
            calendarPermission == CalendarPermissionState.denied);
    final adminConsent = [
      for (final source in sources)
        if (source != CalendarSource.apple &&
            _isAdminConsent(accounts[source]?.lastFailure))
          source,
    ];

    // Default for new events (V-SET-10).
    final candidates = defaultCalendarCandidates(
      choice: choice,
      catalog: calendars,
    );
    final defaultId = resolveDefaultCalendarId(
      choice: choice,
      catalog: calendars,
      storedId: settings.storedDefaultCalendarId(activeSource),
    );
    String defaultName = l10n.settingsDefaultCalendarNone;
    for (final calendar in candidates) {
      if (calendar.id == defaultId) defaultName = calendar.name;
    }

    final checkedCount = calendars
        .where(
          (c) => c.id == choice.primaryId || choice.extraIds.contains(c.id),
        )
        .length;
    final chooseValue = l10n.settingsChooseCalendarsValue(checkedCount);

    // Google and Microsoft accounts that can be disconnected, including a
    // broken one that needs sign-in, so it can be removed (V-SET-9).
    final removable = [
      for (final source in sources)
        if (source != CalendarSource.apple &&
            const {
              CalendarConnection.connected,
              CalendarConnection.needsReauth,
            }.contains(accounts[source]?.connection))
          source,
    ];

    return SettingsScaffold(
      title: l10n.settingsRowCalendars,
      children: [
        const SizedBox(height: AppSpacing.lg),
        if (notSetUp) ...[
          AppBanner(
            kind: AppStatusKind.info,
            text: l10n.calendarPickerNotSetUp,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (isRestricted) ...[
          AppBanner(
            kind: AppStatusKind.warning,
            text: l10n.settingsCalendarAccessRestricted,
            actionLabel: l10n.calendarPickerFixAccess,
            onAction: () => PermissionRecoverySheet.show(context),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (adminConsent.isNotEmpty) ...[
          AppBanner(kind: AppStatusKind.error, text: l10n.calendarAdminConsent),
          const SizedBox(height: AppSpacing.sm),
        ],
        SettingsSectionLabel(l10n.settingsCalendarSourceTitle),
        AppRadioGroup(
          label: l10n.settingsCalendarSourceTitle,
          child: Column(
            children: [
              for (final source in sources)
                _SourceRow(
                  source: source,
                  status: accounts[source],
                  connecting: _connecting == source,
                  selected: source == activeSource,
                  onTap: () =>
                      _selectSource(source, accounts[source]?.connection),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        _DefaultCalendarRow(
          value: defaultName,
          enabled: candidates.isNotEmpty,
          onTap: () => _chooseDefault(candidates, defaultId, activeSource),
        ),
        const SizedBox(height: AppSpacing.sm),
        _RootStyleRow(
          label: l10n.settingsRowSemanticLabel(
            l10n.settingsChooseCalendarsTitle,
            chooseValue,
          ),
          onTap: () => context.push(AppRoutes.settingsCalendarPicker),
          child: SettingRow(
            icon: AppIcons.calendar,
            badgeColor: palette.badgeRed,
            title: l10n.settingsChooseCalendarsTitle,
            value: chooseValue,
            onTap: () => context.push(AppRoutes.settingsCalendarPicker),
          ),
        ),
        if (removable.isNotEmpty || sources.contains(CalendarSource.apple)) ...[
          const SizedBox(height: AppSpacing.xxl),
          for (final source in removable)
            _DestructiveTextButton(
              label: l10n.settingsDisconnectSource(
                l10n.calendarSourceShortLabel(source),
              ),
              onPressed: () => _removeAccount(source),
            ),
          if (sources.contains(CalendarSource.apple) &&
              defaultTargetPlatform == TargetPlatform.iOS)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppButton(
                kind: AppButtonKind.text,
                label: l10n.settingsManageInIosSettings,
                onPressed: () => ref
                    .read(permissionStatusNotifierProvider.notifier)
                    .openAppSettings(),
              ),
            ),
        ],
      ],
    );
  }
}

/// A source `row/radio` (V-SET-8, V-SET-16): provider logo or icon, name,
/// account state as text. The node reads "source, state", `checked`.
class _SourceRow extends StatelessWidget {
  const _SourceRow({
    required this.source,
    required this.status,
    required this.connecting,
    required this.selected,
    required this.onTap,
  });

  final CalendarSource source;
  final AccountStatus? status;

  /// This source's interactive sign-in is running.
  final bool connecting;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final name = l10n.calendarSourceShortLabel(source);

    final state = switch (status?.connection) {
      _ when connecting => l10n.calendarConnecting,
      CalendarConnection.connecting => l10n.settingsAccountChecking,
      // Connected after an offline restore: the account is not known yet.
      CalendarConnection.connected =>
        status?.account?.label ?? l10n.settingsAccountConnected,
      CalendarConnection.needsReauth => l10n.settingsAccountNeedsSignIn,
      _ => l10n.settingsAccountNotConnected,
    };

    // Apple's logo is not allowed and Google's G only fits a sign-in button
    // (assets/branding/logos/README.md): both keep a generic glyph.
    final Widget leading = switch (source) {
      CalendarSource.microsoft => Image.asset(
        'assets/branding/logos/microsoft_logo.png',
        width: AppSizes.iconLg,
        height: AppSizes.iconLg,
        excludeFromSemantics: true,
      ),
      CalendarSource.google => ExcludeSemantics(
        child: Icon(
          AppIcons.calendarAdd.regular,
          size: AppSizes.iconLg,
          color: palette.foreground,
        ),
      ),
      CalendarSource.apple => ExcludeSemantics(
        child: Icon(
          AppIcons.calendar.regular,
          size: AppSizes.iconLg,
          color: palette.foreground,
        ),
      ),
    };

    return Semantics(
      excludeSemantics: true,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      enabled: true,
      label: l10n.settingsSourceRowSemantic(name, state),
      onTap: onTap,
      child: AppRadioRow(
        title: name,
        subtitle: state,
        selected: selected,
        leading: leading,
        onTap: onTap,
      ),
    );
  }
}

/// The "Default for new events" row. Disabled (dimmed, with the visible note
/// and the same text as the hint) when no checked calendar is writable.
class _DefaultCalendarRow extends StatelessWidget {
  const _DefaultCalendarRow({
    required this.value,
    required this.enabled,
    required this.onTap,
  });

  final String value;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final title = l10n.settingsDefaultCalendarTitle;
    final note = l10n.settingsDefaultCalendarDisabledNote;

    final row = SettingRow(
      icon: AppIcons.calendarAdd,
      badgeColor: palette.badgeRed,
      title: title,
      value: value,
      onTap: enabled ? onTap : null,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _RootStyleRow(
          label: l10n.settingsRowSemanticLabel(title, value),
          hint: enabled ? null : note,
          onTap: enabled ? onTap : null,
          child: enabled
              ? row
              : Opacity(opacity: AppOpacity.disabled, child: row),
        ),
        // The row's hint already reads the note; keep the visible copy out of
        // the tree so it is not merged into the row label (A11Y-SET-7).
        if (!enabled)
          ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsetsDirectional.only(
                start: AppSpacing.lg,
                end: AppSpacing.lg,
                top: AppSpacing.xs,
              ),
              child: Text(
                note,
                style: TextStyle(
                  fontSize: AppFontSize.callout,
                  color: palette.mutedForeground,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// One merged "title, value" button node around a `SettingRow` (A11Y-SET-7).
/// A disabled row reads its note through [hint]; the visible note is excluded
/// from semantics.
class _RootStyleRow extends StatelessWidget {
  const _RootStyleRow({
    required this.label,
    required this.onTap,
    required this.child,
    this.hint,
  });

  final String label;
  final String? hint;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      hint: hint,
      excludeSemantics: true,
      onTap: onTap,
      child: child,
    );
  }
}

/// Destructive text button ("Disconnect Google"): error-colored label, 48 dp
/// tall, aligned with the row text above it.
class _DestructiveTextButton extends StatelessWidget {
  const _DestructiveTextButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final radius = BorderRadius.circular(AppRadius.lg);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: AppSpacing.xs),
        child: Semantics(
          container: true,
          button: true,
          enabled: true,
          label: label,
          onTap: onPressed,
          excludeSemantics: true,
          child: AppPressable(
            onPressed: onPressed,
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.minTapTarget,
                minWidth: AppSizes.minTapTarget,
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.md,
                ),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(
                    label,
                    style: AppTextStyles.buttonLabel.copyWith(
                      color: palette.error,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

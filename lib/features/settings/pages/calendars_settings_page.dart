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
import 'package:navigatemyday/features/settings/models/calendar_fallback.dart';
import 'package:navigatemyday/features/settings/providers/calendar_disconnect_controller.dart';
import 'package:navigatemyday/features/settings/providers/calendars_provider.dart';
import 'package:navigatemyday/features/settings/providers/permission_status_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/settings/widgets/default_calendar_sheet.dart';
import 'package:navigatemyday/features/settings/widgets/disconnect_account_button.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';
import 'package:navigatemyday/features/settings/widgets/disconnect_calendar_account_sheet.dart';
import 'package:navigatemyday/features/settings/widgets/settings_scaffold.dart';
import 'package:navigatemyday/features/settings/widgets/settings_section_label.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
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

  /// One focus node per source radio row (R11-R27).
  final Map<CalendarSource, FocusNode> _focusNodes = {
    for (final source in CalendarSource.values) source: FocusNode(),
  };

  @override
  void dispose() {
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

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

  Future<void> _disconnect(CalendarSource source) async {
    final l10n = AppLocalizations.of(context);
    final fallback = disconnectFallback(
      source: source,
      activeSource: ref.read(settingsNotifierProvider).activeSource,
      accounts: ref.read(calendarAccountsProvider),
      platform: defaultTargetPlatform,
    );
    final confirmed = await showDisconnectCalendarAccountSheet(
      context,
      sourceName: l10n.calendarSourceShortLabel(source),
      fallbackName: fallback == null
          ? null
          : l10n.calendarSourceShortLabel(fallback),
    );
    if (!confirmed || !mounted) return;
    final busy = l10n.settingsDisconnectingSource(
      l10n.calendarSourceShortLabel(source),
    );
    A11yAnnouncer.announce(
      context,
      busy.endsWith('\u2026') ? busy.substring(0, busy.length - 1) : busy,
    );
    final outcome = await ref
        .read(calendarDisconnectControllerProvider.notifier)
        .run(source);
    if (outcome == null || !mounted) return;
    // Focus the disconnected row once the rebuild has removed the button,
    // then announce the outcome (R11-R27, R11-R29).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _focusNodes[source]?.requestFocus();
      final done = AppLocalizations.of(context);
      final name = done.calendarSourceShortLabel(source);
      final applied = outcome.appliedFallback;
      A11yAnnouncer.announce(
        context,
        applied == null
            ? done.settingsSourceDisconnected(name)
            : done.settingsSourceDisconnectedFallback(
                name,
                done.calendarSourceShortLabel(applied),
              ),
      );
    });
    WidgetsBinding.instance.ensureVisualUpdate();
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
    final appleNotAsked =
        activeSource == CalendarSource.apple &&
        calendarPermission == CalendarPermissionState.notDetermined;
    final notSetUp = catalog.hasValue && calendars.isEmpty && !appleNotAsked;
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

    // Google and Microsoft accounts that can be disconnected, in every state
    // except not connected, including connecting (R11-R13).
    final removable = [
      for (final source in sources)
        if (source != CalendarSource.apple &&
            const {
              CalendarConnection.connected,
              CalendarConnection.needsReauth,
              CalendarConnection.connecting,
            }.contains(accounts[source]?.connection))
          source,
    ];
    final busySources = ref.watch(calendarDisconnectControllerProvider);
    // Manage is hidden while it would be redundant (R11-R33).
    final showManage =
        sources.contains(CalendarSource.apple) &&
        defaultTargetPlatform == TargetPlatform.iOS &&
        !isRestricted &&
        calendarPermission != CalendarPermissionState.notDetermined;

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
        if (appleNotAsked) ...[
          AppBanner(
            kind: AppStatusKind.info,
            text: l10n.calendarPickerNotAllowed,
            actionLabel: l10n.calendarPickerAllow,
            onAction: () => _selectSource(
              CalendarSource.apple,
              accounts[CalendarSource.apple]?.connection,
            ),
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
                  key: ValueKey('source-row-${source.name}'),
                  focusNode: _focusNodes[source],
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
          enabled: candidates.isNotEmpty && !appleNotAsked && !isRestricted,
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
        if (removable.isNotEmpty || showManage) ...[
          const SizedBox(height: AppSpacing.xxl),
          SettingsSectionLabel(l10n.settingsAccountsTitle),
          if (showManage)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppButton(
                key: const ValueKey('manage-ios-settings'),
                kind: AppButtonKind.text,
                label: l10n.settingsManageInIosSettings,
                onPressed: () => ref
                    .read(permissionStatusNotifierProvider.notifier)
                    .openAppSettings(),
              ),
            ),
          for (final source in removable)
            DisconnectAccountButton(
              key: ValueKey('disconnect-${source.name}'),
              source: l10n.calendarSourceShortLabel(source),
              busy: busySources.contains(source),
              onPressed: () => _disconnect(source),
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
    super.key,
    required this.focusNode,
    required this.source,
    required this.status,
    required this.connecting,
    required this.selected,
    required this.onTap,
  });

  final FocusNode? focusNode;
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
        focusNode: focusNode,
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

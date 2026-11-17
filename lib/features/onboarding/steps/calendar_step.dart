import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/data/calendars/accounts/calendar_accounts.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/onboarding/widgets/onboarding_step_scaffold.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_radio_group.dart';
import 'package:navigatemyday/ui/app_radio_row.dart';

/// Step 2 of 6: Calendar (V-ONB-4, V-ONB-12). Continue connects the selected
/// source; Skip moves on without connecting.
class CalendarStep extends ConsumerStatefulWidget {
  const CalendarStep({
    super.key,
    required this.headingFocusNode,
    required this.onNext,
    required this.onBack,
    this.onBusyChanged,
    this.reverse = false,
  });

  final FocusNode headingFocusNode;
  final VoidCallback onNext;
  final VoidCallback onBack;

  /// Reports a pending request so the flow can swallow Back meanwhile.
  final ValueChanged<bool>? onBusyChanged;
  final bool reverse;

  @override
  ConsumerState<CalendarStep> createState() => _CalendarStepState();
}

class _CalendarStepState extends ConsumerState<CalendarStep> {
  late CalendarSource _selected;
  bool _connecting = false;
  String? _error;

  List<CalendarSource> get _sources => CalendarSource.values
      .where((s) => s.isAvailableOn(defaultTargetPlatform))
      .toList();

  @override
  void initState() {
    super.initState();
    // Apple on iOS and Google elsewhere, unless the stored source is already
    // connected (a replay shows the existing choice preselected, V-ONB-12).
    final stored = ref.read(settingsNotifierProvider).activeSource;
    final connected = ref.read(calendarAccountsProvider)[stored]?.connection;
    _selected =
        stored.isAvailableOn(defaultTargetPlatform) &&
            connected == CalendarConnection.connected
        ? stored
        : CalendarSource.platformDefault(defaultTargetPlatform);
  }

  String _name(AppLocalizations l10n, CalendarSource source) =>
      switch (source) {
        CalendarSource.apple => l10n.onboardingCalendarApple,
        CalendarSource.google => l10n.onboardingCalendarGoogle,
        CalendarSource.microsoft => l10n.onboardingCalendarMicrosoft,
      };

  void _select(CalendarSource source) {
    if (_connecting || source == _selected) return;
    setState(() {
      _selected = source;
      _error = null;
    });
  }

  Future<void> _continue() async {
    if (_connecting) return;
    final source = _selected;
    // Already connected (a replay): keep it and move on, no second sign-in.
    if (ref.read(calendarAccountsProvider)[source]?.connection ==
        CalendarConnection.connected) {
      ref.read(settingsNotifierProvider.notifier).setActiveSource(source);
      widget.onNext();
      return;
    }
    final l10n = AppLocalizations.of(context);
    setState(() {
      _connecting = true;
      _error = null;
    });
    widget.onBusyChanged?.call(true);
    final result = await ref
        .read(calendarAccountsProvider.notifier)
        .connect(source);
    if (!mounted) return;
    switch (result) {
      case Ok():
        // Only a successful connect changes the stored source.
        ref.read(settingsNotifierProvider.notifier).setActiveSource(source);
        setState(() => _connecting = false);
        widget.onNext();
      case Err(:final error):
        // A dismissed prompt or sign-in is not a failure: stay, no message.
        if (error is CancelledFailure) {
          setState(() => _connecting = false);
          widget.onBusyChanged?.call(false);
          return;
        }
        final message = l10n.onbCalendarConnectError(_name(l10n, source));
        setState(() {
          _connecting = false;
          _error = message;
        });
        widget.onBusyChanged?.call(false);
        A11yAnnouncer.announce(context, message, assertive: true);
    }
  }

  void _skip() {
    if (_connecting) return;
    widget.onNext();
  }

  // Apple's logo is not allowed and Google's G only fits a sign-in button
  // (assets/branding/logos/README.md): both keep a generic glyph.
  Widget _logo(CalendarSource source) {
    final palette = context.palette;
    return switch (source) {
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
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final accounts = ref.watch(calendarAccountsProvider);
    final error = _error;

    String? account(CalendarSource source) {
      final status = accounts[source];
      return status?.connection == CalendarConnection.connected
          ? status?.account?.label
          : null;
    }

    return OnboardingStepScaffold(
      step: 2,
      heading: l10n.onbCalendarTitle,
      headingFocusNode: widget.headingFocusNode,
      body: l10n.onbCalendarBody,
      reverse: widget.reverse,
      onBack: widget.onBack,
      primaryAction: AppButton(
        label: l10n.onboardingContinue,
        expand: true,
        loading: _connecting,
        onPressed: _continue,
      ),
      secondaryAction: AppButton(
        label: l10n.onbSkip,
        kind: AppButtonKind.text,
        expand: true,
        onPressed: _skip,
      ),
      children: [
        AppRadioGroup(
          label: l10n.onbCalendarGroupLabel,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final source in _sources)
                AppRadioRow(
                  title: _name(l10n, source),
                  subtitle: account(source),
                  selected: source == _selected,
                  leading: _logo(source),
                  onTap: () => _select(source),
                ),
            ],
          ),
        ),
        if (error != null)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Icon(
                  AppIcons.error.fill,
                  size: AppSizes.iconMd,
                  color: palette.error,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  error,
                  style: TextStyle(
                    fontSize: AppFontSize.callout,
                    color: palette.error,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/core/config/app_flavor_provider.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';
import 'package:navigatemyday/features/settings/providers/permission_status_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';

// Component dimensions with no token.
const int _stepCount = 4;
const double _pillHeight = 4;
const double _logoSize = 64;
const double _logoIconSize = 34;
const double _featureBadgeSize = 38;
const double _featureIconSize = 20;
const double _rowBadgeSize = 32;
const double _rowIconSize = 18;
const double _checkSize = 22;
const double _noteIconSize = 22;
const double _switchBoxHeight = 44;

/// Brand marks of the calendar providers (Settings Q20). These are the
/// providers' own colors, not theme tokens, so they stay the same in light and
/// dark mode and are kept in this one place.
const Map<CalendarSource, Color> _providerBrandColors = {
  CalendarSource.apple: Color(0xFFEF4444),
  CalendarSource.google: Color(0xFF2563EB),
  CalendarSource.microsoft: Color(0xFF0078D4),
};

/// 4-step onboarding introduction and initial setup wizard (S0).
class OnboardingFlow extends ConsumerStatefulWidget {
  const OnboardingFlow({super.key, this.onJoinGroup});

  /// Called by "Join a shared group". When null it only completes onboarding.
  final VoidCallback? onJoinGroup;

  @override
  ConsumerState<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends ConsumerState<OnboardingFlow> {
  int _currentStep = 0;

  // Read in `build` (`ref.watch` is only allowed there) for the step builders.
  late AppSettings _settings;
  PermissionStatuses? _permissions;
  bool _showDebug = false;

  SettingsNotifier get _settingsNotifier =>
      ref.read(settingsNotifierProvider.notifier);

  /// Switch on asks the OS; switch off cannot revoke, and a refusal leaves the
  /// switch off: both open the recovery guidance (Q8). Never shows "on" when
  /// not granted (S-R13).
  Future<void> _onPermissionSwitch(
    bool wanted,
    Future<AppPermissionStatus> Function() request,
  ) async {
    if (wanted) {
      final result = await request();
      if (result.isGranted || !mounted) return;
    }
    if (!mounted) return;
    PermissionRecoverySheet.show(context);
  }

  void _nextStep() {
    if (_currentStep < _stepCount - 1) {
      setState(() => _currentStep++);
    } else {
      _settingsNotifier.completeOnboarding();
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    }
  }

  void _joinGroup() {
    final onJoinGroup = widget.onJoinGroup;
    if (onJoinGroup != null) {
      onJoinGroup();
    } else {
      _settingsNotifier.completeOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    _settings = ref.watch(settingsNotifierProvider);
    _permissions = ref.watch(permissionStatusNotifierProvider).valueOrNull;
    _showDebug = showDebugControlsFor(ref.watch(appFlavorProvider));

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // Top navigation and step indicator
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: AppSizes.minTapTarget,
                    height: AppSizes.minTapTarget,
                    child: _currentStep > 0
                        ? IconButton(
                            tooltip: l10n.onboardingBackTooltip,
                            icon: Icon(
                              CupertinoIcons.chevron_back,
                              color: palette.foreground,
                            ),
                            onPressed: _prevStep,
                          )
                        : const SizedBox.shrink(),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        l10n.onboardingStepLabel(_currentStep + 1, _stepCount),
                        style: AppTextStyles.tabular(
                          textTheme.labelMedium!.copyWith(
                            color: palette.mutedForeground,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSizes.minTapTarget),
                ],
              ),
            ),

            // Step progress pills
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
              child: Row(
                children: List.generate(_stepCount, (index) {
                  final isActive = index <= _currentStep;
                  return Expanded(
                    child: Container(
                      height: _pillHeight,
                      margin: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xxs,
                      ),
                      decoration: BoxDecoration(
                        color: isActive ? palette.primary : palette.border,
                        borderRadius: BorderRadius.circular(AppRadius.xs),
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            // Step content
            Expanded(
              child: switch (_currentStep) {
                0 => _buildWelcomeStep(context),
                1 => _buildCalendarStep(context),
                2 => _buildPermissionsStep(context),
                _ => _buildMapsModeStep(context),
              },
            ),
          ],
        ),
      ),
    );
  }

  EdgeInsets get _stepPadding => const EdgeInsets.symmetric(
    horizontal: AppSpacing.xl,
    vertical: AppSpacing.sm,
  );

  Widget _stepHeader(BuildContext context, String title, String summary) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const SizedBox(height: AppSpacing.sm),
        Text(
          title,
          style: textTheme.headlineLarge?.copyWith(color: palette.foreground),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          summary,
          style: textTheme.bodyMedium?.copyWith(color: palette.mutedForeground),
        ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }

  Widget _buildWelcomeStep(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: _stepPadding,
      children: <Widget>[
        const SizedBox(height: AppSpacing.sm),
        Center(
          child: Container(
            width: _logoSize,
            height: _logoSize,
            decoration: BoxDecoration(
              color: palette.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.xl),
              border: Border.all(
                color: palette.primary,
                width: AppStroke.hairline,
              ),
            ),
            child: Center(
              child: ExcludeSemantics(
                child: Icon(
                  CupertinoIcons.compass_fill,
                  size: _logoIconSize,
                  color: palette.primary,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          l10n.onboardingWelcomeTitle,
          style: textTheme.headlineLarge?.copyWith(color: palette.foreground),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.onboardingWelcomeSummary,
          style: textTheme.bodyMedium?.copyWith(color: palette.mutedForeground),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xl),
        _FeatureCard(
          badgeColor: palette.badgeBlue,
          icon: CupertinoIcons.calendar_today,
          title: l10n.onboardingFeatureCalendarTitle,
          description: l10n.onboardingFeatureCalendarBody,
        ),
        const SizedBox(height: AppSpacing.md),
        _FeatureCard(
          badgeColor: palette.badgeAmber,
          icon: CupertinoIcons.bell_fill,
          title: l10n.onboardingFeatureRemindersTitle,
          description: l10n.onboardingFeatureRemindersBody,
        ),
        const SizedBox(height: AppSpacing.md),
        _FeatureCard(
          badgeColor: palette.badgePurple,
          icon: CupertinoIcons.person_3_fill,
          title: l10n.onboardingFeatureGroupsTitle,
          description: l10n.onboardingFeatureGroupsBody,
        ),
        const SizedBox(height: AppSpacing.xxl),
        _PrimaryButton(label: l10n.onboardingContinue, onPressed: _nextStep),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: AppSizes.minTapTarget,
          child: TextButton(
            onPressed: _joinGroup,
            child: Text(
              l10n.onboardingJoinGroup,
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: palette.primary,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }

  Widget _buildCalendarStep(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final activeSource = _settings.activeSource;
    final sources = CalendarSource.values
        .where((s) => s.isAvailableOn(defaultTargetPlatform))
        .toList();

    String title(CalendarSource s) => switch (s) {
      CalendarSource.apple => l10n.onboardingCalendarApple,
      CalendarSource.google => l10n.onboardingCalendarGoogle,
      CalendarSource.microsoft => l10n.onboardingCalendarMicrosoft,
    };
    String subtitle(CalendarSource s) => switch (s) {
      CalendarSource.apple => l10n.onboardingCalendarAppleSubtitle,
      CalendarSource.google => l10n.onboardingCalendarGoogleSubtitle,
      CalendarSource.microsoft => l10n.onboardingCalendarMicrosoftSubtitle,
    };
    IconData icon(CalendarSource s) => switch (s) {
      CalendarSource.apple => CupertinoIcons.calendar,
      CalendarSource.google => CupertinoIcons.calendar_badge_plus,
      CalendarSource.microsoft => CupertinoIcons.mail,
    };

    return ListView(
      padding: _stepPadding,
      children: <Widget>[
        _stepHeader(
          context,
          l10n.onboardingCalendarTitle,
          l10n.onboardingCalendarSummary,
        ),
        for (final source in sources) ...[
          _CalendarOptionCard(
            title: title(source),
            subtitle: subtitle(source),
            icon: icon(source),
            badgeColor: _providerBrandColors[source]!,
            isSelected: activeSource == source,
            onTap: () => _settingsNotifier.setActiveSource(source),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (_showDebug)
          Center(
            child: TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: palette.mutedForeground,
                minimumSize: const Size(0, AppSizes.minTapTarget),
              ),
              onPressed: () => PermissionRecoverySheet.show(context),
              icon: const Icon(CupertinoIcons.shield_lefthalf_fill),
              label: Text(l10n.onboardingPreviewRecovery),
            ),
          ),
        const SizedBox(height: AppSpacing.xxl),
        _PrimaryButton(label: l10n.onboardingContinue, onPressed: _nextStep),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }

  Widget _buildPermissionsStep(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final notifier = ref.read(permissionStatusNotifierProvider.notifier);

    return ListView(
      padding: _stepPadding,
      children: <Widget>[
        _stepHeader(
          context,
          l10n.onboardingPermissionsTitle,
          l10n.onboardingPermissionsSummary,
        ),

        // Note card
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: palette.primarySoft,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: palette.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ExcludeSemantics(
                child: Icon(
                  CupertinoIcons.lock_shield_fill,
                  size: _noteIconSize,
                  color: palette.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.onboardingPermissionsNoteTitle,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: palette.primarySoftForeground,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      l10n.onboardingPermissionsNoteBody,
                      style: textTheme.bodySmall?.copyWith(
                        color: palette.primarySoftForeground,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Permission switches
        Container(
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: palette.border),
          ),
          child: Column(
            children: <Widget>[
              _PermissionRow(
                badgeColor: palette.badgeGreen,
                icon: CupertinoIcons.location_fill,
                title: l10n.onboardingLocationTitle,
                subtitle: l10n.onboardingLocationSubtitle,
                value: _permissions?.location.isGranted ?? false,
                onChanged: (wanted) =>
                    _onPermissionSwitch(wanted, notifier.requestLocation),
              ),
              Divider(
                height: AppStroke.hairline,
                thickness: AppStroke.hairline,
                indent: AppSpacing.lg + _rowBadgeSize + AppSpacing.md,
                color: palette.border,
              ),
              _PermissionRow(
                badgeColor: palette.badgeAmber,
                icon: CupertinoIcons.bell_fill,
                title: l10n.onboardingAlertsTitle,
                subtitle: l10n.onboardingAlertsSubtitle,
                value: _permissions?.notifications.isGranted ?? false,
                onChanged: (wanted) =>
                    _onPermissionSwitch(wanted, notifier.requestNotifications),
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.xxl),
        _PrimaryButton(label: l10n.onboardingContinue, onPressed: _nextStep),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }

  Widget _buildMapsModeStep(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final mapsOptions = MapsAppPreference.availableOn(defaultTargetPlatform);

    Widget segment(String label) => Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      child: Text(
        label,
        style: textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: palette.foreground,
        ),
      ),
    );

    Widget segmentedCard(Widget control) => Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: palette.border),
      ),
      child: SizedBox(width: double.infinity, child: control),
    );

    return ListView(
      padding: _stepPadding,
      children: <Widget>[
        _stepHeader(
          context,
          l10n.onboardingMapsTitle,
          l10n.onboardingMapsSummary,
        ),

        // Maps app (only when there is a choice, Q1)
        if (mapsOptions.length > 1) ...[
          _SectionHeader(l10n.onboardingSectionMapsApp),
          segmentedCard(
            CupertinoSlidingSegmentedControl<MapsAppPreference>(
              groupValue: _settings.mapsApp,
              backgroundColor: palette.background,
              thumbColor: palette.surface,
              children: <MapsAppPreference, Widget>{
                for (final app in mapsOptions)
                  app: segment(l10n.mapsAppLabel(app)),
              },
              onValueChanged: (app) {
                if (app != null) _settingsNotifier.setMapsApp(app);
              },
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],

        // Default travel mode (one order everywhere: TravelMode.values)
        _SectionHeader(l10n.onboardingSectionTravelMode),
        segmentedCard(
          CupertinoSlidingSegmentedControl<TravelMode>(
            groupValue: _settings.defaultTravelMode,
            backgroundColor: palette.background,
            thumbColor: palette.surface,
            children: <TravelMode, Widget>{
              for (final mode in TravelMode.values)
                mode: segment(l10n.travelModeLabel(mode)),
            },
            onValueChanged: (mode) {
              if (mode != null) _settingsNotifier.setDefaultTravelMode(mode);
            },
          ),
        ),
        const SizedBox(height: AppSpacing.xl),

        // Assisted care
        _SectionHeader(l10n.onboardingSectionAssistedCare),
        Container(
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: palette.border),
          ),
          child: _PermissionRow(
            badgeColor: palette.badgePink,
            icon: CupertinoIcons.heart_fill,
            title: l10n.onboardingAssistedCareTitle,
            subtitle: l10n.onboardingAssistedCareSubtitle,
            value: _settings.assistedCareEnabled,
            onChanged: _settingsNotifier.setAssistedCareEnabled,
          ),
        ),
        const SizedBox(height: AppSpacing.xxxl),

        _PrimaryButton(
          label: l10n.onboardingFinish,
          onPressed: _settingsNotifier.completeOnboarding,
        ),
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: palette.primaryFill,
          foregroundColor: palette.primaryForeground,
          minimumSize: const Size.fromHeight(AppSizes.minTapTarget),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          elevation: 0,
        ),
        child: Text(label, style: Theme.of(context).textTheme.titleMedium),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpacing.xs,
        bottom: AppSpacing.sm,
      ),
      child: Text(
        text.toUpperCase(),
        style: AppTextStyles.tabular(
          Theme.of(context).textTheme.labelSmall!
              .copyWith(color: context.palette.mutedForeground),
        ),
      ),
    );
  }
}

/// A 32 px badge, a title with a subtitle, and a switch (merged into one
/// accessibility node).
class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.badgeColor,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final Color badgeColor;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: MergeSemantics(
          child: Row(
            children: <Widget>[
              Container(
                width: _rowBadgeSize,
                height: _rowBadgeSize,
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Center(
                  child: ExcludeSemantics(
                    child: Icon(
                      icon,
                      size: _rowIconSize,
                      color: palette.onAccent,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: palette.foreground,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: palette.mutedForeground,
                      ),
                    ),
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

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.badgeColor,
    required this.icon,
    required this.title,
    required this.description,
  });

  final Color badgeColor;
  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: palette.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: _featureBadgeSize,
              height: _featureBadgeSize,
              decoration: BoxDecoration(
                color: badgeColor,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Center(
                child: ExcludeSemantics(
                  child: Icon(
                    icon,
                    size: _featureIconSize,
                    color: palette.onAccent,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: palette.foreground,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    description,
                    style: textTheme.bodySmall?.copyWith(
                      color: palette.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CalendarOptionCard extends StatelessWidget {
  const _CalendarOptionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.badgeColor,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color badgeColor;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: AnimatedContainer(
            duration: AppMotion.fast,
            constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(
                color: isSelected ? palette.primary : palette.border,
                width: isSelected ? AppStroke.selected : AppStroke.hairline,
              ),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: _featureBadgeSize,
                  height: _featureBadgeSize,
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Center(
                    child: ExcludeSemantics(
                      child: Icon(
                        icon,
                        size: _featureIconSize,
                        color: palette.onAccent,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: palette.foreground,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        subtitle,
                        style: textTheme.bodySmall?.copyWith(
                          color: palette.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
                ExcludeSemantics(
                  child: Icon(
                    isSelected
                        ? CupertinoIcons.checkmark_circle_fill
                        : CupertinoIcons.circle,
                    size: _checkSize,
                    color: isSelected
                        ? palette.primary
                        : palette.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

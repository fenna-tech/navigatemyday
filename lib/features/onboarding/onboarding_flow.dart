import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/settings/providers/permission_status_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';

/// 4-step onboarding introduction and initial setup wizard (S0).
class OnboardingFlow extends ConsumerStatefulWidget {
  const OnboardingFlow({super.key, this.onJoinGroup});

  final VoidCallback? onJoinGroup;

  @override
  ConsumerState<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends ConsumerState<OnboardingFlow> {
  int _currentStep = 0;

  // Read in `build` (`ref.watch` is only allowed there) for the step builders.
  late AppSettings _settings;
  PermissionStatuses? _permissions;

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
    if (_currentStep < 3) {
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

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    _settings = ref.watch(settingsNotifierProvider);
    _permissions = ref.watch(permissionStatusNotifierProvider).valueOrNull;

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // Top Navigation & Step Indicator
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: _currentStep > 0
                        ? IconButton(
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
                        'Step ${_currentStep + 1} of 4',
                        style: AppTextStyles.tabular(
                          TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.3,
                            color: palette.mutedForeground,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
            ),

            // Top step progress pills
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: List.generate(4, (index) {
                  final isActive = index <= _currentStep;
                  return Expanded(
                    child: Container(
                      height: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 2.5),
                      decoration: BoxDecoration(
                        color: isActive ? palette.primary : palette.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 8),

            // Step Content
            Expanded(
              child: Builder(
                builder: (context) {
                  return switch (_currentStep) {
                    0 => _buildWelcomeStep(context),
                    1 => _buildCalendarStep(context),
                    2 => _buildPermissionsStep(context),
                    _ => _buildMapsModeStep(context),
                  };
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeStep(BuildContext context) {
    final palette = context.palette;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      children: <Widget>[
        const SizedBox(height: 8),
        Center(
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: palette.primarySoft,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: palette.primary.withValues(alpha: 0.2)),
            ),
            child: Center(
              child: Icon(
                CupertinoIcons.compass_fill,
                size: 34,
                color: palette.primary,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Know when to leave',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
            color: palette.foreground,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          'Your proactive daily itinerary companion. Sync events, calculate smart departure times, and arrive on time.',
          style: TextStyle(
            fontSize: 14,
            color: palette.mutedForeground,
            height: 1.4,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        _FeatureCard(
          badgeColor: const Color(0xFF2563EB),
          icon: CupertinoIcons.calendar_today,
          title: 'Apple, Google, or Outlook',
          description: 'Seamlessly connects to your calendar provider with automatic event synchronization.',
        ),
        const SizedBox(height: 12),
        _FeatureCard(
          badgeColor: const Color(0xFFF59E0B),
          icon: CupertinoIcons.bell_fill,
          title: 'Smart leave-by reminders',
          description: 'Live travel times & proactive departure notifications so you never run late.',
        ),
        const SizedBox(height: 12),
        _FeatureCard(
          badgeColor: const Color(0xFF8B5CF6),
          icon: CupertinoIcons.person_3_fill,
          title: 'Shared groups & Assisted Care',
          description: 'Coordinate itineraries with family, friends, or caregivers in real time.',
        ),
        const SizedBox(height: 24),

        // Bottom CTAs
        SizedBox(
          height: 50,
          child: FilledButton(
            onPressed: _nextStep,
            style: FilledButton.styleFrom(
              backgroundColor: palette.primaryFill,
              foregroundColor: palette.primaryForeground,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
            child: const Text(
              'Continue',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 44,
          child: TextButton(
            onPressed: () {
              if (widget.onJoinGroup != null) {
                widget.onJoinGroup!();
              } else {
                _settingsNotifier.completeOnboarding();
              }
            },
            child: Text(
              'Join a shared group',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: palette.primary,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildCalendarStep(BuildContext context) {
    final palette = context.palette;
    final activeSource = _settings.activeSource;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      children: <Widget>[
        const SizedBox(height: 8),
        Text(
          'Connect Your Calendar',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: palette.foreground,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Select your active calendar provider to sync upcoming stops and calculate departure times.',
          style: TextStyle(
            fontSize: 14,
            color: palette.mutedForeground,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 20),

        _CalendarOptionCard(
          title: 'Apple Calendar',
          subtitle: 'iCloud & iOS system calendars',
          icon: CupertinoIcons.calendar,
          badgeColor: const Color(0xFFEF4444),
          isSelected: activeSource == CalendarSource.apple,
          onTap: () => _settingsNotifier.setActiveSource(CalendarSource.apple),
        ),
        const SizedBox(height: 12),
        _CalendarOptionCard(
          title: 'Google Calendar',
          subtitle: 'Google Workspace & personal accounts',
          icon: CupertinoIcons.calendar_badge_plus,
          badgeColor: const Color(0xFF2563EB),
          isSelected: activeSource == CalendarSource.google,
          onTap: () => _settingsNotifier.setActiveSource(CalendarSource.google),
        ),
        const SizedBox(height: 12),
        _CalendarOptionCard(
          title: 'Microsoft Outlook',
          subtitle: 'Exchange & Office 365 work accounts',
          icon: CupertinoIcons.mail,
          badgeColor: const Color(0xFF0078D4),
          isSelected: activeSource == CalendarSource.microsoft,
          onTap: () =>
              _settingsNotifier.setActiveSource(CalendarSource.microsoft),
        ),
        const SizedBox(height: 16),

        Center(
          child: SizedBox(
            height: 44,
            child: CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              onPressed: () {
                PermissionRecoverySheet.show(context);
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    CupertinoIcons.shield_lefthalf_fill,
                    size: 16,
                    color: palette.mutedForeground,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Preview .writeOnly recovery',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: palette.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(height: 24),
        SizedBox(
          height: 50,
          child: FilledButton(
            onPressed: _nextStep,
            style: FilledButton.styleFrom(
              backgroundColor: palette.primaryFill,
              foregroundColor: palette.primaryForeground,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
            child: const Text(
              'Continue',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildPermissionsStep(BuildContext context) {
    final palette = context.palette;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      children: <Widget>[
        const SizedBox(height: 8),
        Text(
          'Location & Leave-By Alerts',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: palette.foreground,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'NavigateMyDay needs location and notifications to give you proactive departure countdowns.',
          style: TextStyle(
            fontSize: 14,
            color: palette.mutedForeground,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 16),

        // Privacy Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: palette.primarySoft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.primary.withValues(alpha: 0.15)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                CupertinoIcons.lock_shield_fill,
                size: 22,
                color: palette.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Privacy-First Guarantee',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: palette.primarySoftForeground,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'NavigateMyDay calculates travel times locally on device and only alerts you when it is time to depart.',
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.primarySoftForeground,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Grouped Permissions
        Container(
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.border),
          ),
          child: Column(
            children: <Widget>[
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Center(
                          child: Icon(
                            CupertinoIcons.location_fill,
                            size: 18,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Allow Location',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: palette.foreground,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Computes driving & transit travel times',
                              style: TextStyle(
                                fontSize: 12,
                                color: palette.mutedForeground,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: 44,
                        child: CupertinoSwitch(
                          value: _permissions?.location.isGranted ?? false,
                          activeTrackColor: palette.primaryFill,
                          onChanged: (wanted) => _onPermissionSwitch(
                            wanted,
                            ref
                                .read(permissionStatusNotifierProvider.notifier)
                                .requestLocation,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Divider(
                height: 1,
                thickness: 1,
                indent: 58,
                color: palette.border,
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Center(
                          child: Icon(
                            CupertinoIcons.bell_fill,
                            size: 18,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Allow Leave-By Alerts',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: palette.foreground,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Reminds you 5-10 minutes before departure',
                              style: TextStyle(
                                fontSize: 12,
                                color: palette.mutedForeground,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: 44,
                        child: CupertinoSwitch(
                          value: _permissions?.notifications.isGranted ?? false,
                          activeTrackColor: palette.primaryFill,
                          onChanged: (wanted) => _onPermissionSwitch(
                            wanted,
                            ref
                                .read(permissionStatusNotifierProvider.notifier)
                                .requestNotifications,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),
        SizedBox(
          height: 50,
          child: FilledButton(
            onPressed: _nextStep,
            style: FilledButton.styleFrom(
              backgroundColor: palette.primaryFill,
              foregroundColor: palette.primaryForeground,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
            child: const Text(
              'Continue',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildMapsModeStep(BuildContext context) {
    final palette = context.palette;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      children: <Widget>[
        const SizedBox(height: 8),
        Text(
          'Maps & Mode',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: palette.foreground,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Configure your default navigation provider and travel modality.',
          style: TextStyle(
            fontSize: 14,
            color: palette.mutedForeground,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 20),

        // Maps selector
        Text(
          'PREFERRED MAPS APP',
          style: AppTextStyles.tabular(
            TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: palette.mutedForeground,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.border),
          ),
          child: SizedBox(
            width: double.infinity,
            child: CupertinoSlidingSegmentedControl<MapsAppPreference>(
              groupValue: _settings.mapsApp,
              backgroundColor: palette.border.withValues(alpha: 0.5),
              thumbColor: palette.surface,
              children: const <MapsAppPreference, Widget>{
                MapsAppPreference.appleMaps: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: Text(
                    'Apple Maps',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
                MapsAppPreference.googleMaps: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: Text(
                    'Google Maps',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              },
              onValueChanged: (app) {
                if (app != null) _settingsNotifier.setMapsApp(app);
              },
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Default Travel Mode
        Text(
          'DEFAULT TRAVEL MODE',
          style: AppTextStyles.tabular(
            TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: palette.mutedForeground,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.border),
          ),
          child: SizedBox(
            width: double.infinity,
            child: CupertinoSlidingSegmentedControl<TravelMode>(
              groupValue: _settings.defaultTravelMode,
              backgroundColor: palette.border.withValues(alpha: 0.5),
              thumbColor: palette.surface,
              children: const <TravelMode, Widget>{
                TravelMode.driving: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  child: Text(
                    'Driving',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
                TravelMode.transit: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  child: Text(
                    'Transit',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
                TravelMode.walking: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  child: Text(
                    'Walking',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
                TravelMode.cycling: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  child: Text(
                    'Cycling',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              },
              onValueChanged: (mode) {
                if (mode != null) _settingsNotifier.setDefaultTravelMode(mode);
              },
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Optional Assisted Care Mode
        Text(
          'ASSISTED CARE',
          style: AppTextStyles.tabular(
            TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: palette.mutedForeground,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.border),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEC4899),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Center(
                      child: Icon(
                        CupertinoIcons.heart_fill,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Assisted Care Mode',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: palette.foreground,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'High contrast & simplified view for family caregivers',
                          style: TextStyle(
                            fontSize: 12,
                            color: palette.mutedForeground,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 44,
                    child: CupertinoSwitch(
                      value: _settings.assistedCareEnabled,
                      activeTrackColor: palette.primaryFill,
                      onChanged: _settingsNotifier.setAssistedCareEnabled,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 28),

        // Finish setup primary CTA
        SizedBox(
          height: 50,
          child: FilledButton(
            onPressed: () {
              _settingsNotifier.completeOnboarding();
            },
            style: FilledButton.styleFrom(
              backgroundColor: palette.primaryFill,
              foregroundColor: palette.primaryForeground,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
            child: const Text(
              'Finish setup',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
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

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(child: Icon(icon, size: 20, color: badgeColor)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    color: palette.foreground,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 13,
                    color: palette.mutedForeground,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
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

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? palette.primary : palette.border,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(child: Icon(icon, size: 20, color: Colors.white)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: palette.foreground,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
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
                size: 22,
                color: isSelected ? palette.primary : palette.mutedForeground,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

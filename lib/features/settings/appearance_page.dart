import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:navigatemyday/core/theme/app_theme.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';

/// Appearance, theme, and visual customization page (S14).
class AppearancePage extends StatelessWidget {
  const AppearancePage({super.key, required this.controller});

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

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
          'Appearance',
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
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            children: <Widget>[
              // Theme Section
              _buildSectionHeader(context, 'THEME'),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: palette.border),
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: CupertinoSlidingSegmentedControl<AppThemePreference>(
                    groupValue: controller.themePreference,
                    backgroundColor: palette.border.withValues(alpha: 0.5),
                    thumbColor: palette.surface,
                    children: const <AppThemePreference, Widget>{
                      AppThemePreference.system: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                        child: Text(
                          'System',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      AppThemePreference.light: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                        child: Text(
                          'Light',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      AppThemePreference.dark: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                        child: Text(
                          'Dark',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    },
                    onValueChanged: (pref) {
                      if (pref != null) {
                        controller.setThemePreference(pref);
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Contrast & Density Section
              _buildSectionHeader(context, 'CONTRAST & DENSITY'),
              Container(
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: palette.border),
                ),
                child: Column(
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        children: <Widget>[
                          Text(
                            'Contrast',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: palette.foreground,
                            ),
                          ),
                          const Spacer(),
                          CupertinoSlidingSegmentedControl<
                            AppContrastPreference
                          >(
                            groupValue: controller.contrastPreference,
                            backgroundColor: palette.border.withValues(
                              alpha: 0.5,
                            ),
                            thumbColor: palette.surface,
                            children: const <AppContrastPreference, Widget>{
                              AppContrastPreference.standard: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                child: Text(
                                  'Standard',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              AppContrastPreference.high: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                child: Text(
                                  'High',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            },
                            onValueChanged: (val) {
                              if (val != null) {
                                controller.setContrastPreference(val);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    Divider(
                      height: 1,
                      thickness: 1,
                      indent: 14,
                      color: palette.border,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        children: <Widget>[
                          Text(
                            'Density',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: palette.foreground,
                            ),
                          ),
                          const Spacer(),
                          CupertinoSlidingSegmentedControl<
                            AppDensityPreference
                          >(
                            groupValue: controller.densityPreference,
                            backgroundColor: palette.border.withValues(
                              alpha: 0.5,
                            ),
                            thumbColor: palette.surface,
                            children: const <AppDensityPreference, Widget>{
                              AppDensityPreference.comfortable: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                child: Text(
                                  'Comfortable',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              AppDensityPreference.compact: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                child: Text(
                                  'Compact',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            },
                            onValueChanged: (val) {
                              if (val != null) {
                                controller.setDensityPreference(val);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Display Section
              _buildSectionHeader(context, 'DISPLAY'),
              Container(
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: palette.border),
                ),
                child: Column(
                  children: <Widget>[
                    _buildSwitchRow(
                      context,
                      title: '24-hour time',
                      subtitle: 'Display itinerary times in 24h format',
                      value: controller.use24HourTime,
                      onChanged: controller.setUse24HourTime,
                    ),
                    Divider(
                      height: 1,
                      thickness: 1,
                      indent: 14,
                      color: palette.border,
                    ),
                    _buildSwitchRow(
                      context,
                      title: 'Emphasize places',
                      subtitle: 'Highlight pinned places and favorite hubs',
                      value: controller.emphasizePlaces,
                      onChanged: controller.setEmphasizePlaces,
                    ),
                    Divider(
                      height: 1,
                      thickness: 1,
                      indent: 14,
                      color: palette.border,
                    ),
                    _buildSwitchRow(
                      context,
                      title: 'Show page bar',
                      subtitle: 'Display floating step scrubber during travel',
                      value: controller.showPageBar,
                      onChanged: controller.setShowPageBar,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // App Icon Section
              _buildSectionHeader(context, 'APP ICON'),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _AppIconCard(
                      option: AppIconOption.standard,
                      isSelected: controller.appIcon == AppIconOption.standard,
                      color: const Color(0xFF2563EB),
                      onTap: () =>
                          controller.setAppIcon(AppIconOption.standard),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _AppIconCard(
                      option: AppIconOption.monochrome,
                      isSelected:
                          controller.appIcon == AppIconOption.monochrome,
                      color: const Color(0xFF1E232D),
                      onTap: () =>
                          controller.setAppIcon(AppIconOption.monochrome),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _AppIconCard(
                      option: AppIconOption.founders,
                      isSelected: controller.appIcon == AppIconOption.founders,
                      color: const Color(0xFFD97706),
                      onTap: () =>
                          controller.setAppIcon(AppIconOption.founders),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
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

  Widget _buildSwitchRow(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final palette = context.palette;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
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

class _AppIconCard extends StatelessWidget {
  const _AppIconCard({
    required this.option,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  final AppIconOption option;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? palette.primary : palette.border,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            children: <Widget>[
              // Squircle vector icon preview
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(13),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: color.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(
                    CupertinoIcons.compass,
                    size: 28,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                option.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? palette.primary : palette.foreground,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Icon(
                isSelected
                    ? CupertinoIcons.checkmark_circle_fill
                    : CupertinoIcons.circle,
                size: 16,
                color: isSelected ? palette.primary : palette.mutedForeground,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:navigatemyday/core/theme/app_theme.dart';
import 'package:navigatemyday/features/settings/models/app_settings.dart';

/// Modal bottom sheet guiding the user through fixing calendar permission
/// on iOS or simulating recovery in preview mode (S15).
class PermissionRecoverySheet extends StatelessWidget {
  const PermissionRecoverySheet({
    super.key,
    required this.controller,
    this.titleOverride,
    this.descriptionOverride,
  });

  final SettingsController controller;
  final String? titleOverride;
  final String? descriptionOverride;

  /// Convenience helper to present the recovery sheet.
  static Future<void> show(
    BuildContext context, {
    required SettingsController controller,
    String? titleOverride,
    String? descriptionOverride,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => PermissionRecoverySheet(
        controller: controller,
        titleOverride: titleOverride,
        descriptionOverride: descriptionOverride,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final headline = titleOverride ?? 'Allow full calendar access';
    final description = descriptionOverride ??
        'NavigateMyDay requires full calendar access to inspect upcoming events, calculate travel times, and issue timely leave-by notifications.';

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(
          top: BorderSide(color: palette.border, width: 1),
          left: BorderSide(color: palette.border, width: 1),
          right: BorderSide(color: palette.border, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Sheet pull handle
              Center(
                child: Container(
                  width: 36,
                  height: 5,
                  decoration: BoxDecoration(
                    color: palette.border,
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Warning status card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: palette.warningSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: palette.warning, width: 1),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      CupertinoIcons.exclamationmark_triangle_fill,
                      color: palette.warning,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            headline,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                              color: palette.foreground,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            description,
                            style: TextStyle(
                              fontSize: 13,
                              color: palette.foreground.withValues(alpha: 0.85),
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 3-Step Guide Header
              Text(
                'HOW TO RESTORE ACCESS',
                style: AppTextStyles.tabular(
                  TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: palette.mutedForeground,
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Step cards
              _buildStepItem(
                context,
                stepNumber: '1',
                text: '1. Open iOS Settings',
                subtext: 'Navigate to the main Settings app on your iOS device.',
              ),
              const SizedBox(height: 8),
              _buildStepItem(
                context,
                stepNumber: '2',
                text: '2. Tap NavigateMyDay > Calendars',
                subtext: 'Find NavigateMyDay in the app list and open Calendars.',
              ),
              const SizedBox(height: 8),
              _buildStepItem(
                context,
                stepNumber: '3',
                text: '3. Select Full Access',
                subtext: 'Change permissions from None or Write Only to Full Access.',
              ),
              const SizedBox(height: 24),

              // Action buttons
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Opening iOS Settings...'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.primary,
                    foregroundColor: palette.primaryForeground,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Open iOS Settings',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 48,
                child: OutlinedButton(
                  onPressed: () {
                    controller.setPermissionState(
                      CalendarPermissionState.fullAccess,
                    );
                    Navigator.of(context).pop();
                  },
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: palette.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    foregroundColor: palette.primary,
                  ),
                  child: const Text(
                    'Grant Full Access (Preview)',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepItem(
    BuildContext context, {
    required String stepNumber,
    required String text,
    required String subtext,
  }) {
    final palette = context.palette;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: palette.primarySoft,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Center(
              child: Text(
                stepNumber,
                style: AppTextStyles.tabular(
                  TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: palette.primarySoftForeground,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: palette.foreground,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtext,
                  style: TextStyle(
                    fontSize: 12,
                    color: palette.mutedForeground,
                    height: 1.3,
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
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/core/config/app_flavor_provider.dart';
import 'package:navigatemyday/features/settings/providers/permission_status_provider.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_icons.dart';

// Component dimensions with no token.
const double _handleWidth = 36;
const double _handleHeight = 5;
const double _warningIconSize = 24;
const double _stepBadgeSize = 24;

/// What the recovery sheet helps the user re-allow.
enum PermissionRecoveryKind { calendar, notifications }

/// Modal bottom sheet guiding the user through fixing a denied or restricted
/// permission in the OS settings, with platform-specific steps (S15, S-R36).
///
/// "Grant Full Access (Preview)" is built only in dev and demo (S-R37).
class PermissionRecoverySheet extends ConsumerWidget {
  const PermissionRecoverySheet({
    super.key,
    this.titleOverride,
    this.descriptionOverride,
    this.kind = PermissionRecoveryKind.calendar,
  });

  final PermissionRecoveryKind kind;
  final String? titleOverride;
  final String? descriptionOverride;

  /// Convenience helper to present the recovery sheet.
  static Future<void> show(
    BuildContext context, {
    String? titleOverride,
    String? descriptionOverride,
    PermissionRecoveryKind kind = PermissionRecoveryKind.calendar,
  }) {
    return showModalBottomSheet<void>(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => PermissionRecoverySheet(
        titleOverride: titleOverride,
        descriptionOverride: descriptionOverride,
        kind: kind,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final isIos = defaultTargetPlatform == TargetPlatform.iOS;
    final showDebug = showDebugControlsFor(ref.watch(appFlavorProvider));
    final isNotifications = kind == PermissionRecoveryKind.notifications;
    final headline =
        titleOverride ??
        (isNotifications
            ? l10n.permissionRecoveryNotificationsTitle
            : l10n.permissionRecoveryTitle);
    final description =
        descriptionOverride ??
        (isNotifications
            ? l10n.permissionRecoveryNotificationsDescription
            : l10n.permissionRecoveryDescription);

    final steps = isIos
        ? <(String, String)>[
            (
              l10n.permissionRecoveryIosStep1Title,
              l10n.permissionRecoveryIosStep1Body,
            ),
            if (isNotifications) ...[
              (
                l10n.permissionRecoveryIosNotificationsStep2Title,
                l10n.permissionRecoveryIosNotificationsStep2Body,
              ),
              (
                l10n.permissionRecoveryIosNotificationsStep3Title,
                l10n.permissionRecoveryIosNotificationsStep3Body,
              ),
            ] else ...[
              (
                l10n.permissionRecoveryIosStep2Title,
                l10n.permissionRecoveryIosStep2Body,
              ),
              (
                l10n.permissionRecoveryIosStep3Title,
                l10n.permissionRecoveryIosStep3Body,
              ),
            ],
          ]
        : <(String, String)>[
            (
              l10n.permissionRecoveryAndroidStep1Title,
              l10n.permissionRecoveryAndroidStep1Body,
            ),
            (
              l10n.permissionRecoveryAndroidStep2Title,
              l10n.permissionRecoveryAndroidStep2Body,
            ),
            if (isNotifications)
              (
                l10n.permissionRecoveryAndroidNotificationsStep3Title,
                l10n.permissionRecoveryAndroidNotificationsStep3Body,
              )
            else
              (
                l10n.permissionRecoveryAndroidStep3Title,
                l10n.permissionRecoveryAndroidStep3Body,
              ),
          ];
    final openSettingsLabel = isIos
        ? l10n.permissionRecoveryIosOpenSettings
        : l10n.permissionRecoveryAndroidOpenSettings;

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
        border: Border(
          top: BorderSide(color: palette.border, width: AppStroke.hairline),
          left: BorderSide(color: palette.border, width: AppStroke.hairline),
          right: BorderSide(color: palette.border, width: AppStroke.hairline),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.xxl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Sheet pull handle
              Center(
                child: Container(
                  width: _handleWidth,
                  height: _handleHeight,
                  decoration: BoxDecoration(
                    color: palette.border,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Warning status card
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: palette.warningSoft,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(
                    color: palette.warning,
                    width: AppStroke.hairline,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      AppIcons.warning.fill,
                      color: palette.warning,
                      size: _warningIconSize,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            headline,
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: palette.foreground,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            description,
                            style: textTheme.bodySmall?.copyWith(
                              color: palette.foreground,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Steps header
              Text(
                l10n.permissionRecoveryHeader.toUpperCase(),
                style: AppTextStyles.tabular(
                  textTheme.labelSmall!.copyWith(
                    color: palette.mutedForeground,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Step cards
              for (var i = 0; i < steps.length; i++) ...[
                if (i > 0) const SizedBox(height: AppSpacing.sm),
                _StepItem(
                  stepNumber: '${i + 1}',
                  text: steps[i].$1,
                  subtext: steps[i].$2,
                ),
              ],
              const SizedBox(height: AppSpacing.xxl),

              // Action buttons
              FilledButton(
                onPressed: () => ref
                    .read(permissionStatusNotifierProvider.notifier)
                    .openAppSettings(),
                style: FilledButton.styleFrom(
                  backgroundColor: palette.primaryFill,
                  foregroundColor: palette.primaryForeground,
                  minimumSize: const Size.fromHeight(AppSizes.minTapTarget),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  elevation: 0,
                ),
                child: Text(openSettingsLabel, style: textTheme.titleMedium),
              ),
              if (showDebug) ...[
                const SizedBox(height: AppSpacing.md),
                OutlinedButton(
                  onPressed: () {
                    final permissions = ref.read(
                      permissionStatusNotifierProvider.notifier,
                    );
                    if (isNotifications) {
                      permissions.requestNotifications();
                    } else {
                      permissions.requestCalendar();
                    }
                    Navigator.of(context).pop();
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(AppSizes.minTapTarget),
                    side: BorderSide(color: palette.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    foregroundColor: palette.primary,
                  ),
                  child: Text(
                    l10n.permissionRecoveryGrantPreview,
                    style: textTheme.titleMedium,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StepItem extends StatelessWidget {
  const _StepItem({
    required this.stepNumber,
    required this.text,
    required this.subtext,
  });

  final String stepNumber;
  final String text;
  final String subtext;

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
        color: palette.background,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // The number is already part of [text]; keep it out of the
          // accessibility tree so it is not read twice.
          ExcludeSemantics(
            child: Container(
              width: _stepBadgeSize,
              height: _stepBadgeSize,
              decoration: BoxDecoration(
                color: palette.primarySoft,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Center(
                child: Text(
                  stepNumber,
                  style: AppTextStyles.tabular(
                    textTheme.labelMedium!.copyWith(
                      fontWeight: FontWeight.w700,
                      color: palette.primarySoftForeground,
                    ),
                  ),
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
                  text,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: palette.foreground,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  subtext,
                  style: textTheme.bodySmall?.copyWith(
                    color: palette.mutedForeground,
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

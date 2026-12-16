import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/core/config/app_flavor_provider.dart';
import 'package:navigatemyday/data/app_info/app_version.dart';
import 'package:navigatemyday/data/links/external_url_launcher.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/settings/widgets/permission_recovery_sheet.dart';
import 'package:navigatemyday/features/settings/widgets/settings_scaffold.dart';
import 'package:navigatemyday/features/settings/widgets/settings_section_label.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/support_mail.dart';
import 'package:navigatemyday/ui/ui.dart';

/// Settings > About & support (V-SET-15, V-SET-19, V-SET-22, A11Y-SET-10):
/// replay onboarding, contact support, privacy link, static version row, and
/// flavor-gated debug rows.
class AboutSettingsPage extends ConsumerWidget {
  const AboutSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final version = ref.watch(appVersionProvider).value;
    final showDebug = showDebugControlsFor(ref.watch(appFlavorProvider));

    return SettingsScaffold(
      title: l10n.settingsRowAbout,
      children: [
        SettingRow(
          icon: AppIcons.undo,
          badgeColor: palette.badgeSlate,
          title: l10n.settingsReplayOnboardingTitle,
          onTap: ref.read(settingsNotifierProvider.notifier).replayOnboarding,
        ),
        const SizedBox(height: AppSpacing.sm),
        SettingRow(
          icon: AppIcons.mail,
          badgeColor: palette.badgeGreen,
          title: l10n.settingsContactSupport,
          onTap: () => openSupportMail(
            context,
            ref,
            ExternalLinks.supportMail(
              subject: l10n.settingsSupportMailSubject,
              body: version == null
                  ? ''
                  : l10n.settingsSupportMailBody(
                      version.version,
                      version.buildNumber,
                    ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SettingRow(
          icon: AppIcons.lock,
          badgeColor: palette.badgeBlue,
          title: l10n.settingsPrivacy,
          onTap: () {
            ref
                .read(externalUrlLauncherProvider)
                .open(ExternalLinks.privacyPolicy);
          },
        ),
        if (version != null) ...[
          const SizedBox(height: AppSpacing.sm),
          _VersionRow(version: version),
        ],
        if (showDebug) ...[
          SettingsSectionLabel(l10n.settingsDebugSection),
          SettingRow(
            icon: AppIcons.privacy,
            badgeColor: palette.badgeAmber,
            title: l10n.settingsPermissionPreviewTitle,
            onTap: () {
              PermissionRecoverySheet.show(context);
            },
          ),
        ],
      ],
    );
  }
}

/// Static, non-button version row: one semantics node, no chevron, no tap.
class _VersionRow extends StatelessWidget {
  const _VersionRow({required this.version});

  final AppVersion version;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    return Semantics(
      label: l10n.settingsVersionSemantic(version.version, version.buildNumber),
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.rowSetting),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            heightFactor: 1,
            child: Text(
              l10n.settingsVersion(version.version, version.buildNumber),
              style: TextStyle(
                fontSize: AppFontSize.callout,
                color: palette.mutedForeground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';

/// v2 `chip/role` (Figma 145:6119). Non-interactive group role chip.
class RoleChip extends StatelessWidget {
  const RoleChip({super.key, required this.role});

  final GroupRole role;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final (icon, text) = switch (role) {
      GroupRole.owner => (AppIcons.owner, l10n.uiRoleOwner),
      GroupRole.editor => (AppIcons.editor, l10n.uiRoleEditor),
      GroupRole.viewer => (AppIcons.viewer, l10n.uiRoleViewer),
    };
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.primarySoft,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xxs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon.regular,
                size: AppSizes.iconSm,
                color: palette.primarySoftForeground,
              ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: AppFontSize.caption,
                    fontWeight: FontWeight.w600,
                    color: palette.primarySoftForeground,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

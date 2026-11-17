import 'package:flutter/material.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/ui/avatar_initial.dart';
import 'package:navigatemyday/ui/role_chip.dart';

/// One group on the hub (V-GR-1, V-GR-2, V-GR-21). A single button node reads
/// "name, role[, n members]"; the avatar and chevron are excluded
/// (A11Y-GR-1). The name wraps; the row grows with text.
class GroupRow extends StatelessWidget {
  const GroupRow({
    super.key,
    required this.group,
    this.memberCount,
    required this.onTap,
  });

  final SharedGroup group;

  /// Member count; shown to owners only, and only when known.
  final int? memberCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final count = group.role.isOwner ? memberCount : null;
    final countText = count == null ? null : l10n.groupsMemberCount(count);
    final roleText = switch (group.role) {
      GroupRole.owner => l10n.uiRoleOwner,
      GroupRole.editor => l10n.uiRoleEditor,
      GroupRole.viewer => l10n.uiRoleViewer,
    };
    final label = countText == null
        ? l10n.groupsRowSemantics(group.name, roleText)
        : l10n.groupsRowSemanticsWithMembers(group.name, roleText, countText);
    final radius = BorderRadius.circular(AppRadius.lg);

    return Semantics(
      container: true,
      button: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: AppPressable(
        onPressed: onTap,
        borderRadius: radius,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: radius,
            border: Border.all(
              color: palette.border,
              width: AppStroke.hairline,
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.rowSetting),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  AvatarInitial(
                    initial: group.name,
                    size: AppSizes.avatarLarge,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          group.name,
                          style: AppTextStyles.rowTitle(palette),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.xs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            RoleChip(role: group.role),
                            if (countText != null)
                              Text(
                                countText,
                                style: TextStyle(
                                  fontSize: AppFontSize.callout,
                                  color: palette.mutedForeground,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Icon(
                    AppIcons.chevronForward.regular,
                    size: AppSizes.iconMd,
                    color: palette.mutedForeground,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

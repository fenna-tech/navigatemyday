import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/ui.dart';

/// Assisted Care on the Settings root (V-SET-13, V-NAV-23, V-SET-17): the
/// master toggle, then its options in the same group.
///
/// The sub-rows, including "Show navigation pill", appear only while the
/// master toggle is on. Switching it on announces the new rows (A11Y-SET-11).
class AssistedCareSection extends ConsumerWidget {
  const AssistedCareSection({super.key});

  void _showAssistedGroupSheet(
    BuildContext context,
    WidgetRef ref,
    List<SharedGroup> groups,
  ) {
    final storedId = ref.read(settingsNotifierProvider).assistedGroupId;
    final selectedId = groups.any((g) => g.id == storedId) ? storedId : null;
    final l10n = AppLocalizations.of(context);

    void choose(BuildContext ctx, String? id) {
      ref.read(settingsNotifierProvider.notifier).setAssistedGroupId(id);
      Navigator.of(ctx).pop();
    }

    showCupertinoModalPopup<void>(
      context: context,
      useRootNavigator: true,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(l10n.settingsAssistedGroupSheetTitle),
        message: Text(l10n.settingsAssistedGroupSheetMessage),
        actions: <Widget>[
          _sheetOption(
            ctx,
            label: l10n.settingsAssistedGroupNone,
            isSelected: selectedId == null,
            onPressed: () => choose(ctx, null),
          ),
          for (final g in groups)
            _sheetOption(
              ctx,
              label: g.name,
              isSelected: g.id == selectedId,
              onPressed: () => choose(ctx, g.id),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(l10n.commonCancel),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final settings = ref.watch(settingsNotifierProvider);
    final notifier = ref.read(settingsNotifierProvider.notifier);
    final groups = ref.watch(groupsNotifierProvider.select((s) => s.groups));
    final sortedGroups = [...groups]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    SharedGroup? assistedGroup;
    for (final g in groups) {
      if (g.id == settings.assistedGroupId) assistedGroup = g;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsToggleRow(
          card: true,
          icon: AppIcons.assistedCare,
          badgeColor: palette.badgePink,
          title: l10n.settingsAssistedCareTitle,
          value: settings.assistedCareEnabled,
          onChanged: (value) {
            notifier.setAssistedCareEnabled(value);
            if (value) {
              // Name "Assisted group" only when that row is shown.
              A11yAnnouncer.announce(
                context,
                groups.isEmpty
                    ? l10n.settingsAssistedCareRowsAvailableNoGroupAnnouncement
                    : l10n.settingsAssistedCareRowsAvailableAnnouncement,
              );
            }
          },
        ),
        if (settings.assistedCareEnabled) ...[
          const SizedBox(height: AppSpacing.sm),
          SettingsToggleRow(
            card: true,
            icon: AppIcons.clock,
            badgeColor: palette.badgeGreen,
            title: l10n.settingsShowLaterTodayTitle,
            value: settings.showLaterToday,
            onChanged: notifier.setShowLaterToday,
          ),
          const SizedBox(height: AppSpacing.sm),
          SettingsToggleRow(
            card: true,
            icon: AppIcons.navigation,
            badgeColor: palette.badgeBlueLight,
            title: l10n.appearanceShowPageBarTitle,
            value: settings.showPageBar,
            onChanged: notifier.setShowPageBar,
          ),
          if (groups.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            SettingRow(
              icon: AppIcons.users,
              badgeColor: palette.badgeBlueLight,
              title: l10n.settingsAssistedGroupTitle,
              value: assistedGroup?.name ?? l10n.settingsAssistedGroupNone,
              onTap: () => _showAssistedGroupSheet(context, ref, sortedGroups),
            ),
          ],
        ],
      ],
    );
  }
}

Widget _sheetOption(
  BuildContext context, {
  required String label,
  required bool isSelected,
  required VoidCallback onPressed,
}) {
  return CupertinoActionSheetAction(
    onPressed: onPressed,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Flexible(
          child: Text(
            label,
            // The color comes from the action; the check marks the selection.
            style: AppTextStyles.buttonLabel,
          ),
        ),
        if (isSelected) ...[
          const SizedBox(width: AppSpacing.sm),
          Icon(AppIcons.check.regular, size: AppSizes.iconMd),
        ],
      ],
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/features/groups/group_failure_message.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/settings/widgets/settings_section_label.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/ui.dart';

/// Text scale at which the role chip and Remove move under the name.
const double _stackScale = 1.3;

/// The role as user-facing text (`uiRole*`), for semantics labels.
String groupRoleText(AppLocalizations l10n, GroupRole role) => switch (role) {
  GroupRole.owner => l10n.uiRoleOwner,
  GroupRole.editor => l10n.uiRoleEditor,
  GroupRole.viewer => l10n.uiRoleViewer,
};

/// Members card of the owner's group detail (V-GR-10, A11Y-GR-9): section
/// header, then avatar, name and role chip per member. Members load when the
/// card opens (one skeleton, Retry on failure). Every other member's row is a
/// visible tap target with a trailing "Remove" that opens the destructive
/// confirmation sheet (G-R33); no swipe, no long press.
class GroupMembersCard extends ConsumerStatefulWidget {
  const GroupMembersCard({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<GroupMembersCard> createState() => _GroupMembersCardState();
}

class _GroupMembersCardState extends ConsumerState<GroupMembersCard> {
  bool _failed = false;
  bool _removing = false;

  @override
  void initState() {
    super.initState();
    // Provider state may not change during initState.
    Future<void>.microtask(() {
      if (mounted) _load();
    });
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    final failure = await ref
        .read(groupsNotifierProvider.notifier)
        .loadMembers(widget.groupId);
    if (!mounted) return;
    setState(() => _failed = failure != null);
  }

  Future<void> _remove(GroupMember member) async {
    if (_removing) return;
    final l10n = AppLocalizations.of(context);
    final toast = ToastController.maybeOf(context);
    final notifier = ref.read(groupsNotifierProvider.notifier);
    final confirmed = await SheetWithActions.show(
      context,
      kind: SheetActionKind.destructive,
      title: l10n.groupsRemoveMemberTitle(member.displayName),
      body: l10n.groupsRemoveMemberBody,
      actionLabel: l10n.groupsRemoveMemberAction,
      cancelLabel: l10n.groupsCancel,
    );
    if (!confirmed || !mounted || _removing) return;
    _removing = true;
    final failure = await notifier.revokeMember(widget.groupId, member.id);
    _removing = false;
    if (failure != null) {
      toast?.show(
        kind: AppStatusKind.error,
        text: groupFailureMessage(l10n, failure),
      );
      return;
    }
    toast?.show(
      kind: AppStatusKind.success,
      text: l10n.groupsMemberRemoved(member.displayName),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final members = ref.watch(
      groupsNotifierProvider.select(
        (s) => s.members[widget.groupId] ?? const <GroupMember>[],
      ),
    );

    final Widget body;
    if (members.isEmpty && _failed) {
      body = Padding(
        key: const ValueKey<String>('groups-members-error'),
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.groupsMembersFailed,
              style: TextStyle(
                fontSize: AppFontSize.body,
                color: palette.error,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              kind: AppButtonKind.text,
              label: l10n.groupsRetry,
              onPressed: _load,
            ),
          ],
        ),
      );
    } else if (members.isEmpty) {
      body = Padding(
        key: const ValueKey<String>('groups-members-loading'),
        padding: const EdgeInsets.all(AppSpacing.md),
        child: AppSkeletonGroup(
          label: l10n.groupsLoadingMembers,
          child: const AppSkeleton(kind: AppSkeletonKind.row),
        ),
      );
    } else {
      body = Column(
        children: [
          for (var i = 0; i < members.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: AppSpacing.lg),
                child: SizedBox(
                  height: AppStroke.hairline,
                  width: double.infinity,
                  child: ColoredBox(color: palette.border),
                ),
              ),
            _MemberRow(
              member: members[i],
              onRemove: members[i].isMe ? null : () => _remove(members[i]),
            ),
          ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSectionLabel(l10n.groupsMembers),
        DecoratedBox(
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              color: palette.border,
              width: AppStroke.hairline,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: body,
          ),
        ),
      ],
    );
  }
}

/// One member row. [onRemove] is null for the current user's own row, which is
/// not interactive.
class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.member, required this.onRemove});

  final GroupMember member;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final stacked = MediaQuery.textScalerOf(context).scale(1) >= _stackScale;
    final name = member.isMe
        ? l10n.groupsMemberYou(member.displayName)
        : member.displayName;
    final removable = onRemove != null;

    final nameText = Text(name, style: AppTextStyles.rowTitle(palette));
    final removeText = Text(
      l10n.groupsRemoveMemberAction,
      style: TextStyle(
        fontSize: AppFontSize.callout,
        fontWeight: FontWeight.w600,
        color: palette.error,
      ),
    );

    final Widget textArea;
    if (stacked) {
      textArea = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          nameText,
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              RoleChip(role: member.role),
              if (removable) removeText,
            ],
          ),
        ],
      );
    } else {
      textArea = Row(
        children: [
          Expanded(child: nameText),
          const SizedBox(width: AppSpacing.sm),
          RoleChip(role: member.role),
          if (removable) ...[const SizedBox(width: AppSpacing.md), removeText],
        ],
      );
    }

    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            AvatarInitial(
              initial: member.displayName,
              size: AppSizes.avatarSmall,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: textArea),
          ],
        ),
      ),
    );

    return Semantics(
      container: true,
      button: removable,
      enabled: true,
      label: l10n.groupsMemberRowSemantics(
        name,
        groupRoleText(l10n, member.role),
      ),
      hint: removable ? l10n.groupsRemoveMemberHint : null,
      onTap: onRemove,
      excludeSemantics: true,
      child: removable
          ? AppPressable(
              onPressed: onRemove,
              scaleOnPress: false,
              ringInside: true,
              child: content,
            )
          : content,
    );
  }
}

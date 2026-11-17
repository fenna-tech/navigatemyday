import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/links/invite_share_service.dart';
import 'package:navigatemyday/data/links/join_link.dart';
import 'package:navigatemyday/features/groups/group_failure_message.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';
import 'package:navigatemyday/ui/app_toast.dart';
import 'package:navigatemyday/ui/invite_qr.dart';
import 'package:navigatemyday/ui/sheet_container.dart';
import 'package:navigatemyday/ui/sheet_with_actions.dart';

/// Shows the owner Invite sheet for [groupId] (V-GR-16). Does nothing when the
/// group is missing or the caller is not its owner.
Future<void> showGroupInviteSheet(
  BuildContext context, {
  required String groupId,
}) async {
  final container = ProviderScope.containerOf(context);
  final group = container
      .read(groupsNotifierProvider)
      .groups
      .where((g) => g.id == groupId)
      .firstOrNull;
  if (group == null || !group.role.isOwner) return;
  await showAppSheet<void>(
    context,
    builder: (_) => _GroupInviteSheet(groupId: groupId),
  );
}

class _GroupInviteSheet extends ConsumerStatefulWidget {
  const _GroupInviteSheet({required this.groupId});

  final String groupId;

  @override
  ConsumerState<_GroupInviteSheet> createState() => _GroupInviteSheetState();
}

class _GroupInviteSheetState extends ConsumerState<_GroupInviteSheet> {
  bool _rotating = false;
  bool _closing = false;

  Future<void> _rotate() async {
    final l10n = AppLocalizations.of(context);
    final toast = ToastController.of(context);
    final notifier = ref.read(groupsNotifierProvider.notifier);
    final confirmed = await SheetWithActions.show(
      context,
      kind: SheetActionKind.primary,
      title: l10n.groupsRotateCodeTitle,
      body: l10n.groupsRotateCodeBody,
      actionLabel: l10n.groupsRotateCodeAction,
      cancelLabel: l10n.groupsCancel,
    );
    if (!confirmed || !mounted) return;
    setState(() => _rotating = true);
    final failure = await notifier.rotateCode(widget.groupId);
    if (mounted) setState(() => _rotating = false);
    if (failure == null) {
      toast.show(kind: AppStatusKind.success, text: l10n.groupsCodeRotated);
    } else {
      toast.show(
        kind: AppStatusKind.error,
        text: groupFailureMessage(l10n, failure),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final group = ref.watch(
      groupsNotifierProvider.select(
        (s) => s.groups.where((g) => g.id == widget.groupId).firstOrNull,
      ),
    );
    if (group == null) {
      if (!_closing) {
        _closing = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && ModalRoute.of(context)?.isCurrent == true) {
            Navigator.of(context).pop();
          }
        });
      }
      return const SizedBox.shrink();
    }
    final title = l10n.groupsInviteTitle(group.name);
    return SheetContainer(
      semanticTitle: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: AppTextStyles.sheetTitle(context.palette),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          GroupInviteContent(group: group),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: l10n.groupsRotateCode,
            kind: AppButtonKind.text,
            loading: _rotating,
            leading: AppIcons.refresh,
            expand: true,
            onPressed: _rotating ? null : _rotate,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: l10n.groupsDone,
            expand: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

/// QR, join code, link, Share and Copy for [group] (V-GR-5, V-GR-16, V-GR-20,
/// V-GR-21). Rebuilds from [groupsNotifierProvider] so a rotated code shows
/// at once; [group] is the fallback when the group leaves the state.
class GroupInviteContent extends ConsumerStatefulWidget {
  const GroupInviteContent({super.key, required this.group});

  final SharedGroup group;

  @override
  ConsumerState<GroupInviteContent> createState() => _GroupInviteContentState();
}

class _GroupInviteContentState extends ConsumerState<GroupInviteContent> {
  final GlobalKey _shareKey = GlobalKey();
  bool _sharing = false;

  Future<void> _copy(String url) async {
    final l10n = AppLocalizations.of(context);
    final toast = ToastController.of(context);
    try {
      await Clipboard.setData(ClipboardData(text: url));
    } on Object {
      toast.show(kind: AppStatusKind.error, text: l10n.groupsFailureGeneric);
      return;
    }
    toast.show(kind: AppStatusKind.success, text: l10n.groupsInviteLinkCopied);
  }

  Future<void> _share(SharedGroup group, String url) async {
    if (_sharing) return;
    final l10n = AppLocalizations.of(context);
    final toast = ToastController.of(context);
    final service = ref.read(inviteShareServiceProvider);
    final box = _shareKey.currentContext?.findRenderObject();
    final origin = box is RenderBox && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    _sharing = true;
    try {
      await service.shareInvite(
        text: l10n.inviteShareText(group.name, url),
        subject: l10n.inviteShareSubject(group.name),
        origin: origin,
      );
    } catch (_) {
      toast.show(kind: AppStatusKind.error, text: l10n.inviteShareFailed);
    } finally {
      _sharing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final group =
        ref.watch(
          groupsNotifierProvider.select(
            (s) => s.groups.where((g) => g.id == widget.group.id).firstOrNull,
          ),
        ) ??
        widget.group;
    final url = JoinLinks.inviteUrl(group.joinCode).toString();
    final code = group.joinCode.toUpperCase();
    final codeLabel = l10n.groupsInviteCodeLabel;
    final spoken = '$codeLabel, ';
    final stacked = MediaQuery.textScalerOf(context).scale(1) >= 1.3;

    final share = AppButton(
      key: _shareKey,
      label: l10n.groupsShare,
      kind: AppButtonKind.secondary,
      leading: AppIcons.share,
      expand: true,
      onPressed: () => _share(group, url),
    );
    final copy = AppButton(
      label: l10n.groupsCopy,
      kind: AppButtonKind.secondary,
      leading: AppIcons.copy,
      expand: true,
      onPressed: () => _copy(url),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: InviteQr(
            data: url,
            semanticLabel: l10n.groupsInviteQrLabel(group.name),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Semantics(
          attributedLabel: AttributedString(
            '$spoken$code',
            attributes: [
              SpellOutStringAttribute(
                range: TextRange(
                  start: spoken.length,
                  end: spoken.length + code.length,
                ),
              ),
            ],
          ),
          excludeSemantics: true,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SelectableText(
              code,
              maxLines: 1,
              style: AppTextStyles.tabular(
                TextStyle(
                  fontSize: AppFontSize.display3,
                  fontWeight: FontWeight.w700,
                  letterSpacing: AppFontSize.display3 * 0.12,
                  color: palette.foreground,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          label: l10n.groupsInviteLinkLabel,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
            child: Center(
              child: SelectableText(
                url,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: AppFontSize.subhead,
                  color: palette.mutedForeground,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (stacked) ...[
          share,
          const SizedBox(height: AppSpacing.sm),
          copy,
        ] else
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.buttonHeight),
            child: Row(
              children: [
                Expanded(child: share),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: copy),
              ],
            ),
          ),
      ],
    );
  }
}

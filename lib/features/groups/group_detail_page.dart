import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:navigatemyday/app/app_router.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/links/external_url_launcher.dart';
import 'package:navigatemyday/features/groups/group_failure_message.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/groups/widgets/group_invite_sheet.dart';
import 'package:navigatemyday/features/groups/widgets/group_members_card.dart';
import 'package:navigatemyday/features/groups/widgets/group_shared_sections.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/support_mail.dart';
import 'package:navigatemyday/ui/ui.dart';

/// Group detail (V-GR-10..15, A11Y-GR-9, A11Y-GR-10).
///
/// The owner sees the Members card, Invite, shared places and events, and
/// "Delete group"; editors and viewers see their role, the shared sections and
/// "Leave group". Reads [groupsNotifierProvider]. When the group disappears
/// while the page is open (left on another device, deleted, revoked,
/// tombstone) the page goes back to the hub with a notice toast (G-R16,
/// G-R50). The user's own leave or delete closes the page itself and consumes
/// the removal notice, so no second notice shows.
class GroupDetailPage extends ConsumerStatefulWidget {
  const GroupDetailPage({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<GroupDetailPage> createState() => _GroupDetailPageState();
}

class _GroupDetailPageState extends ConsumerState<GroupDetailPage> {
  /// The page is already closing (auto-pop or own leave/delete).
  bool _closing = false;

  /// The user's own leave or delete is running: the group vanishing from the
  /// state is expected and handled by the action, not by the removal path.
  bool _ownAction = false;

  /// Own leave/delete request in flight (button shows its loading state).
  bool _busy = false;

  /// Name of the group while it existed, for the removal notice.
  String? _lastKnownName;

  /// Back to the hub: pops, or goes to it when there is nothing to pop to.
  void _popToHub() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.groups);
    }
  }

  /// The group disappeared while the page is open, or the id is unknown
  /// (V-GR-15): consume its notice, go to the hub and show the "Removed from"
  /// toast with its name. An unknown id has no name, so it goes without a toast.
  void _closeForRemoval() {
    if (_closing) return;
    _closing = true;
    final l10n = AppLocalizations.of(context);
    final toast = ToastController.maybeOf(context);
    final router = GoRouter.of(context);
    // Deferred: this can run during build or inside a provider notification.
    Future<void>.microtask(() {
      if (!mounted) return;
      final name =
          ref
              .read(groupsNotifierProvider.notifier)
              .consumeRemovedNotice(widget.groupId) ??
          _lastKnownName;
      // A sheet (remove member, invite) may still be open above this page.
      goDismissingOverlays(router, AppRoutes.groups);
      if (name != null) {
        toast?.show(
          kind: AppStatusKind.info,
          text: l10n.groupsRemovedFrom(name),
        );
      }
    });
  }

  /// Confirm, run [run] (leave or delete), then pop to the hub with [doneText]
  /// (V-GR-12, V-GR-13). A failure shows the error toast and stays.
  Future<void> _removeOwn({
    required String title,
    required String body,
    required String actionLabel,
    required Future<AppFailure?> Function(GroupsNotifier notifier) run,
    required String doneText,
  }) async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final toast = ToastController.maybeOf(context);
    final notifier = ref.read(groupsNotifierProvider.notifier);
    final confirmed = await SheetWithActions.show(
      context,
      kind: SheetActionKind.destructive,
      title: title,
      body: body,
      actionLabel: actionLabel,
      cancelLabel: l10n.groupsCancel,
    );
    if (!confirmed || !mounted || _busy || _closing) return;
    setState(() => _busy = true);
    _ownAction = true;
    final failure = await run(notifier);
    if (failure != null) {
      _ownAction = false;
      if (mounted) setState(() => _busy = false);
      toast?.show(
        kind: AppStatusKind.error,
        text: groupFailureMessage(l10n, failure),
      );
      return;
    }
    // The group is gone: neither this page nor the hub shows "Removed from".
    notifier.consumeRemovedNotice(widget.groupId);
    _closing = true;
    if (mounted) _popToHub();
    toast?.show(kind: AppStatusKind.info, text: doneText);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final group = ref.watch(
      groupsNotifierProvider.select(
        (s) => s.groups.where((g) => g.id == widget.groupId).firstOrNull,
      ),
    );

    ref.listen<bool>(
      groupsNotifierProvider.select(
        (s) => s.groups.any((g) => g.id == widget.groupId),
      ),
      (previous, exists) {
        if (previous == true && !exists && !_ownAction) _closeForRemoval();
      },
    );

    if (group != null) {
      _lastKnownName = group.name;
    } else if (!_ownAction) {
      // Unknown id (stale link) or already gone.
      _closeForRemoval();
    }

    if (group == null) {
      return Scaffold(backgroundColor: palette.background);
    }

    final isOwner = group.role.isOwner;
    final roleText = groupRoleText(l10n, group.role);

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: LargeTitleBar(title: group.name, onBack: _popToHub),
            ),
            SliverPadding(
              padding: const EdgeInsetsDirectional.only(
                start: AppSpacing.lg,
                end: AppSpacing.lg,
                bottom: AppSpacing.xxl,
              ),
              sliver: SliverList.list(
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Semantics(
                      label: l10n.groupsYourRole(roleText),
                      excludeSemantics: true,
                      child: RoleChip(role: group.role),
                    ),
                  ),
                  if (isOwner) ...[
                    GroupMembersCard(groupId: group.id),
                    const SizedBox(height: AppSpacing.md),
                    AppButton(
                      kind: AppButtonKind.secondary,
                      expand: true,
                      label: l10n.groupsInvite,
                      onPressed: () =>
                          showGroupInviteSheet(context, groupId: group.id),
                    ),
                  ],
                  GroupSharedSections(groupId: group.id),
                  const SizedBox(height: AppSpacing.xxl),
                  // Group content is user-generated: every role can report
                  // it (V-GR-22). The mail carries the group ID, no content.
                  AppButton(
                    kind: AppButtonKind.secondary,
                    expand: true,
                    leading: AppIcons.flag,
                    label: l10n.groupsReportProblem,
                    onPressed: () => openSupportMail(
                      context,
                      ref,
                      ExternalLinks.supportMail(
                        subject: l10n.groupsReportMailSubject,
                        body: l10n.groupsReportMailBody(group.id),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (isOwner)
                    AppButton(
                      kind: AppButtonKind.destructive,
                      expand: true,
                      loading: _busy,
                      label: l10n.groupsDeleteGroup,
                      onPressed: () => _removeOwn(
                        title: l10n.groupsDeleteTitle,
                        body: l10n.groupsDeleteBody,
                        actionLabel: l10n.groupsDeleteAction,
                        run: (n) => n.deleteGroup(group.id),
                        doneText: l10n.groupsDeletedToast,
                      ),
                    )
                  else
                    AppButton(
                      kind: AppButtonKind.destructive,
                      expand: true,
                      loading: _busy,
                      label: l10n.groupsLeaveGroup,
                      onPressed: () => _removeOwn(
                        title: l10n.groupsLeaveTitle(group.name),
                        body: l10n.groupsLeaveBody,
                        actionLabel: l10n.groupsLeaveAction,
                        run: (n) => n.leaveGroup(group.id),
                        doneText: l10n.groupsLeftToast,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

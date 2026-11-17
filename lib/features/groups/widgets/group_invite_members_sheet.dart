import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:navigatemyday/data/links/invite_share_service.dart';
import 'package:navigatemyday/data/links/join_link.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/features/groups/group_failure_message.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/theme/app_icons.dart';

/// Modal bottom sheet for group invites, code rotation, and member roster management.
///
/// Reads [groupsNotifierProvider]; [group] is the fallback while the group is
/// not in the state (for example just after it was removed).
class GroupInviteMembersSheet extends ConsumerStatefulWidget {
  const GroupInviteMembersSheet({super.key, required this.group});

  final SharedGroup group;

  /// Convenience helper to present this sheet with iOS-style rounded top corners.
  static Future<void> show(BuildContext context, {required SharedGroup group}) {
    return showModalBottomSheet<void>(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => GroupInviteMembersSheet(group: group),
    );
  }

  @override
  ConsumerState<GroupInviteMembersSheet> createState() =>
      _GroupInviteMembersSheetState();
}

class _GroupInviteMembersSheetState
    extends ConsumerState<GroupInviteMembersSheet> {
  int _selectedSegment = 0;
  bool _isActionInProgress = false;
  bool _isSharing = false;
  final GlobalKey _shareButtonKey = GlobalKey();

  /// True while the member list loads; [_membersFailure] is the last failure.
  bool _loadingMembers = false;
  AppFailure? _membersFailure;

  GroupsNotifier get _notifier => ref.read(groupsNotifierProvider.notifier);

  SharedGroup get _currentGroup {
    return ref
            .read(groupsNotifierProvider)
            .groups
            .where((g) => g.id == widget.group.id)
            .firstOrNull ??
        widget.group;
  }

  @override
  void initState() {
    super.initState();
    // Provider state may not change during initState.
    Future<void>.microtask(() {
      if (mounted) _loadMembers();
    });
  }

  /// Loads the member list when the sheet opens (G-R31).
  Future<void> _loadMembers() async {
    setState(() {
      _loadingMembers = true;
      _membersFailure = null;
    });
    final failure = await _notifier.loadMembers(widget.group.id);
    if (!mounted) return;
    setState(() {
      _loadingMembers = false;
      _membersFailure = failure;
    });
  }

  void _showFailure(AppFailure failure) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          groupFailureMessage(AppLocalizations.of(context), failure),
        ),
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );
  }

  Future<void> _rotateJoinCode() async {
    setState(() => _isActionInProgress = true);
    final failure = await _notifier.rotateCode(_currentGroup.id);
    if (!mounted) return;
    setState(() => _isActionInProgress = false);
    if (failure != null) {
      _showFailure(failure);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Join code rotated'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  String get _inviteUrl =>
      JoinLinks.inviteUrl(_currentGroup.joinCode).toString();

  Future<void> _copyInviteLink() async {
    await Clipboard.setData(ClipboardData(text: _inviteUrl));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invite link copied to clipboard'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _shareInvite() async {
    if (_isSharing) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final group = _currentGroup;
    final url = _inviteUrl;
    final box = _shareButtonKey.currentContext?.findRenderObject();
    final origin = box is RenderBox && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    _isSharing = true;
    try {
      await ref
          .read(inviteShareServiceProvider)
          .shareInvite(
            text: l10n.inviteShareText(group.name, url),
            subject: l10n.inviteShareSubject(group.name),
            origin: origin,
          );
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.inviteShareFailed)));
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  Future<void> _confirmRevoke(GroupMember member) async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Revoke member'),
        content: Text(
          'Are you sure you want to remove ${member.displayName} from ${_currentGroup.name}?',
        ),
        actions: <Widget>[
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Revoke'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _isActionInProgress = true);
      final failure = await _notifier.revokeMember(_currentGroup.id, member.id);
      if (!mounted) return;
      setState(() => _isActionInProgress = false);
      if (failure != null) {
        _showFailure(failure);
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${member.displayName} removed'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _confirmDeleteGroup() async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Delete group'),
        content: Text(
          'Are you sure you want to delete ${_currentGroup.name}? This will remove all group events and places for everyone.',
        ),
        actions: <Widget>[
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _isActionInProgress = true);
      final failure = await _notifier.deleteGroup(_currentGroup.id);
      if (!mounted) return;
      setState(() => _isActionInProgress = false);
      if (failure != null) {
        _showFailure(failure);
        return;
      }
      Navigator.of(context).pop(); // dismiss sheet
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    final state = ref.watch(groupsNotifierProvider);
    final currentGroup =
        state.groups.where((g) => g.id == widget.group.id).firstOrNull ??
        widget.group;

    return Builder(
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const SizedBox(height: 10),
                // Drag handle
                Container(
                  width: 36,
                  height: 5,
                  decoration: BoxDecoration(
                    color: palette.border,
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
                const SizedBox(height: 12),
                // Header row
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          currentGroup.name,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            color: palette.foreground,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Semantics(
                        label: 'Close',
                        button: true,
                        excludeSemantics: true,
                        onTap: () => Navigator.of(context).pop(),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          child: CupertinoButton(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size.square(48),
                            onPressed: () => Navigator.of(context).pop(),
                            child: Icon(
                              AppIcons.clear.regular,
                              size: 24,
                              color: palette.mutedForeground,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // Segmented control
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: CupertinoSlidingSegmentedControl<int>(
                      groupValue: _selectedSegment,
                      children: <int, Widget>{
                        0: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: 48),
                          child: Center(
                            child: Text(
                              'Invite',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        1: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: 48),
                          child: Center(
                            child: Text(
                              'Members',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      },
                      onValueChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedSegment = val);
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Tab content
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: _selectedSegment == 0
                        ? _buildInviteTab(context, currentGroup)
                        : _buildMembersTab(context, currentGroup),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInviteTab(BuildContext context, SharedGroup group) {
    final palette = context.palette;
    final isOwner = group.role.isOwner;
    final l10n = AppLocalizations.of(context);
    final url = _inviteUrl;
    // The QR is always dark on light, in both themes, so every camera reads it.
    final qrInk = AppPalette.light;

    return Column(
      children: <Widget>[
        // QR Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          decoration: BoxDecoration(
            color: palette.background,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: palette.border),
          ),
          child: Column(
            children: <Widget>[
              // QR visual box
              Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  color: qrInk.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: palette.border),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: Semantics(
                    label: l10n.inviteQrSemantics(group.name),
                    image: true,
                    excludeSemantics: true,
                    child: QrImageView(
                      data: url,
                      version: QrVersions.auto,
                      size: 116,
                      gapless: true,
                      eyeStyle: QrEyeStyle(
                        eyeShape: QrEyeShape.square,
                        color: qrInk.foreground,
                      ),
                      dataModuleStyle: QrDataModuleStyle(
                        dataModuleShape: QrDataModuleShape.square,
                        color: qrInk.foreground,
                      ),
                      backgroundColor: qrInk.surface,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              // Deep link
              Text(
                url,
                style: AppTextStyles.tabular(
                  TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: palette.mutedForeground,
                  ),
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 16),
              // Monospace Join Code container
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: palette.primary, width: 1.5),
                ),
                child: Text(
                  group.joinCode,
                  style: AppTextStyles.tabular(
                    TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 4,
                      color: palette.primary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Action buttons
        Row(
          children: <Widget>[
            Expanded(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  minimumSize: const Size(0, 48),
                  color: palette.primaryFill,
                  borderRadius: BorderRadius.circular(12),
                  onPressed: _copyInviteLink,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Icon(
                        AppIcons.copy.regular,
                        size: 18,
                        color: palette.primaryForeground,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Copy link',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: palette.primaryForeground,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: palette.border),
                  borderRadius: BorderRadius.circular(12),
                  color: palette.surface,
                ),
                child: CupertinoButton(
                  key: _shareButtonKey,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  minimumSize: const Size(0, 48),
                  onPressed: _shareInvite,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        AppIcons.share.regular,
                        size: 18,
                        color: palette.foreground,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Share',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: palette.foreground,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (isOwner) ...<Widget>[
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: SizedBox(
              width: double.infinity,
              child: CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                minimumSize: const Size(0, 48),
                onPressed: _isActionInProgress ? null : _rotateJoinCode,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(
                      AppIcons.refresh.regular,
                      size: 16,
                      color: palette.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Rotate join code',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: palette.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMembersTab(BuildContext context, SharedGroup group) {
    final palette = context.palette;
    final members = ref.watch(
      groupsNotifierProvider.select(
        (s) => s.members[group.id] ?? const <GroupMember>[],
      ),
    );
    final memberCount = _notifier.memberCount(group);
    final isOwner = group.role.isOwner;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (isOwner && memberCount != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              '$memberCount members',
              style: AppTextStyles.tabular(
                TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: palette.mutedForeground,
                ),
              ),
            ),
          ),
        if (_membersFailure != null)
          Padding(
            key: const ValueKey<String>('groups-members-error'),
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    groupFailureMessage(
                      AppLocalizations.of(context),
                      _membersFailure!,
                    ),
                    style: TextStyle(fontSize: 13, color: palette.error),
                  ),
                ),
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  minimumSize: const Size(48, 48),
                  onPressed: _loadMembers,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        if (_loadingMembers && members.isEmpty)
          Padding(
            key: const ValueKey<String>('groups-members-loading'),
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Semantics(
              label: 'Loading members',
              child: const Center(child: CupertinoActivityIndicator()),
            ),
          ),
        Container(
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: palette.border),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: members.length,
            separatorBuilder: (context, index) => Divider(
              height: 1,
              indent: 16,
              endIndent: 16,
              color: palette.border,
            ),
            itemBuilder: (context, index) {
              final member = members[index];
              return _MemberRow(
                member: member,
                isViewerOwner: isOwner,
                onRevoke: () => _confirmRevoke(member),
              );
            },
          ),
        ),
        const SizedBox(height: 20),
        // Delete button
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: SizedBox(
            width: double.infinity,
            child: CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              minimumSize: const Size(0, 48),
              color: palette.error.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              onPressed: _isActionInProgress ? null : _confirmDeleteGroup,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(AppIcons.delete.regular, size: 18, color: palette.error),
                  const SizedBox(width: 8),
                  Text(
                    'Delete group',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: palette.error,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.member,
    required this.isViewerOwner,
    required this.onRevoke,
  });

  final GroupMember member;
  final bool isViewerOwner;
  final VoidCallback onRevoke;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final initial = member.displayName.isNotEmpty
        ? member.displayName[0].toUpperCase()
        : '?';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: member.isMe ? palette.primarySoft : palette.background,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                initial,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: member.isMe
                      ? palette.primarySoftForeground
                      : palette.foreground,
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
                  member.displayName,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: palette.foreground,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (member.provider != null)
                  Text(
                    member.provider!,
                    style: TextStyle(
                      fontSize: 12,
                      color: palette.mutedForeground,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _RoleBadge(role: member.role),
          if (isViewerOwner && !member.isMe) ...<Widget>[
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: CupertinoButton(
                padding: EdgeInsets.zero,
                minimumSize: const Size.square(48),
                onPressed: onRevoke,
                child: Text(
                  'Revoke',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: palette.error,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.role});

  final GroupRole role;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final Color bg;
    final Color fg;

    switch (role) {
      case GroupRole.owner:
        bg = palette.primarySoft;
        fg = palette.primarySoftForeground;
      case GroupRole.editor:
        bg = palette.warningSoft;
        fg = palette.warning;
      case GroupRole.viewer:
        bg = palette.background;
        fg = palette.mutedForeground;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        role.label,
        style: AppTextStyles.tabular(
          TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg),
        ),
      ),
    );
  }
}

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:navigatemyday/core/theme/app_theme.dart';
import 'package:navigatemyday/features/groups/controllers/groups_controller.dart';
import 'package:navigatemyday/features/groups/models/group_models.dart';

/// Modal bottom sheet for group invites, code rotation, and member roster management.
class GroupInviteMembersSheet extends StatefulWidget {
  const GroupInviteMembersSheet({
    super.key,
    required this.controller,
    required this.group,
  });

  final GroupsController controller;
  final SharedGroup group;

  /// Convenience helper to present this sheet with iOS-style rounded top corners.
  static Future<void> show(
    BuildContext context, {
    required GroupsController controller,
    required SharedGroup group,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) =>
          GroupInviteMembersSheet(controller: controller, group: group),
    );
  }

  @override
  State<GroupInviteMembersSheet> createState() =>
      _GroupInviteMembersSheetState();
}

class _GroupInviteMembersSheetState extends State<GroupInviteMembersSheet> {
  int _selectedSegment = 0;
  bool _isActionInProgress = false;

  SharedGroup get _currentGroup {
    return widget.controller.groups.firstWhere(
      (g) => g.id == widget.group.id,
      orElse: () => widget.group,
    );
  }

  Future<void> _rotateJoinCode() async {
    setState(() => _isActionInProgress = true);
    try {
      await widget.controller.rotateJoinCode(_currentGroup.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Join code rotated'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to rotate code: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isActionInProgress = false);
      }
    }
  }

  Future<void> _copyInviteLink() async {
    final link = 'navigatemyday://join/${_currentGroup.joinCode}';
    await Clipboard.setData(ClipboardData(text: link));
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
    final link = 'navigatemyday://join/${_currentGroup.joinCode}';
    await Clipboard.setData(ClipboardData(text: link));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invite link ready to share'),
          duration: Duration(seconds: 2),
        ),
      );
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
      try {
        await widget.controller.revokeMember(_currentGroup.id, member.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${member.displayName} removed'),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to revoke member: $e'),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isActionInProgress = false);
        }
      }
    }
  }

  Future<void> _confirmLeaveGroup() async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Leave group'),
        content: Text('Are you sure you want to leave ${_currentGroup.name}?'),
        actions: <Widget>[
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _isActionInProgress = true);
      try {
        await widget.controller.leaveGroup(_currentGroup.id);
        if (mounted) {
          Navigator.of(context).pop(); // dismiss sheet
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to leave group: $e'),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isActionInProgress = false);
        }
      }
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
      try {
        await widget.controller.deleteGroup(_currentGroup.id);
        if (mounted) {
          Navigator.of(context).pop(); // dismiss sheet
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete group: $e'),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isActionInProgress = false);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final currentGroup = _currentGroup;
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
                      ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        child: CupertinoButton(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size.square(44),
                          onPressed: () => Navigator.of(context).pop(),
                          child: Icon(
                            CupertinoIcons.xmark_circle_fill,
                            size: 24,
                            color: palette.mutedForeground,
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
                      children: const <int, Widget>{
                        0: Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'Invite',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        1: Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'Members',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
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
                  color: palette.surface,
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
                  child: Icon(
                    CupertinoIcons.qrcode,
                    size: 88,
                    color: palette.foreground,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              // Deep link
              Text(
                'navigatemyday://join/${group.joinCode}',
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
                constraints: const BoxConstraints(minHeight: 44),
                child: CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  minimumSize: const Size(0, 44),
                  color: palette.primary,
                  borderRadius: BorderRadius.circular(12),
                  onPressed: _copyInviteLink,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const <Widget>[
                      Icon(
                        CupertinoIcons.doc_on_doc,
                        size: 18,
                        color: Colors.white,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Copy link',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: palette.border),
                  borderRadius: BorderRadius.circular(12),
                  color: palette.surface,
                ),
                child: CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  minimumSize: const Size(0, 44),
                  onPressed: _shareInvite,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        CupertinoIcons.share,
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
            constraints: const BoxConstraints(minHeight: 44),
            child: SizedBox(
              width: double.infinity,
              child: CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                minimumSize: const Size(0, 44),
                onPressed: _isActionInProgress ? null : _rotateJoinCode,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(
                      CupertinoIcons.arrow_2_circlepath,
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
    final members = widget.controller.membersForGroup(group.id);
    final isOwner = group.role.isOwner;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            '${members.length} members',
            style: AppTextStyles.tabular(
              TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: palette.mutedForeground,
              ),
            ),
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
        // Leave / Delete button
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: SizedBox(
            width: double.infinity,
            child: CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              minimumSize: const Size(0, 44),
              color: palette.error.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              onPressed: _isActionInProgress
                  ? null
                  : (isOwner ? _confirmDeleteGroup : _confirmLeaveGroup),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    isOwner
                        ? CupertinoIcons.trash
                        : CupertinoIcons.square_arrow_right,
                    size: 18,
                    color: palette.error,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isOwner ? 'Delete group' : 'Leave group',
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
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              child: CupertinoButton(
                padding: EdgeInsets.zero,
                minimumSize: const Size.square(44),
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

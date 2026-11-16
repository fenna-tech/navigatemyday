import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/links/deep_link_providers.dart';
import 'package:navigatemyday/features/groups/group_detail_page.dart';
import 'package:navigatemyday/features/groups/group_strings.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';

/// Screen S8 + S9: Hub for shared groups, listing active groups and providing join/create flows.
///
/// Reads [groupsNotifierProvider]. The first open of the app run restores
/// tokens when none are stored and then syncs (G-R54); later opens just sync
/// (G-R41).
class GroupsHubPage extends ConsumerStatefulWidget {
  const GroupsHubPage({super.key});

  /// Route name of the hub, so an invite link can find an open hub instead of
  /// stacking a second one.
  static const String routeName = '/groups';

  /// Forgets that the cold-start restore ran, so tests can start clean.
  @visibleForTesting
  static void resetColdStartForTest() =>
      _GroupsHubPageState._restoreDone = false;

  @override
  ConsumerState<GroupsHubPage> createState() => _GroupsHubPageState();
}

class _GroupsHubPageState extends ConsumerState<GroupsHubPage> {
  /// True once the cold-start restore finished without a failure. App-wide so
  /// it runs once per app run, not once per hub open.
  static bool _restoreDone = false;

  final TextEditingController _codeController = TextEditingController();
  bool _asViewer = false;
  bool _isJoining = false;

  @override
  void initState() {
    super.initState();
    // A code offered while the hub is open (an invite link) is applied too.
    ref.listenManual<String?>(pendingJoinCodeProvider, (previous, next) {
      if (next != null) _applyPendingCode();
    });
    // Provider state may not change during build/initState.
    Future<void>.microtask(() {
      if (!mounted) return;
      _applyPendingCode();
      _flushRemovedNotices();
      _sync();
    });
  }

  /// Prefills the join code field from an invite link. Never joins: the user
  /// still picks the role and taps Join.
  void _applyPendingCode() {
    if (!mounted) return;
    final code = ref.read(pendingJoinCodeProvider.notifier).consume();
    if (code == null) return;
    setState(() {
      _codeController.value = TextEditingValue(
        text: code,
        selection: TextSelection.collapsed(offset: code.length),
      );
    });
  }

  /// Shows one SnackBar per pending removal notice (G-R50), unless another
  /// route (a detail page, which shows its own group's notice) is on top.
  void _flushRemovedNotices() {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    final names = ref
        .read(groupsNotifierProvider.notifier)
        .consumeAllRemovedNotices();
    final messenger = ScaffoldMessenger.of(context);
    for (final name in names) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(GroupStrings.removedNotice(name)),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  /// Cold start restores then syncs; afterwards a plain sync.
  Future<AppFailure?> _sync() async {
    final notifier = ref.read(groupsNotifierProvider.notifier);
    if (_restoreDone) return notifier.syncAll();
    final failure = await notifier.restoreIfEmptyThenSync();
    if (failure == null) _restoreDone = true;
    return failure;
  }

  void _showFailure(AppFailure failure) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(GroupStrings.failure(failure)),
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _openCreateGroupDialog() async {
    final nameController = TextEditingController();

    final createdName = await showCupertinoDialog<String>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Create group'),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoTextField(
            controller: nameController,
            maxLength: 120,
            maxLengthEnforcement: MaxLengthEnforcement.enforced,
            autofocus: true,
            placeholder: 'e.g. Care Team, Vacation, Family',
            textCapitalization: TextCapitalization.words,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          ),
        ),
        actions: <Widget>[
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () {
              final text = nameController.text.trim();
              if (text.isNotEmpty) {
                Navigator.of(ctx).pop(text);
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );

    if (createdName != null && createdName.isNotEmpty && mounted) {
      final result = await ref
          .read(groupsNotifierProvider.notifier)
          .createGroup(createdName);
      if (!mounted) return;
      final newGroup = result.group;
      if (newGroup == null) {
        _showFailure(result.failure ?? const AppFailure.unknown());
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Created ${newGroup.name}'),
          duration: const Duration(seconds: 2),
        ),
      );
      Navigator.of(context).push(
        CupertinoPageRoute<void>(
          builder: (ctx) => GroupDetailPage(groupId: newGroup.id),
        ),
      );
    }
  }

  void _openQrScannerDialog() {
    showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Scan QR code'),
        content: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  color: CupertinoColors.systemGrey6,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: CupertinoColors.systemGrey4,
                    width: 2,
                  ),
                ),
                child: const Center(
                  child: Icon(
                    CupertinoIcons.qrcode_viewfinder,
                    size: 72,
                    color: CupertinoColors.activeBlue,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Point camera at the group invite QR code.',
                style: TextStyle(fontSize: 13),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleJoinGroup() async {
    final code = _codeController.text.trim().toUpperCase();
    if (code.length < 4) return;

    setState(() => _isJoining = true);

    final result = await ref
        .read(groupsNotifierProvider.notifier)
        .joinGroup(code, asViewer: _asViewer);
    if (!mounted) return;
    setState(() => _isJoining = false);
    final joinedGroup = result.group;
    if (joinedGroup == null) {
      _showFailure(result.failure ?? const AppFailure.unknown());
      return;
    }
    _codeController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Joined ${joinedGroup.name}'),
        duration: const Duration(seconds: 2),
      ),
    );
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (ctx) => GroupDetailPage(groupId: joinedGroup.id),
      ),
    );
  }

  Widget _buildSyncBanner(BuildContext context, AppFailure failure) {
    final palette = context.palette;
    return Container(
      key: const ValueKey<String>('groups-hub-sync-banner'),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.error),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              GroupStrings.failure(failure),
              style: TextStyle(fontSize: 14, color: palette.foreground),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              minimumSize: const Size(0, 48),
              onPressed: _sync,
              child: Text(
                'Retry',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: palette.primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkeletonRow(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      label: 'Loading groups',
      child: Container(
        key: const ValueKey<String>('groups-hub-skeleton'),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: palette.border),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: palette.border,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    height: 14,
                    width: 140,
                    decoration: BoxDecoration(
                      color: palette.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 12,
                    width: 90,
                    decoration: BoxDecoration(
                      color: palette.border,
                      borderRadius: BorderRadius.circular(4),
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

  /// Role label, plus "N members" for owners when the count is known (Q24).
  String _roleLine(SharedGroup group) {
    final count = ref.read(groupsNotifierProvider.notifier).memberCount(group);
    return group.role.isOwner && count != null
        ? '${group.role.label} · $count members'
        : group.role.label;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final canPop = Navigator.canPop(context);

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        backgroundColor: palette.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        leadingWidth: canPop ? 110 : 0,
        leading: canPop
            ? ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 48),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        CupertinoIcons.chevron_left,
                        color: palette.primary,
                        size: 18,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        'Back',
                        style: TextStyle(
                          fontSize: 15,
                          color: palette.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : const SizedBox.shrink(),
        title: Text(
          'Shared groups',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: palette.foreground,
          ),
        ),
        centerTitle: true,
        actions: <Widget>[
          Semantics(
            label: 'Create group',
            button: true,
            excludeSemantics: true,
            onTap: _openCreateGroupDialog,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                minimumSize: const Size.square(48),
                onPressed: _openCreateGroupDialog,
                child: Icon(
                  CupertinoIcons.add,
                  size: 22,
                  color: palette.primary,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Builder(
        builder: (context) {
          final state = ref.watch(groupsNotifierProvider);
          if (state.removedGroupNotices.isNotEmpty) {
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => _flushRemovedNotices(),
            );
          }
          final notifier = ref.read(groupsNotifierProvider.notifier);
          final groups = state.groups;
          final showSkeleton =
              groups.isEmpty && state.isSyncing && !state.hasSyncedOnce;
          final syncFailure = state.syncFailure;

          return RefreshIndicator(
            onRefresh: () async {
              await notifier.syncAll();
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                if (syncFailure != null) _buildSyncBanner(context, syncFailure),

                // Section Header: Active Groups
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    'YOUR GROUPS',
                    style: AppTextStyles.tabular(
                      TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: palette.mutedForeground,
                      ),
                    ),
                  ),
                ),

                if (showSkeleton)
                  _buildSkeletonRow(context)
                else if (groups.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: palette.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: palette.border),
                    ),
                    child: Center(
                      child: Text(
                        'No shared groups yet. Create one or join below.',
                        style: TextStyle(
                          fontSize: 14,
                          color: palette.mutedForeground,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else
                  ...groups.map((group) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Material(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          onTap: () {
                            Navigator.of(context).push(
                              CupertinoPageRoute<void>(
                                builder: (ctx) =>
                                    GroupDetailPage(groupId: group.id),
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: palette.border),
                            ),
                            child: Row(
                              children: <Widget>[
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: palette.primarySoft,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Center(
                                    child: Icon(
                                      CupertinoIcons.person_2_fill,
                                      size: 20,
                                      color: palette.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        group.name,
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.2,
                                          color: palette.foreground,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _roleLine(group),
                                        style: AppTextStyles.tabular(
                                          TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                            color: palette.mutedForeground,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  CupertinoIcons.chevron_right,
                                  size: 18,
                                  color: palette.mutedForeground,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),

                const SizedBox(height: 24),

                // Section Header: Join
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    'JOIN A GROUP',
                    style: AppTextStyles.tabular(
                      TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: palette.mutedForeground,
                      ),
                    ),
                  ),
                ),

                // Outlined "Join a group" card (border: Border.all(color: palette.primary))
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: palette.primary, width: 1.5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      // QR viewfinder placeholder box
                      Center(
                        child: Container(
                          width: 90,
                          height: 90,
                          decoration: BoxDecoration(
                            color: palette.primarySoft.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: palette.primary.withValues(alpha: 0.3),
                              width: 1.5,
                            ),
                          ),
                          child: Center(
                            child: Icon(
                              CupertinoIcons.qrcode_viewfinder,
                              size: 46,
                              color: palette.primary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          child: CupertinoButton(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            minimumSize: const Size(0, 48),
                            onPressed: _openQrScannerDialog,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(
                                  CupertinoIcons.camera,
                                  size: 17,
                                  color: palette.primary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Scan QR code',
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
                      const SizedBox(height: 14),

                      // Monospace join code text field
                      Text(
                        'Join code (4–12 characters)',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: palette.foreground,
                        ),
                      ),
                      const SizedBox(height: 6),
                      CupertinoTextField(
                        controller: _codeController,
                        maxLength: 12,
                        maxLengthEnforcement: MaxLengthEnforcement.enforced,
                        placeholder: 'e.g. XK92P4',
                        textCapitalization: TextCapitalization.characters,
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[a-zA-Z0-9]'),
                          ),
                        ],
                        style: AppTextStyles.tabular(
                          TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 18,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w700,
                            color: palette.foreground,
                          ),
                        ),
                        placeholderStyle: AppTextStyles.tabular(
                          TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 18,
                            letterSpacing: 2,
                            color: palette.mutedForeground.withValues(
                              alpha: 0.6,
                            ),
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: palette.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: palette.border),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 14),

                      // "Join as viewer" CupertinoSwitch row
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: palette.background,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'Join as viewer',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: palette.foreground,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'See the group without making changes',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: palette.mutedForeground,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            MergeSemantics(
                              child: Semantics(
                                label: 'Join as viewer',
                                toggled: _asViewer,
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () =>
                                      setState(() => _asViewer = !_asViewer),
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      minWidth: 64,
                                      minHeight: 48,
                                    ),
                                    child: Center(
                                      child: CupertinoSwitch(
                                        value: _asViewer,
                                        activeTrackColor: palette.primaryFill,
                                        onChanged: (val) {
                                          setState(() => _asViewer = val);
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // "Join group" primary button
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: CupertinoButton(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          minimumSize: const Size(0, 48),
                          color: palette.primaryFill,
                          disabledColor: palette.primaryFill.withValues(
                            alpha: 0.4,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          onPressed:
                              (_codeController.text.trim().length >= 4 &&
                                  !_isJoining)
                              ? _handleJoinGroup
                              : null,
                          child: _isJoining
                              ? const CupertinoActivityIndicator(
                                  color: Colors.white,
                                )
                              : const Text(
                                  'Join group',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }
}

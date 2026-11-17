import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/links/deep_link_providers.dart';
import 'package:navigatemyday/features/groups/group_failure_message.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/groups/widgets/create_group_sheet.dart';
import 'package:navigatemyday/features/groups/widgets/group_row.dart';
import 'package:navigatemyday/features/groups/widgets/join_group_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/app_banner.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_skeleton.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';
import 'package:navigatemyday/ui/app_toast.dart';
import 'package:navigatemyday/ui/large_title_bar.dart';

/// Text scale at which the bottom actions stack (V-GR-20).
const double _stackScale = 1.3;

/// Screen S8 (v2): hub for shared groups at `/home/settings/groups`.
///
/// Reads [groupsNotifierProvider]. The first open of the app run restores
/// tokens when none are stored and then syncs (G-R54); later opens just sync
/// (G-R41). Create and Join are sheets (V-GR-4, V-GR-6); a row opens the
/// detail route (V-GR-1).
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
      unawaited(_sync());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reading ModalRoute here registers the dependency, so this re-runs when
    // the hub becomes current again; apply a code that arrived meanwhile.
    final isCurrent = ModalRoute.of(context)?.isCurrent ?? false;
    if (!isCurrent || ref.read(pendingJoinCodeProvider) == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _applyPendingCode());
  }

  /// Opens the Join sheet with the code from an invite link (V-GR-18). Never
  /// joins. An open Join sheet consumes the code itself.
  void _applyPendingCode() {
    if (!mounted || isJoinGroupSheetOpen) return;
    // Leave the code pending while another route (a detail) is on top.
    if (ModalRoute.of(context)?.isCurrent != true) return;
    final code = ref.read(pendingJoinCodeProvider.notifier).consume();
    if (code == null) return;
    unawaited(showJoinGroupSheet(context, initialCode: code));
  }

  /// Shows one info toast per pending removal notice (G-R50), unless another
  /// route (a detail page, which shows its own group's notice) is on top.
  void _flushRemovedNotices() {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    final names = ref
        .read(groupsNotifierProvider.notifier)
        .consumeAllRemovedNotices();
    if (names.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    final toast = ToastController.of(context);
    for (final name in names) {
      toast.show(kind: AppStatusKind.info, text: l10n.groupsRemovedFrom(name));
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

  Future<void> _refresh() async {
    await ref.read(groupsNotifierProvider.notifier).syncAll();
  }

  /// Rough height of the pinned action bar, to decide whether it may pin
  /// (V-GR-1: pinned unless it would take more than a third of the viewport).
  bool _barScrolls(BuildContext context, {required bool stacked}) {
    final media = MediaQuery.of(context);
    if (media.orientation == Orientation.landscape) return true;
    final scale = media.textScaler.scale(1).clamp(1.0, double.infinity);
    final button = AppSizes.buttonHeight * scale;
    final buttons = stacked ? button * 2 + AppSpacing.md : button;
    final bar = buttons + AppSpacing.lg * 2 + media.padding.bottom;
    return bar > media.size.height / 3;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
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
    final stacked = MediaQuery.textScalerOf(context).scale(1) >= _stackScale;
    final barScrolls = _barScrolls(context, stacked: stacked);

    final actionBar = Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: _ActionBar(
        stacked: stacked,
        createLabel: l10n.groupsCreateGroup,
        joinLabel: l10n.groupsJoinGroup,
        onCreate: () => unawaited(showCreateGroupSheet(context)),
        onJoin: () => unawaited(showJoinGroupSheet(context)),
      ),
    );

    final list = RefreshIndicator(
      color: palette.primary,
      backgroundColor: palette.surface,
      onRefresh: _refresh,
      child: Semantics(
        container: true,
        customSemanticsActions: <CustomSemanticsAction, VoidCallback>{
          CustomSemanticsAction(label: l10n.groupsRefresh): () {
            unawaited(_refresh());
          },
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: <Widget>[
            // Initial focus lands on the title (A11Y-NAV-11).
            Focus(
              autofocus: true,
              skipTraversal: true,
              child: LargeTitleBar(
                title: l10n.groupsTitle,
                onBack: () => context.pop(),
              ),
            ),
            if (syncFailure != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: AppSpacing.lg,
                  end: AppSpacing.lg,
                  bottom: AppSpacing.sm,
                ),
                child: AppBanner(
                  kind: AppStatusKind.error,
                  title: l10n.groupsSyncFailedTitle,
                  text: groupFailureMessage(l10n, syncFailure),
                  actionLabel: l10n.groupsRetry,
                  onAction: () => unawaited(notifier.syncAll()),
                ),
              ),
            if (showSkeleton)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: AppSkeletonGroup(
                  label: l10n.groupsLoading,
                  child: const AppSkeleton(kind: AppSkeletonKind.row),
                ),
              )
            else if (groups.isEmpty)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.groupsEmptyTitle,
                      style: AppTextStyles.rowTitle(palette),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.groupsEmptyBody,
                      style: TextStyle(
                        fontSize: AppFontSize.callout,
                        color: palette.mutedForeground,
                      ),
                    ),
                  ],
                ),
              )
            else
              for (final group in groups)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: AppSpacing.lg,
                    end: AppSpacing.lg,
                    bottom: AppSpacing.sm,
                  ),
                  child: GroupRow(
                    group: group,
                    memberCount: notifier.memberCount(group),
                    onTap: () => unawaited(
                      context.push(AppRoutes.groupDetail(group.id)),
                    ),
                  ),
                ),
            if (barScrolls)
              actionBar
            else
              const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        bottom: false,
        child: barScrolls
            ? SafeArea(top: false, child: list)
            : Column(
                children: <Widget>[
                  Expanded(child: list),
                  SafeArea(top: false, child: actionBar),
                ],
              ),
      ),
    );
  }
}

/// Create (primary) and Join (secondary): side by side, stacked from text
/// scale 1.3 with Create on top (V-GR-20).
class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.stacked,
    required this.createLabel,
    required this.joinLabel,
    required this.onCreate,
    required this.onJoin,
  });

  final bool stacked;
  final String createLabel;
  final String joinLabel;
  final VoidCallback onCreate;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    final create = AppButton(
      label: createLabel,
      onPressed: onCreate,
      expand: true,
    );
    final join = AppButton(
      label: joinLabel,
      onPressed: onJoin,
      kind: AppButtonKind.secondary,
      expand: true,
    );
    if (stacked) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          create,
          const SizedBox(height: AppSpacing.md),
          join,
        ],
      );
    }
    return Row(
      children: <Widget>[
        Expanded(child: create),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: join),
      ],
    );
  }
}

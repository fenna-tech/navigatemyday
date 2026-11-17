import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/features/groups/group_failure_message.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/features/groups/group_time_format.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/groups/widgets/group_invite_members_sheet.dart';
import 'package:navigatemyday/theme/app_icons.dart';

/// Screen S10: Detailed view of a shared group with Events and Places tabs.
///
/// Reads [groupsNotifierProvider]. When the group disappears (left, deleted,
/// revoked) the page pops itself and shows a one-time notice (G-R16, G-R50).
class GroupDetailPage extends ConsumerStatefulWidget {
  const GroupDetailPage({super.key, required this.groupId});

  final String groupId;

  @override
  ConsumerState<GroupDetailPage> createState() => _GroupDetailPageState();
}

class _GroupDetailPageState extends ConsumerState<GroupDetailPage> {
  int _selectedTab = 0;
  bool _closing = false;
  bool _leaving = false;

  /// Name of the group while it existed, for the removal notice.
  String? _lastKnownName;

  GroupTimeFormat _timeFormat() => GroupTimeFormat(
    use24HourTime: ref.read(settingsNotifierProvider).use24HourTime,
  );

  void _showInviteMembersSheet(SharedGroup group) {
    GroupInviteMembersSheet.show(context, group: group);
  }

  /// Non-owner leave flow: confirm, then leave. On success the group leaves
  /// the state and the removal listener pops this page and shows the notice,
  /// so nothing is popped or announced here.
  Future<void> _confirmLeave(SharedGroup group) async {
    if (_leaving) return;
    _leaving = true;
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Leave group'),
        content: Text('Are you sure you want to leave ${group.name}?'),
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
    if (confirmed != true || !mounted) {
      _leaving = false;
      return;
    }
    final failure = await ref
        .read(groupsNotifierProvider.notifier)
        .leaveGroup(widget.groupId);
    _leaving = false;
    if (failure != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            groupFailureMessage(AppLocalizations.of(context), failure),
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  /// Pops this page and shows the removal notice (G-R16, G-R50).
  void _closeForRemoval() {
    if (_closing) return;
    _closing = true;
    final notifier = ref.read(groupsNotifierProvider.notifier);
    final name =
        notifier.consumeRemovedNotice(widget.groupId) ?? _lastKnownName;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final route = ModalRoute.of(context);
    if (route != null) {
      // A sheet may still be open above this page; remove only this route.
      if (route.isCurrent) {
        navigator.pop();
      } else {
        navigator.removeRoute(route);
      }
    }
    if (name != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).groupsRemovedNotice(name)),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    // Rebuilds when the 24-hour setting changes.
    ref.watch(settingsNotifierProvider.select((s) => s.use24HourTime));
    // Rebuilds on every change of the group's data.
    final groupsState = ref.watch(groupsNotifierProvider);
    final group = groupsState.groups
        .where((g) => g.id == widget.groupId)
        .firstOrNull;
    if (group != null) _lastKnownName = group.name;

    ref.listen(
      groupsNotifierProvider.select(
        (s) => s.groups.any((g) => g.id == widget.groupId),
      ),
      (previous, exists) {
        if (previous == true && !exists) _closeForRemoval();
      },
    );

    return Builder(
      builder: (context) {
        if (group == null) {
          return Scaffold(
            backgroundColor: palette.background,
            appBar: AppBar(
              backgroundColor: palette.surface,
              leadingWidth: 120,
              leading: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size.square(48),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        AppIcons.back.regular,
                        color: palette.primary,
                        size: 18,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        'Groups',
                        style: TextStyle(
                          fontSize: 15,
                          color: palette.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            body: Center(
              child: Text(
                'Group no longer exists',
                style: TextStyle(color: palette.mutedForeground, fontSize: 16),
              ),
            ),
          );
        }

        final now = DateTime.now();

        return Scaffold(
          backgroundColor: palette.background,
          appBar: AppBar(
            backgroundColor: palette.surface,
            elevation: 0,
            scrolledUnderElevation: 0,
            leadingWidth: 120,
            leading: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: CupertinoButton(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 48),
                onPressed: () => Navigator.of(context).pop(),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      AppIcons.back.regular,
                      color: palette.primary,
                      size: 18,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      'Groups',
                      style: TextStyle(
                        fontSize: 15,
                        color: palette.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            title: Text(
              group.name,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: palette.foreground,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            centerTitle: true,
            actions: <Widget>[
              if (group.role.isOwner)
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  child: CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    minimumSize: const Size(0, 48),
                    onPressed: () => _showInviteMembersSheet(group),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          AppIcons.users.regular,
                          size: 18,
                          color: palette.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Members',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: palette.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Semantics(
                  label: 'Leave group',
                  button: true,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    child: CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      minimumSize: const Size(0, 48),
                      onPressed: () => _confirmLeave(group),
                      child: Text(
                        'Leave',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: palette.error,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(68),
              child: Container(
                color: palette.surface,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: SizedBox(
                  width: double.infinity,
                  child: CupertinoSlidingSegmentedControl<int>(
                    groupValue: _selectedTab,
                    children: <int, Widget>{
                      0: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: 48),
                        child: Center(
                          child: Text(
                            'Events',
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
                            'Places',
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
                        ScaffoldMessenger.of(context).hideCurrentSnackBar();
                        setState(() => _selectedTab = val);
                      }
                    },
                  ),
                ),
              ),
            ),
          ),
          body: _buildCurrentTab(context, group, now),
        );
      },
    );
  }

  Widget _buildCurrentTab(
    BuildContext context,
    SharedGroup group,
    DateTime now,
  ) {
    switch (_selectedTab) {
      case 0:
        return _buildEventsTab(context, now);
      case 1:
      default:
        return _buildPlacesTab(context);
    }
  }

  Widget _buildEventsTab(BuildContext context, DateTime now) {
    final palette = context.palette;
    // In-progress and upcoming only, sorted by start (G-R17).
    final events = [
      for (final e
          in ref
              .read(groupsNotifierProvider.notifier)
              .eventsFor(widget.groupId))
        if (e.endsAt.isAfter(now)) e,
    ];
    final timeFormat = _timeFormat();
    // A DateTime entry is a local-day header; a GroupEvent is a row.
    final items = <Object>[];
    String? lastDay;
    for (final e in events) {
      final day = GroupTimeFormat.dateKey(e.startsAt);
      if (day != lastDay) {
        items.add(e.startsAt);
        lastDay = day;
      }
      items.add(e);
    }

    if (events.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                AppIcons.calendar.regular,
                size: 48,
                color: palette.mutedForeground,
              ),
              const SizedBox(height: 12),
              Text(
                'No upcoming events.',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: palette.foreground,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = items[index];
        if (item is DateTime) {
          return Semantics(
            header: true,
            child: Padding(
              key: ValueKey<String>(
                'groups-events-day-${GroupTimeFormat.dateKey(item)}',
              ),
              padding: const EdgeInsets.only(left: 4, top: 4),
              child: Text(
                timeFormat.dayLabel(item),
                style: AppTextStyles.tabular(
                  TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: palette.mutedForeground,
                  ),
                ),
              ),
            ),
          );
        }
        final event = item as GroupEvent;
        final timeText = timeFormat.eventRange(
          event.startsAt,
          event.endsAt,
          now: now,
        );

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: palette.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: palette.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  AppIcons.calendar.regular,
                  size: 20,
                  color: palette.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      event.title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: palette.foreground,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      timeText,
                      style: AppTextStyles.tabular(
                        TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: palette.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: <Widget>[
                        Icon(
                          AppIcons.navigation.regular,
                          size: 13,
                          color: palette.mutedForeground,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            event.address,
                            style: TextStyle(
                              fontSize: 13,
                              color: palette.mutedForeground,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPlacesTab(BuildContext context) {
    final palette = context.palette;
    final places =
        ref.read(groupsNotifierProvider).places[widget.groupId] ??
        const <GroupPlace>[];

    if (places.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                AppIcons.place.regular,
                size: 48,
                color: palette.mutedForeground,
              ),
              const SizedBox(height: 12),
              Text(
                'No places saved',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: palette.foreground,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Shared clinic, home, or frequent places will show up here.',
                style: TextStyle(fontSize: 14, color: palette.mutedForeground),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: places.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final place = places[index];

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: palette.border),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: palette.background,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  AppIcons.place.regular,
                  size: 20,
                  color: palette.foreground,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      place.name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: palette.foreground,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      place.address,
                      style: TextStyle(
                        fontSize: 13,
                        color: palette.mutedForeground,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/core/theme/app_theme.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/features/events/providers/settings_controller_provider.dart';
import 'package:navigatemyday/features/groups/group_strings.dart';
import 'package:navigatemyday/features/groups/group_time_format.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/groups/widgets/group_invite_members_sheet.dart';

/// Screen S10: Detailed view of a shared group with Events, Places, and Day sheet tabs.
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
  bool _isSavingDaySheet = false;
  bool _closing = false;

  /// The user's own Day sheet selection, once they have toggled a row. Until
  /// then the selection follows the saved sheet or today's events (G-R24).
  Set<String>? _editedIds;
  String? _editedForDate;

  /// Name of the group while it existed, for the removal notice.
  String? _lastKnownName;

  GroupTimeFormat _timeFormat() => GroupTimeFormat(
    use24HourTime: ref.read(settingsControllerProvider).use24HourTime,
  );

  /// Ids currently selected on the Day sheet: the user's edits if any for
  /// today, else the saved sheet, else today's events. Ids of events that no
  /// longer exist are dropped (G-R24).
  Set<String> _selectedIds(DateTime now) {
    final notifier = ref.read(groupsNotifierProvider.notifier);
    final events = notifier.eventsFor(widget.groupId);
    final known = {for (final e in events) e.id};
    final todayKey = GroupTimeFormat.dateKey(now);
    if (_editedForDate != todayKey) {
      _editedIds = null;
      _editedForDate = null;
    }
    final base =
        _editedIds ??
        (notifier.daySheetFor(widget.groupId, now)?.eventIds ??
            notifier.todaysEventIds(widget.groupId, now));
    return base.where(known.contains).toSet();
  }

  void _toggleEvent(String eventId, DateTime now) {
    final next = _selectedIds(now);
    if (!next.remove(eventId)) next.add(eventId);
    setState(() {
      _editedIds = next;
      _editedForDate = GroupTimeFormat.dateKey(now);
    });
  }

  Future<void> _saveDaySheet(DateTime now) async {
    final notifier = ref.read(groupsNotifierProvider.notifier);
    final selected = _selectedIds(now);
    final ids = [
      for (final e in notifier.eventsFor(widget.groupId))
        if (selected.contains(e.id)) e.id,
    ];
    setState(() => _isSavingDaySheet = true);
    final failure = await notifier.saveDaySheet(widget.groupId, now, ids);
    if (!mounted) return;
    setState(() => _isSavingDaySheet = false);
    ScaffoldMessenger.of(context).showSnackBar(
      failure == null
          ? const SnackBar(
              content: Text('Day sheet saved'),
              duration: Duration(seconds: 2),
            )
          : SnackBar(
              content: Text(GroupStrings.failure(failure)),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
    );
  }

  void _showInviteMembersSheet(SharedGroup group) {
    GroupInviteMembersSheet.show(context, group: group);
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
          content: Text(GroupStrings.removedNotice(name)),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final settings = ref.watch(settingsControllerProvider);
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

    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        if (group == null) {
          return Scaffold(
            backgroundColor: palette.background,
            appBar: AppBar(
              backgroundColor: palette.surface,
              leadingWidth: 120,
              leading: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                child: CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size.square(44),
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
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              child: CupertinoButton(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 44),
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
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                child: CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  minimumSize: const Size(0, 44),
                  onPressed: () => _showInviteMembersSheet(group),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        CupertinoIcons.person_2,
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
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(48),
              child: Container(
                color: palette.surface,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: SizedBox(
                  width: double.infinity,
                  child: CupertinoSlidingSegmentedControl<int>(
                    groupValue: _selectedTab,
                    children: const <int, Widget>{
                      0: Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'Events',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      1: Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'Places',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      2: Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'Day sheet',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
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
        return _buildPlacesTab(context);
      case 2:
      default:
        return _buildDaySheetTab(context, group, now);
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
                CupertinoIcons.calendar,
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
                  CupertinoIcons.calendar,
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
                          CupertinoIcons.location,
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
                CupertinoIcons.map_pin_ellipse,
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
                  CupertinoIcons.placemark,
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

  Widget _buildDaySheetTab(
    BuildContext context,
    SharedGroup group,
    DateTime now,
  ) {
    final palette = context.palette;
    final notifier = ref.read(groupsNotifierProvider.notifier);
    final allEvents = notifier.eventsFor(widget.groupId);
    final canEdit = group.role.canEdit;
    final todayStr = GroupTimeFormat.dateKey(now);
    final timeFormat = _timeFormat();
    final selectedIds = _selectedIds(now);
    // Viewers see the saved sheet read-only (G-R28).
    final savedIds = {...?notifier.daySheetFor(widget.groupId, now)?.eventIds};
    final events = canEdit
        ? allEvents
        : [
            for (final e in allEvents)
              if (savedIds.contains(e.id)) e,
          ];

    return Column(
      children: <Widget>[
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              // Day Sheet Header Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: palette.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(
                          CupertinoIcons.doc_text,
                          size: 20,
                          color: palette.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Today · $todayStr',
                          style: AppTextStyles.tabular(
                            TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: palette.foreground,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Choose which events to broadcast on the active shared day sheet for viewers and caregivers.',
                      style: TextStyle(
                        fontSize: 13,
                        color: palette.mutedForeground,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (events.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: palette.border),
                  ),
                  child: Center(
                    child: Text(
                      canEdit
                          ? 'No events to add to today\'s sheet.'
                          : 'No events on today\'s sheet.',
                      style: TextStyle(
                        color: palette.mutedForeground,
                        fontSize: 14,
                      ),
                    ),
                  ),
                )
              else
                ...events.map((event) {
                  final isSelected = selectedIds.contains(event.id);
                  final timeText = timeFormat.eventRange(
                    event.startsAt,
                    event.endsAt,
                    now: now,
                  );

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      onTap: canEdit ? () => _toggleEvent(event.id, now) : null,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: palette.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected
                                ? palette.primary
                                : palette.border,
                            width: isSelected ? 1.5 : 1.0,
                          ),
                        ),
                        child: Row(
                          children: <Widget>[
                            ConstrainedBox(
                              constraints: const BoxConstraints(
                                minWidth: 44,
                                minHeight: 44,
                              ),
                              child: Center(
                                child: Icon(
                                  !canEdit
                                      ? CupertinoIcons.calendar
                                      : isSelected
                                      ? CupertinoIcons.checkmark_circle_fill
                                      : CupertinoIcons.circle,
                                  color: isSelected || !canEdit
                                      ? palette.primary
                                      : palette.mutedForeground,
                                  size: 24,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    event.title,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: palette.foreground,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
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
                                  const SizedBox(height: 2),
                                  Text(
                                    event.address,
                                    style: TextStyle(
                                      fontSize: 12,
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
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
        // Bottom Save button area (editors and owners only, G-R28)
        if (canEdit)
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            decoration: BoxDecoration(
              color: palette.surface,
              border: Border(top: BorderSide(color: palette.border)),
            ),
            child: SafeArea(
              top: false,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: SizedBox(
                  width: double.infinity,
                  child: CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    minimumSize: const Size(0, 48),
                    color: palette.primary,
                    borderRadius: BorderRadius.circular(14),
                    onPressed: _isSavingDaySheet
                        ? null
                        : () => _saveDaySheet(now),
                    child: _isSavingDaySheet
                        ? const CupertinoActivityIndicator(color: Colors.white)
                        : const Text(
                            'Save day sheet',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

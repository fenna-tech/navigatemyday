import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:navigatemyday/core/theme/app_theme.dart';
import 'package:navigatemyday/features/groups/controllers/groups_controller.dart';
import 'package:navigatemyday/features/groups/models/group_models.dart';
import 'package:navigatemyday/features/groups/widgets/group_invite_members_sheet.dart';

/// Screen S10: Detailed view of a shared group with Events, Places, and Day sheet tabs.
class GroupDetailPage extends StatefulWidget {
  const GroupDetailPage({
    super.key,
    required this.controller,
    required this.groupId,
  });

  final GroupsController controller;
  final String groupId;

  @override
  State<GroupDetailPage> createState() => _GroupDetailPageState();
}

class _GroupDetailPageState extends State<GroupDetailPage> {
  int _selectedTab = 0;
  Set<String>? _selectedDaySheetEventIds;
  bool _isSavingDaySheet = false;

  SharedGroup? _findGroup() {
    try {
      return widget.controller.groups.firstWhere((g) => g.id == widget.groupId);
    } catch (_) {
      return null;
    }
  }

  void _initDaySheetSelection(String date) {
    if (_selectedDaySheetEventIds == null) {
      final existingSheet = widget.controller.getDaySheet(widget.groupId, date);
      if (existingSheet != null) {
        _selectedDaySheetEventIds = Set<String>.from(existingSheet.eventIds);
      } else {
        final events = widget.controller.eventsForGroup(widget.groupId);
        _selectedDaySheetEventIds = events.map((e) => e.id).toSet();
      }
    }
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  String _formatTimeRange(DateTime start, DateTime end) {
    return '${_formatTime(start)} – ${_formatTime(end)}';
  }

  Future<void> _saveDaySheet(String date) async {
    final selectedIds = (_selectedDaySheetEventIds ?? <String>{}).toList();
    setState(() => _isSavingDaySheet = true);

    try {
      await widget.controller.saveDaySheet(widget.groupId, date, selectedIds);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Day sheet saved'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save day sheet: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSavingDaySheet = false);
      }
    }
  }

  void _showInviteMembersSheet(SharedGroup group) {
    GroupInviteMembersSheet.show(
      context,
      controller: widget.controller,
      group: group,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final group = _findGroup();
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

        final todayStr = GroupsController.formatSheetDate(DateTime.now());
        _initDaySheetSelection(todayStr);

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
          body: _buildCurrentTab(context, group, todayStr),
        );
      },
    );
  }

  Widget _buildCurrentTab(
    BuildContext context,
    SharedGroup group,
    String todayStr,
  ) {
    switch (_selectedTab) {
      case 0:
        return _buildEventsTab(context);
      case 1:
        return _buildPlacesTab(context);
      case 2:
      default:
        return _buildDaySheetTab(context, todayStr);
    }
  }

  Widget _buildEventsTab(BuildContext context) {
    final palette = context.palette;
    final events = widget.controller.eventsForGroup(widget.groupId);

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
                'No events scheduled',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: palette.foreground,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Group events will appear here once added.',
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
      itemCount: events.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final event = events[index];
        final timeText = _formatTimeRange(event.startsAt, event.endsAt);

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
    final places = widget.controller.placesForGroup(widget.groupId);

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
              const SizedBox(width: 12),
              // "Go" Pill button with min 44x44pt touch target
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                child: Container(
                  decoration: BoxDecoration(
                    color: palette.primarySoft,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    minimumSize: const Size(0, 44),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Starting directions to ${place.name}...',
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          CupertinoIcons.location_fill,
                          size: 14,
                          color: palette.primarySoftForeground,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Go',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: palette.primarySoftForeground,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDaySheetTab(BuildContext context, String todayStr) {
    final palette = context.palette;
    final events = widget.controller.eventsForGroup(widget.groupId);
    final selectedIds = _selectedDaySheetEventIds ?? <String>{};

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
                      'No events to add to today\'s sheet.',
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
                  final timeText = _formatTimeRange(
                    event.startsAt,
                    event.endsAt,
                  );

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            _selectedDaySheetEventIds?.remove(event.id);
                          } else {
                            _selectedDaySheetEventIds?.add(event.id);
                          }
                        });
                      },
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
                                  isSelected
                                      ? CupertinoIcons.checkmark_circle_fill
                                      : CupertinoIcons.circle,
                                  color: isSelected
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
        // Bottom Save button area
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
                      : () => _saveDaySheet(todayStr),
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

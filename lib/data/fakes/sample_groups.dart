import 'package:navigatemyday/data/groups/models/group_models.dart';

/// The storyboard "Family Care" group and what belongs to it.
class SampleGroupsData {
  const SampleGroupsData({
    required this.groups,
    required this.members,
    required this.places,
    required this.events,
    required this.daySheets,
  });

  final List<SharedGroup> groups;
  final Map<String, List<GroupMember>> members;
  final Map<String, List<GroupPlace>> places;
  final Map<String, List<GroupEvent>> events;

  /// Day sheets by group id, then by `YYYY-MM-DD`.
  final Map<String, Map<String, GroupDaySheet>> daySheets;
}

const String sampleGroupId = 'group_family_care';

const String sampleGroupJoinCode = 'XK92P4';

/// `YYYY-MM-DD` of [date] as written (the Day sheet key; the saver's local
/// date, G-R23).
String formatSheetDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

/// The seed for the demo flavor and tests: group "Family Care" (code
/// `XK92P4`, you are the owner) with three members, one place, two events
/// today and a day sheet for today. Event times are today's local wall-clock
/// hours stored as UTC instants. Demo flavor and tests only (G-R36).
SampleGroupsData buildSampleGroups(DateTime now) {
  final local = now.toLocal();
  DateTime at(int hour, int minute) =>
      DateTime(local.year, local.month, local.day, hour, minute).toUtc();

  const group = SharedGroup(
    id: sampleGroupId,
    name: 'Family Care',
    joinCode: sampleGroupJoinCode,
    role: GroupRole.owner,
    changeSeq: 1,
  );
  final cardiology = GroupEvent(
    id: 'event_cardiology',
    groupId: sampleGroupId,
    title: 'Cardiology Checkup',
    address: '100 Medical Center Way, Suite 300',
    startsAt: at(10, 0),
    endsAt: at(11, 30),
  );
  final pharmacy = GroupEvent(
    id: 'event_pharmacy',
    groupId: sampleGroupId,
    title: 'Pharmacy Pickup',
    address: '250 Main Street Pharmacy',
    startsAt: at(13, 0),
    endsAt: at(13, 30),
  );
  final today = formatSheetDate(local);
  return SampleGroupsData(
    groups: const [group],
    members: {
      sampleGroupId: const [
        GroupMember(
          id: 'member_you',
          displayName: 'You (Owner)',
          role: GroupRole.owner,
          isMe: true,
        ),
        GroupMember(
          id: 'member_mom',
          displayName: 'Mom (Viewer)',
          role: GroupRole.viewer,
          isMe: false,
          provider: 'google',
          email: 'mom@example.com',
        ),
        GroupMember(
          id: 'member_alex',
          displayName: 'Alex (Editor)',
          role: GroupRole.editor,
          isMe: false,
        ),
      ],
    },
    places: {
      sampleGroupId: const [
        GroupPlace(
          id: 'place_oak_clinic',
          groupId: sampleGroupId,
          name: 'Oak Clinic',
          address: '100 Medical Center Way',
        ),
      ],
    },
    events: {
      sampleGroupId: [cardiology, pharmacy],
    },
    daySheets: {
      sampleGroupId: {
        today: GroupDaySheet(
          groupId: sampleGroupId,
          date: today,
          eventIds: [cardiology.id, pharmacy.id],
        ),
      },
    },
  );
}

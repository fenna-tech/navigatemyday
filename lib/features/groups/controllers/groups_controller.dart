import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../data/nmd_api_client.dart';
import '../models/group_models.dart';

class GroupsController extends ChangeNotifier {
  final NmdApiClient? apiClient;

  final List<SharedGroup> _groups = [];
  final Map<String, String> _tokens = {};
  final Map<String, List<GroupMember>> _membersByGroupId = {};
  final Map<String, List<GroupPlace>> _placesByGroupId = {};
  final Map<String, List<GroupEvent>> _eventsByGroupId = {};
  final Map<String, Map<String, GroupDaySheet>> _daySheetsByGroupId = {};

  String? _selectedGroupId;
  String? _cursor;
  bool _isLoading = false;
  String? _error;

  GroupsController({this.apiClient}) {
    _seedSampleData();
  }

  // Getters
  List<SharedGroup> get groups => List.unmodifiable(_groups);

  Map<String, String> get tokens => Map.unmodifiable(_tokens);

  String? get selectedGroupId =>
      _selectedGroupId ?? (_groups.isNotEmpty ? _groups.first.id : null);

  SharedGroup? get selectedGroup {
    final id = selectedGroupId;
    if (id == null) return null;
    return _groups.cast<SharedGroup?>().firstWhere(
          (g) => g?.id == id,
          orElse: () => _groups.isNotEmpty ? _groups.first : null,
        );
  }

  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get cursor => _cursor;

  void selectGroup(String? groupId) {
    if (_selectedGroupId != groupId) {
      _selectedGroupId = groupId;
      notifyListeners();
    }
  }

  List<GroupMember> getMembers(String groupId) =>
      List.unmodifiable(_membersByGroupId[groupId] ?? const []);

  List<GroupPlace> getPlaces(String groupId) =>
      List.unmodifiable(_placesByGroupId[groupId] ?? const []);

  List<GroupEvent> getEvents(String groupId) =>
      List.unmodifiable(_eventsByGroupId[groupId] ?? const []);

  List<GroupMember> membersForGroup(String groupId) => getMembers(groupId);

  List<GroupPlace> placesForGroup(String groupId) => getPlaces(groupId);

  List<GroupEvent> eventsForGroup(String groupId) => getEvents(groupId);

  GroupDaySheet? getDaySheet(String groupId, String date) =>
      _daySheetsByGroupId[groupId]?[date];

  String? getToken(String groupId) => _tokens[groupId];

  static String formatSheetDate(DateTime dt) {
    final year = dt.year.toString().padLeft(4, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final day = dt.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  void _seedSampleData() {
    const sampleGroupId = 'group_family_care';
    const sampleToken = 'token_family_care_sample';

    final sampleGroup = const SharedGroup(
      id: sampleGroupId,
      name: 'Family Care',
      joinCode: 'XK92P4',
      role: GroupRole.owner,
      memberCount: 3,
      changeSeq: 1,
    );

    final sampleMembers = const [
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
      ),
      GroupMember(
        id: 'member_alex',
        displayName: 'Alex (Editor)',
        role: GroupRole.editor,
        isMe: false,
      ),
    ];

    final samplePlace = const GroupPlace(
      id: 'place_oak_clinic',
      groupId: sampleGroupId,
      name: 'Oak Clinic',
      address: '100 Medical Center Way',
    );

    final now = DateTime.now();
    final todayStr = formatSheetDate(now);

    final cardiologyEvent = GroupEvent(
      id: 'event_cardiology',
      groupId: sampleGroupId,
      title: 'Cardiology Checkup',
      address: '100 Medical Center Way, Suite 300',
      startsAt: DateTime(now.year, now.month, now.day, 10, 0),
      endsAt: DateTime(now.year, now.month, now.day, 11, 30),
    );

    final pharmacyEvent = GroupEvent(
      id: 'event_pharmacy',
      groupId: sampleGroupId,
      title: 'Pharmacy Pickup',
      address: '250 Main Street Pharmacy',
      startsAt: DateTime(now.year, now.month, now.day, 13, 0),
      endsAt: DateTime(now.year, now.month, now.day, 13, 30),
    );

    final sampleDaySheet = GroupDaySheet(
      groupId: sampleGroupId,
      date: todayStr,
      eventIds: [cardiologyEvent.id, pharmacyEvent.id],
    );

    _groups.add(sampleGroup);
    _tokens[sampleGroupId] = sampleToken;
    _membersByGroupId[sampleGroupId] = List.of(sampleMembers);
    _placesByGroupId[sampleGroupId] = [samplePlace];
    _eventsByGroupId[sampleGroupId] = [cardiologyEvent, pharmacyEvent];
    _daySheetsByGroupId[sampleGroupId] = {todayStr: sampleDaySheet};
    _selectedGroupId = sampleGroupId;
  }

  static String _generateCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rand = math.Random();
    return List.generate(6, (_) => chars[rand.nextInt(chars.length)]).join();
  }

  void _upsertGroup(SharedGroup group) {
    final idx = _groups.indexWhere((g) => g.id == group.id);
    if (idx >= 0) {
      _groups[idx] = group;
    } else {
      _groups.add(group);
    }
  }

  void _removeGroupLocally(String groupId) {
    _groups.removeWhere((g) => g.id == groupId);
    _tokens.remove(groupId);
    _membersByGroupId.remove(groupId);
    _placesByGroupId.remove(groupId);
    _eventsByGroupId.remove(groupId);
    _daySheetsByGroupId.remove(groupId);
    if (_selectedGroupId == groupId) {
      _selectedGroupId = _groups.isNotEmpty ? _groups.first.id : null;
    }
  }

  void _applySyncResponse(SyncResponse response) {
    for (final id in response.deletedGroupIds) {
      _removeGroupLocally(id);
    }
    for (final id in response.revokedGroupIds) {
      _removeGroupLocally(id);
    }

    for (final group in response.groups) {
      _upsertGroup(group);
    }

    for (final placeId in response.deletedPlaceIds) {
      for (final list in _placesByGroupId.values) {
        list.removeWhere((p) => p.id == placeId);
      }
    }
    for (final place in response.places) {
      final list = _placesByGroupId.putIfAbsent(place.groupId, () => []);
      final idx = list.indexWhere((p) => p.id == place.id);
      if (idx >= 0) {
        list[idx] = place;
      } else {
        list.add(place);
      }
    }

    for (final eventId in response.deletedEventIds) {
      for (final list in _eventsByGroupId.values) {
        list.removeWhere((e) => e.id == eventId);
      }
    }
    for (final event in response.events) {
      final list = _eventsByGroupId.putIfAbsent(event.groupId, () => []);
      final idx = list.indexWhere((e) => e.id == event.id);
      if (idx >= 0) {
        list[idx] = event;
      } else {
        list.add(event);
      }
    }

    for (final sheet in response.daySheets) {
      final map = _daySheetsByGroupId.putIfAbsent(sheet.groupId, () => {});
      map[sheet.date] = sheet;
    }
  }

  Future<SharedGroup> createGroup({
    required String name,
    String? deviceName,
    String? provider,
    String? idToken,
    String? idempotencyKey,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final SharedGroup group;
      final String token;
      final client = apiClient;

      if (client != null) {
        final result = await client.createGroup(
          name: name,
          deviceName: deviceName,
          provider: provider,
          idToken: idToken,
          idempotencyKey: idempotencyKey,
        );
        group = result.group;
        token = result.token;
      } else {
        final id = 'group_${DateTime.now().millisecondsSinceEpoch}';
        group = SharedGroup(
          id: id,
          name: name,
          joinCode: _generateCode(),
          role: GroupRole.owner,
          memberCount: 1,
          changeSeq: 1,
        );
        token = 'token_$id';
      }

      _upsertGroup(group);
      _tokens[group.id] = token;
      _membersByGroupId[group.id] = [
        const GroupMember(
          id: 'member_you',
          displayName: 'You (Owner)',
          role: GroupRole.owner,
          isMe: true,
        ),
      ];
      _selectedGroupId = group.id;
      return group;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<SharedGroup> joinGroup({
    required String code,
    bool asViewer = false,
    String? deviceName,
    String? provider,
    String? idToken,
    String? idempotencyKey,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final SharedGroup group;
      final String token;
      final client = apiClient;

      if (client != null) {
        final result = await client.joinGroup(
          code: code,
          asViewer: asViewer,
          deviceName: deviceName,
          provider: provider,
          idToken: idToken,
          idempotencyKey: idempotencyKey,
        );
        group = result.group;
        token = result.token;
      } else {
        final id = 'group_${DateTime.now().millisecondsSinceEpoch}';
        group = SharedGroup(
          id: id,
          name: 'Shared Group ($code)',
          joinCode: code.toUpperCase(),
          role: asViewer ? GroupRole.viewer : GroupRole.editor,
          memberCount: 2,
          changeSeq: 1,
        );
        token = 'token_$id';
      }

      _upsertGroup(group);
      _tokens[group.id] = token;
      _membersByGroupId[group.id] = [
        GroupMember(
          id: 'member_you',
          displayName: asViewer ? 'You (Viewer)' : 'You (Editor)',
          role: asViewer ? GroupRole.viewer : GroupRole.editor,
          isMe: true,
        ),
      ];
      _selectedGroupId = group.id;
      return group;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<SharedGroup> rotateJoinCode(
    String groupId, {
    String? idempotencyKey,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final SharedGroup updatedGroup;
      final token = _tokens[groupId] ?? '';
      final client = apiClient;

      if (client != null && token.isNotEmpty) {
        final result = await client.updateGroup(
          groupId,
          token,
          rotateCode: true,
          idempotencyKey: idempotencyKey,
        );
        updatedGroup = result.group;
      } else {
        final current = _groups.firstWhere((g) => g.id == groupId);
        updatedGroup = current.copyWith(
          joinCode: _generateCode(),
          changeSeq: current.changeSeq + 1,
        );
      }

      _upsertGroup(updatedGroup);
      return updatedGroup;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<SharedGroup> renameGroup(
    String groupId,
    String newName, {
    String? idempotencyKey,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final SharedGroup updatedGroup;
      final token = _tokens[groupId] ?? '';
      final client = apiClient;

      if (client != null && token.isNotEmpty) {
        final result = await client.updateGroup(
          groupId,
          token,
          name: newName,
          idempotencyKey: idempotencyKey,
        );
        updatedGroup = result.group;
      } else {
        final current = _groups.firstWhere((g) => g.id == groupId);
        updatedGroup = current.copyWith(
          name: newName,
          changeSeq: current.changeSeq + 1,
        );
      }

      _upsertGroup(updatedGroup);
      return updatedGroup;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteGroup(
    String groupId, {
    String? idempotencyKey,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final token = _tokens[groupId] ?? '';
      final client = apiClient;
      if (client != null && token.isNotEmpty) {
        await client.deleteGroup(
          groupId,
          token,
          idempotencyKey: idempotencyKey,
        );
      }
      _removeGroupLocally(groupId);
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> leaveGroup(
    String groupId, {
    String? idempotencyKey,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final token = _tokens[groupId] ?? '';
      final client = apiClient;
      if (client != null && token.isNotEmpty) {
        await client.leaveGroup(
          groupId,
          token,
          idempotencyKey: idempotencyKey,
        );
      }
      _removeGroupLocally(groupId);
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> revokeMember(String groupId, String memberId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final token = _tokens[groupId] ?? '';
      final client = apiClient;
      if (client != null && token.isNotEmpty) {
        await client.revokeMember(groupId, token, memberId);
      }
      final members = _membersByGroupId[groupId];
      if (members != null) {
        members.removeWhere((m) => m.id == memberId);
      }
      final groupIdx = _groups.indexWhere((g) => g.id == groupId);
      if (groupIdx >= 0) {
        final current = _groups[groupIdx];
        _groups[groupIdx] = current.copyWith(
          memberCount: math.max(1, current.memberCount - 1),
        );
      }
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<GroupDaySheet> saveDaySheet(
    String groupId,
    String date,
    List<String> eventIds, {
    String? idempotencyKey,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final GroupDaySheet sheet;
      final token = _tokens[groupId] ?? '';
      final client = apiClient;

      if (client != null && token.isNotEmpty) {
        final res = await client.putDaySheet(
          groupId,
          token,
          date,
          eventIds,
          idempotencyKey: idempotencyKey,
        );
        sheet = res.daySheet;
      } else {
        sheet = GroupDaySheet(
          groupId: groupId,
          date: date,
          eventIds: List.unmodifiable(eventIds),
        );
      }

      final groupSheets = _daySheetsByGroupId.putIfAbsent(groupId, () => {});
      groupSheets[date] = sheet;
      return sheet;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> syncAll() async {
    final client = apiClient;
    if (client == null) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      var restoredTokensOnce = false;
      var hasMore = true;

      while (hasMore) {
        try {
          final response = await client.sync(
            cursor: _cursor,
            tokens: Map.unmodifiable(_tokens),
          );
          _applySyncResponse(response);
          _cursor = response.cursor;
          hasMore = response.hasMore;
        } on NmdApiException catch (e) {
          if (e.statusCode == 410 || e.code == 'gone') {
            _cursor = null;
            continue;
          } else if ((e.statusCode == 401 || e.code == 'unauthorized') &&
              !restoredTokensOnce) {
            restoredTokensOnce = true;
            final restored = await client.restoreTokens();
            for (final item in restored) {
              _tokens[item.group.id] = item.token;
              _upsertGroup(item.group);
            }
            continue;
          } else {
            rethrow;
          }
        }
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<GroupPlace> createPlace(
    String groupId, {
    required String name,
    required String address,
    String? idempotencyKey,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final GroupPlace place;
      final token = _tokens[groupId] ?? '';
      final client = apiClient;

      if (client != null && token.isNotEmpty) {
        final res = await client.createPlace(
          groupId,
          token,
          name: name,
          address: address,
          idempotencyKey: idempotencyKey,
        );
        place = res.place;
      } else {
        place = GroupPlace(
          id: 'place_${DateTime.now().millisecondsSinceEpoch}',
          groupId: groupId,
          name: name,
          address: address,
        );
      }

      final list = _placesByGroupId.putIfAbsent(groupId, () => []);
      list.add(place);
      return place;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<GroupPlace> updatePlace(
    String groupId,
    String placeId, {
    String? name,
    String? address,
    String? idempotencyKey,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final GroupPlace updatedPlace;
      final token = _tokens[groupId] ?? '';
      final client = apiClient;

      if (client != null && token.isNotEmpty) {
        final res = await client.updatePlace(
          groupId,
          token,
          placeId,
          name: name,
          address: address,
          idempotencyKey: idempotencyKey,
        );
        updatedPlace = res.place;
      } else {
        final list = _placesByGroupId[groupId] ?? [];
        final current = list.firstWhere((p) => p.id == placeId);
        updatedPlace = current.copyWith(
          name: name,
          address: address,
        );
      }

      final list = _placesByGroupId.putIfAbsent(groupId, () => []);
      final idx = list.indexWhere((p) => p.id == placeId);
      if (idx >= 0) {
        list[idx] = updatedPlace;
      }
      return updatedPlace;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deletePlace(String groupId, String placeId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final token = _tokens[groupId] ?? '';
      final client = apiClient;
      if (client != null && token.isNotEmpty) {
        await client.deletePlace(groupId, token, placeId);
      }
      final list = _placesByGroupId[groupId];
      if (list != null) {
        list.removeWhere((p) => p.id == placeId);
      }
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<GroupEvent> createEvent(
    String groupId, {
    required String title,
    required String address,
    required DateTime startsAt,
    required DateTime endsAt,
    String? idempotencyKey,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final GroupEvent event;
      final token = _tokens[groupId] ?? '';
      final client = apiClient;

      if (client != null && token.isNotEmpty) {
        final res = await client.createEvent(
          groupId,
          token,
          title: title,
          address: address,
          startsAt: startsAt,
          endsAt: endsAt,
          idempotencyKey: idempotencyKey,
        );
        event = res.event;
      } else {
        event = GroupEvent(
          id: 'event_${DateTime.now().millisecondsSinceEpoch}',
          groupId: groupId,
          title: title,
          address: address,
          startsAt: startsAt,
          endsAt: endsAt,
        );
      }

      final list = _eventsByGroupId.putIfAbsent(groupId, () => []);
      list.add(event);
      return event;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<GroupEvent> updateEvent(
    String groupId,
    String eventId, {
    String? title,
    String? address,
    DateTime? startsAt,
    DateTime? endsAt,
    String? idempotencyKey,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final GroupEvent updatedEvent;
      final token = _tokens[groupId] ?? '';
      final client = apiClient;

      if (client != null && token.isNotEmpty) {
        final res = await client.updateEvent(
          groupId,
          token,
          eventId,
          title: title,
          address: address,
          startsAt: startsAt,
          endsAt: endsAt,
          idempotencyKey: idempotencyKey,
        );
        updatedEvent = res.event;
      } else {
        final list = _eventsByGroupId[groupId] ?? [];
        final current = list.firstWhere((e) => e.id == eventId);
        updatedEvent = current.copyWith(
          title: title,
          address: address,
          startsAt: startsAt,
          endsAt: endsAt,
        );
      }

      final list = _eventsByGroupId.putIfAbsent(groupId, () => []);
      final idx = list.indexWhere((e) => e.id == eventId);
      if (idx >= 0) {
        list[idx] = updatedEvent;
      }
      return updatedEvent;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteEvent(String groupId, String eventId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final token = _tokens[groupId] ?? '';
      final client = apiClient;
      if (client != null && token.isNotEmpty) {
        await client.deleteEvent(groupId, token, eventId);
      }
      final list = _eventsByGroupId[groupId];
      if (list != null) {
        list.removeWhere((e) => e.id == eventId);
      }
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<List<GroupMember>> loadMembers(String groupId) async {
    final token = _tokens[groupId] ?? '';
    final client = apiClient;
    if (client != null && token.isNotEmpty) {
      try {
        final members = await client.listMembers(groupId, token);
        _membersByGroupId[groupId] = List.of(members);
        notifyListeners();
        return members;
      } catch (e) {
        _error = e.toString();
        notifyListeners();
        rethrow;
      }
    }
    return getMembers(groupId);
  }
}

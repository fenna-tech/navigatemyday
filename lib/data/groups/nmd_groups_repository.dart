import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/group_token_store.dart';
import 'package:navigatemyday/data/groups/groups_error_mapper.dart';
import 'package:navigatemyday/data/groups/groups_repository.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/http/nmd_dio.dart';
import 'package:navigatemyday/data/http/single_flight.dart';
import 'package:navigatemyday/data/http/uuid_v4.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/storage/device_id_store.dart';
import 'package:navigatemyday/data/storage/secure_store.dart';

/// Most `/sync` pages one [GroupsRepository.syncAll] will fetch (G-R43).
const int kMaxSyncPages = 50;

/// `<origin>/api/health` for [baseUrl] (Q20).
String healthUrlFor(String baseUrl) {
  final uri = Uri.parse(baseUrl);
  return Uri(
    scheme: uri.scheme,
    host: uri.host,
    port: uri.hasPort ? uri.port : null,
    path: '/api/health',
  ).toString();
}

/// Name sent as `deviceName` on create and join when the app gives none.
String defaultDeviceName() => Platform.isIOS ? 'iPhone' : 'Android device';

const int kMaxNameLength = 120;
const int kMaxAddressLength = 400;
const int kMinCodeLength = 4;
const int kMaxCodeLength = 20;
const int kMaxDeviceNameLength = 60;

final RegExp _uuidPattern = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

/// Rejects a value outside the server limits before any request is sent.
String _limited(String field, String? value, int max, {int min = 1}) {
  final trimmed = value?.trim() ?? '';
  if (trimmed.length < min || trimmed.length > max) {
    throw AppFailure.badRequest(
      debugMessage: '$field must be $min-$max characters',
    );
  }
  return trimmed;
}

/// [GroupsRepository] over the NMD backend with dio.
class NmdGroupsRepository implements GroupsRepository {
  NmdGroupsRepository({
    required SecureStore secureStore,
    String baseUrl = AppEnv.nmdApiBaseUrl,
    String? healthUrl,
    HttpClientAdapter? httpClientAdapter,
    RetryPolicy retryPolicy = const RetryPolicy(),
    Random? random,
    Future<void> Function(Duration delay)? sleep,
    String Function()? newIdempotencyKey,
    String Function()? deviceName,
  }) : _tokens = GroupTokenStore(secureStore),
       _random = random,
       _deviceName = deviceName ?? defaultDeviceName,
       _healthUrl = healthUrl ?? healthUrlFor(baseUrl) {
    final deviceIds = DeviceIdStore(secureStore, random: random);
    _dio = createNmdDio(
      baseUrl: baseUrl,
      deviceId: deviceIds.get,
      tokenFor: _tokens.read,
      restore: _restoreForRequest,
      httpClientAdapter: httpClientAdapter,
      policy: retryPolicy,
      random: random,
      sleep: sleep,
      newIdempotencyKey: newIdempotencyKey,
    );
  }

  final GroupTokenStore _tokens;
  final Random? _random;
  final String Function() _deviceName;
  final String _healthUrl;
  late final Dio _dio;

  final SingleFlight<List<SharedGroup>> _restoreFlight = SingleFlight();
  final SingleFlight<Result<SyncOutcome, AppFailure>> _syncFlight =
      SingleFlight();

  /// Groups restored by a 401 recovery, waiting for the next [syncAll].
  final Map<String, SharedGroup> _pendingRestored = {};
  bool _restoredWhenEmpty = false;

  /// Releases the HTTP client.
  void close() => _dio.close(force: true);

  // -------------------------------------------------------------------------
  // Create, join, restore
  // -------------------------------------------------------------------------

  /// The identity the server requires on create and join: this device's name,
  /// trimmed to 60 characters.
  String _identityName() {
    final raw = _deviceName().trim();
    final name = raw.isEmpty ? defaultDeviceName() : raw;
    return name.length > kMaxDeviceNameLength
        ? name.substring(0, kMaxDeviceNameLength).trim()
        : name;
  }

  @override
  Future<Result<SharedGroup, AppFailure>> createGroup({required String name}) =>
      _guard(() async {
        final body = await _request(
          'POST',
          '/groups',
          data: {
            'name': _limited('name', name, kMaxNameLength),
            'deviceName': _identityName(),
          },
          noRestore: true,
        );
        return _storeNewGroup(body);
      });

  @override
  Future<Result<SharedGroup, AppFailure>> joinGroup({
    required String code,
    bool asViewer = false,
  }) => _guard(() async {
    final body = await _request(
      'POST',
      '/groups/join',
      data: {
        'code': _limited('code', code, kMaxCodeLength, min: kMinCodeLength),
        'asViewer': asViewer,
        'deviceName': _identityName(),
      },
      noRestore: true,
    );
    return _storeNewGroup(body);
  });

  /// Reads `{group, token}` (or the flat form), requires a token, stores it.
  Future<SharedGroup> _storeNewGroup(Object? body) async {
    final map = _asMap(body);
    final group = _groupFrom(map);
    final token = map['token'];
    if (group.id.isEmpty) {
      throw const FormatException('group without id');
    }
    if (token is! String || token.isEmpty) {
      throw const FormatException('answer without token');
    }
    await _tokens.write(group.id, token);
    return group;
  }

  @override
  Future<Result<List<SharedGroup>, AppFailure>> restore() =>
      _guard(_restoreShared);

  @override
  Future<Result<List<SharedGroup>, AppFailure>> restoreIfEmpty() =>
      _guard(() async {
        if (_restoredWhenEmpty) return const <SharedGroup>[];
        if ((await _tokens.readAll()).isNotEmpty) {
          return const <SharedGroup>[];
        }
        final groups = await _restoreShared();
        _restoredWhenEmpty = true;
        return groups;
      });

  Future<List<SharedGroup>> _restoreShared() =>
      _restoreFlight.run(_restoreRequest);

  /// Restore callback for the dio 401 recovery: shared with other restores,
  /// and the groups wait for the next [syncAll].
  Future<void> _restoreForRequest() async {
    final groups = await _restoreShared();
    for (final group in groups) {
      _pendingRestored[group.id] = group;
    }
  }

  Future<List<SharedGroup>> _restoreRequest() async {
    final body = await _request(
      'POST',
      '/groups/restore',
      data: const <String, dynamic>{},
      noRestore: true,
      noIdempotency: true,
    );
    final Object? list = switch (body) {
      null => const <Object?>[],
      List() => body,
      Map() =>
        body['memberships'] ??
            body['groups'] ??
            body['items'] ??
            const <Object?>[],
      _ => throw const FormatException('restore answer is not a list'),
    };
    if (list is! List) {
      throw const FormatException('restore groups is not a list');
    }
    final restored = <(SharedGroup, String)>[];
    for (final item in list) {
      final map = _asMap(item);
      final group = _groupFrom(map);
      final token = map['token'];
      if (group.id.isEmpty) throw const FormatException('group without id');
      if (token is! String || token.isEmpty) {
        throw const FormatException('restored group without token');
      }
      restored.add((group, token));
    }
    // Validated all rows first, so a bad answer stores nothing.
    for (final (group, token) in restored) {
      await _tokens.write(group.id, token);
    }
    return [for (final (group, _) in restored) group];
  }

  // -------------------------------------------------------------------------
  // Sync
  // -------------------------------------------------------------------------

  @override
  Future<Result<SyncResponse, AppFailure>> sync({String? cursor}) =>
      _guard(() async {
        final tokens = await _tokens.readAll();
        try {
          return await _syncPage(cursor, tokens);
        } catch (e) {
          final failure = mapGroupsError(e);
          if (failure is! UnauthorizedFailure) rethrow;
          await _restoreForRequest();
          return _syncPage(cursor, await _tokens.readAll());
        }
      });

  Future<SyncResponse> _syncPage(
    String? cursor,
    Map<String, String> tokens,
  ) async {
    final body = await _request(
      'POST',
      '/sync',
      data: {'tokens': tokens, 'cursor': ?cursor},
      noRestore: true,
      noIdempotency: true,
    );
    return SyncResponse.fromJson(_asMap(body));
  }

  /// Single-flight: a call made while another runs gets that run's result and
  /// its own [cursor] is ignored.
  @override
  Future<Result<SyncOutcome, AppFailure>> syncAll({String? cursor}) =>
      _syncFlight.run(() => _syncAll(cursor));

  Future<Result<SyncOutcome, AppFailure>> _syncAll(String? startCursor) async {
    var cursor = startCursor;
    final pages = <SyncResponse>[];
    var cursorWasReset = false;
    var resetUsed = false;
    var restoreUsed = false;
    AppFailure? failure;

    Map<String, String> tokens;
    try {
      tokens = await _tokens.readAll();
    } catch (e) {
      return Err(mapGroupsError(e));
    }
    if (tokens.isEmpty) {
      return Ok(SyncOutcome(cursor: cursor, restoredGroups: _drainRestored()));
    }

    while (true) {
      if (pages.length >= kMaxSyncPages) {
        failure = const AppFailure.server(debugMessage: 'sync page cap');
        break;
      }
      final SyncResponse page;
      try {
        page = await _syncPage(cursor, tokens);
      } catch (e) {
        final f = mapGroupsError(e);
        if (f is GoneFailure && !resetUsed && cursor != null) {
          resetUsed = true;
          cursorWasReset = true;
          cursor = null;
          continue;
        }
        if (f is UnauthorizedFailure && !restoreUsed) {
          restoreUsed = true;
          try {
            await _restoreForRequest();
            tokens = await _tokens.readAll();
            continue;
          } catch (restoreError) {
            failure = mapGroupsError(restoreError);
            break;
          }
        }
        failure = f;
        break;
      }
      pages.add(page);
      if (page.cursor != null) cursor = page.cursor;
      try {
        final removed = await _forgetRemovedGroups(page);
        if (removed.isNotEmpty) {
          tokens = {...tokens}..removeWhere((id, _) => removed.contains(id));
        }
      } catch (e) {
        failure = mapGroupsError(e);
        break;
      }
      if (!page.hasMore) break;
      if (page.cursor == null) {
        failure = const AppFailure.invalidResponse(
          debugMessage: 'hasMore without cursor',
        );
        break;
      }
    }

    final restored = _drainRestored();
    final progressed =
        pages.isNotEmpty || cursorWasReset || restored.isNotEmpty;
    if (failure != null && !progressed) return Err(failure);
    return Ok(
      SyncOutcome(
        cursor: cursor,
        pages: pages,
        restoredGroups: restored,
        cursorWasReset: cursorWasReset,
        failure: failure,
      ),
    );
  }

  List<SharedGroup> _drainRestored() {
    final groups = _pendingRestored.values.toList();
    _pendingRestored.clear();
    return groups;
  }

  /// Deletes the tokens of groups a page removed (G-R53), unless the same
  /// page upserts the group again (G-R47).
  /// Returns the ids whose tokens were removed.
  Future<Set<String>> _forgetRemovedGroups(SyncResponse page) async {
    final kept = {for (final g in page.groups) g.id};
    final removed = <String>{};
    for (final id in [...page.deletedGroupIds, ...page.revokedGroupIds]) {
      if (kept.contains(id)) continue;
      await _tokens.delete(id);
      removed.add(id);
    }
    return removed;
  }

  // -------------------------------------------------------------------------
  // Group
  // -------------------------------------------------------------------------

  @override
  Future<Result<SharedGroup, AppFailure>> updateGroup(
    String groupId, {
    String? name,
    bool rotateCode = false,
  }) => _guard(() async {
    final body = await _request(
      'PATCH',
      _group(groupId),
      groupId: groupId,
      data: {
        if (name != null) 'name': _limited('name', name, kMaxNameLength),
        if (rotateCode) 'rotateCode': true,
      },
    );
    return _groupFrom(_asMap(body));
  });

  @override
  Future<Result<void, AppFailure>> deleteGroup(String groupId) => _guard(
    () async {
      await _request('DELETE', _group(groupId), groupId: groupId, parse: false);
      await _forgetToken(groupId);
    },
  );

  @override
  Future<Result<void, AppFailure>> leaveGroup(String groupId) =>
      _guard(() async {
        await _request(
          'DELETE',
          '${_group(groupId)}/members/me',
          groupId: groupId,
          parse: false,
        );
        await _forgetToken(groupId);
      });

  /// The server already forgot the group; a stale token is harmless.
  Future<void> _forgetToken(String groupId) async {
    try {
      await _tokens.delete(groupId);
    } on SecureStoreException {
      // The group is gone on the server; nothing the user can act on.
    }
  }

  // -------------------------------------------------------------------------
  // Members
  // -------------------------------------------------------------------------

  @override
  Future<Result<List<GroupMember>, AppFailure>> listMembers(String groupId) =>
      _guard(() async {
        final body = await _request(
          'GET',
          '${_group(groupId)}/members',
          groupId: groupId,
        );
        final Object? list = switch (body) {
          null => const <Object?>[],
          List() => body,
          Map() => body['members'] ?? body['items'] ?? const <Object?>[],
          _ => throw const FormatException('members answer is not a list'),
        };
        if (list is! List) {
          throw const FormatException('members is not a list');
        }
        return [for (final item in list) GroupMember.fromJson(_asMap(item))];
      });

  @override
  Future<Result<GroupMember, AppFailure>> updateMyMember(
    String groupId, {
    String? deviceName,
    String? provider,
    String? idToken,
  }) => _guard(() async {
    final body = await _request(
      'PATCH',
      '${_group(groupId)}/members/me',
      groupId: groupId,
      data: {
        'deviceName': ?deviceName,
        'provider': ?provider,
        'idToken': ?idToken,
      },
    );
    return GroupMember.fromJson(_unwrap(body, 'member'));
  });

  @override
  Future<Result<void, AppFailure>> revokeMember(
    String groupId,
    String memberId,
  ) => _guard(() async {
    await _request(
      'DELETE',
      '${_group(groupId)}/members/${_seg(memberId)}',
      groupId: groupId,
      parse: false,
    );
  });

  // -------------------------------------------------------------------------
  // Places
  // -------------------------------------------------------------------------

  @override
  Future<Result<GroupPlace, AppFailure>> createPlace(
    String groupId, {
    String? id,
    required String name,
    required String address,
  }) => _guard(() async {
    final body = await _request(
      'POST',
      '${_group(groupId)}/places',
      groupId: groupId,
      data: {
        'id': _clientId(id),
        'name': _limited('name', name, kMaxNameLength),
        'address': _limited('address', address, kMaxAddressLength),
      },
    );
    return GroupPlace.fromJson(_unwrap(body, 'place'));
  });

  @override
  Future<Result<GroupPlace, AppFailure>> updatePlace(
    String groupId,
    String placeId, {
    String? name,
    String? address,
  }) => _guard(() async {
    final body = await _request(
      'PATCH',
      '${_group(groupId)}/places/${_seg(placeId)}',
      groupId: groupId,
      data: {
        if (name != null) 'name': _limited('name', name, kMaxNameLength),
        if (address != null)
          'address': _limited('address', address, kMaxAddressLength),
      },
    );
    return GroupPlace.fromJson(_unwrap(body, 'place'));
  });

  @override
  Future<Result<void, AppFailure>> deletePlace(
    String groupId,
    String placeId,
  ) => _guard(() async {
    await _request(
      'DELETE',
      '${_group(groupId)}/places/${_seg(placeId)}',
      groupId: groupId,
      parse: false,
    );
  });

  // -------------------------------------------------------------------------
  // Events
  // -------------------------------------------------------------------------

  @override
  Future<Result<GroupEvent, AppFailure>> createEvent(
    String groupId, {
    String? id,
    required String title,
    required String address,
    required DateTime startsAt,
    required DateTime endsAt,
  }) => _guard(() async {
    _checkSpan(startsAt, endsAt);
    final body = await _request(
      'POST',
      '${_group(groupId)}/events',
      groupId: groupId,
      data: {
        'id': _clientId(id),
        'title': _limited('title', title, kMaxNameLength),
        'address': _limited('address', address, kMaxAddressLength),
        'startsAt': formatUtcInstant(startsAt),
        'endsAt': formatUtcInstant(endsAt),
      },
    );
    return GroupEvent.fromJson(_unwrap(body, 'event'));
  });

  @override
  Future<Result<GroupEvent, AppFailure>> updateEvent(
    String groupId,
    String eventId, {
    String? title,
    String? address,
    DateTime? startsAt,
    DateTime? endsAt,
  }) => _guard(() async {
    if (startsAt != null && endsAt != null) _checkSpan(startsAt, endsAt);
    final body = await _request(
      'PATCH',
      '${_group(groupId)}/events/${_seg(eventId)}',
      groupId: groupId,
      data: {
        if (title != null) 'title': _limited('title', title, kMaxNameLength),
        if (address != null)
          'address': _limited('address', address, kMaxAddressLength),
        if (startsAt != null) 'startsAt': formatUtcInstant(startsAt),
        if (endsAt != null) 'endsAt': formatUtcInstant(endsAt),
      },
    );
    return GroupEvent.fromJson(_unwrap(body, 'event'));
  });

  @override
  Future<Result<void, AppFailure>> deleteEvent(
    String groupId,
    String eventId,
  ) => _guard(() async {
    await _request(
      'DELETE',
      '${_group(groupId)}/events/${_seg(eventId)}',
      groupId: groupId,
      parse: false,
    );
  });

  // -------------------------------------------------------------------------
  // Day sheet
  // -------------------------------------------------------------------------

  @override
  Future<Result<GroupDaySheet, AppFailure>> putDaySheet(
    String groupId,
    String date,
    List<String> eventIds,
  ) => _guard(() async {
    final body = await _request(
      'PUT',
      '${_group(groupId)}/daysheet/${_seg(date)}',
      groupId: groupId,
      data: {'eventIds': eventIds},
    );
    final sheet = GroupDaySheet.fromJson(_unwrap(body, 'daySheet', 'daysheet'));
    // The answer may omit what the request already said.
    return sheet.copyWith(
      groupId: sheet.groupId.isEmpty ? groupId : sheet.groupId,
      date: sheet.date.isEmpty ? date : sheet.date,
    );
  });

  // -------------------------------------------------------------------------
  // Health
  // -------------------------------------------------------------------------

  @override
  Future<bool> checkHealth() async {
    try {
      final response = await _dio.get<String>(
        _healthUrl,
        options: Options(
          extra: {kNoRetryExtra: true},
          validateStatus: (_) => true,
        ),
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // -------------------------------------------------------------------------
  // Plumbing
  // -------------------------------------------------------------------------

  Future<Result<T, AppFailure>> _guard<T>(Future<T> Function() action) async {
    try {
      return Ok(await action());
    } catch (e) {
      return Err(mapGroupsError(e));
    }
  }

  /// Sends a request and returns the decoded JSON body (null when empty).
  /// With [parse] false the body is ignored (calls that only need the status).
  Future<Object?> _request(
    String method,
    String path, {
    Object? data,
    String? groupId,
    bool noRestore = false,
    bool noIdempotency = false,
    bool parse = true,
  }) async {
    final response = await _dio.request<String>(
      path,
      data: data,
      options: Options(
        method: method,
        extra: {
          'nmd.groupId': ?groupId,
          if (noRestore) kNoRestoreExtra: true,
          if (noIdempotency) kNoIdempotencyKeyExtra: true,
        },
      ),
    );
    if (!parse) return null;
    final text = response.data;
    if (text == null || text.trim().isEmpty) return null;
    return jsonDecode(text);
  }

  /// A client id for a create: the given one (must be a UUID) or a new UUID v4,
  /// so a retried create after a timeout cannot make a duplicate.
  String _clientId(String? id) {
    if (id == null) return uuidV4(_random);
    if (!_uuidPattern.hasMatch(id)) {
      throw const AppFailure.badRequest(debugMessage: 'id must be a UUID');
    }
    return id;
  }

  static void _checkSpan(DateTime startsAt, DateTime endsAt) {
    if (endsAt.isBefore(startsAt)) {
      throw const AppFailure.badRequest(debugMessage: 'endsAt before startsAt');
    }
  }

  static String _seg(String value) => Uri.encodeComponent(value);

  static String _group(String groupId) => '/groups/${_seg(groupId)}';

  static Map<String, dynamic> _asMap(Object? value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const FormatException('expected a JSON object');
  }

  /// `{key: {...}}` (also [altKey]) or the flat object.
  static Map<String, dynamic> _unwrap(
    Object? body,
    String key, [
    String? altKey,
  ]) {
    final map = _asMap(body);
    for (final k in [key, ?altKey]) {
      final inner = map[k];
      if (inner is Map) return Map<String, dynamic>.from(inner);
    }
    return map;
  }

  /// A group from `{group: {...}, changeSeq}` or the flat form. A top-level
  /// `changeSeq` wins over the group's.
  static SharedGroup _groupFrom(Map<String, dynamic> map) {
    final group = SharedGroup.fromJson(_unwrap(map, 'group'));
    final seq = readCamelOrSnake(map, 'changeSeq');
    final parsed = seq is num
        ? seq.toInt()
        : (seq is String ? int.tryParse(seq) : null);
    return parsed == null ? group : group.copyWith(changeSeq: parsed);
  }
}

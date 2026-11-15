import 'dart:convert';
import 'dart:io';

import '../models/group_models.dart';

class NmdApiClient {
  final String baseUrl;
  final String healthUrl;
  final String deviceId;
  final HttpClient _client;
  final bool _ownsClient;

  NmdApiClient({
    required this.deviceId,
    this.baseUrl = 'https://fenna.tech/api/nmd',
    this.healthUrl = 'https://fenna.tech/api/health',
    HttpClient? httpClient,
  })  : assert(
          deviceId.length >= 8 && deviceId.length <= 128,
          'deviceId must be between 8 and 128 characters',
        ),
        _client = httpClient ?? HttpClient(),
        _ownsClient = httpClient == null;

  void close({bool force = false}) {
    if (_ownsClient) {
      _client.close(force: force);
    }
  }

  Future<bool> checkHealth() async {
    try {
      final uri = Uri.parse(healthUrl);
      final request = await _client.getUrl(uri);
      final response = await request.close();
      await response.drain<void>();
      return response.statusCode == HttpStatus.ok;
    } catch (_) {
      return false;
    }
  }

  Future<dynamic> _send({
    required String method,
    required String path,
    String? token,
    String? idempotencyKey,
    Object? body,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final request = await _client.openUrl(method, uri);

    request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
    request.headers.set('X-Device-Id', deviceId);

    if (token != null && token.isNotEmpty) {
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    }

    if (idempotencyKey != null &&
        idempotencyKey.isNotEmpty &&
        method.toUpperCase() != 'GET') {
      request.headers.set('Idempotency-Key', idempotencyKey);
    }

    if (body != null) {
      final encoded = utf8.encode(jsonEncode(body));
      request.contentLength = encoded.length;
      request.add(encoded);
    }

    final response = await request.close();
    final responseText = await utf8.decodeStream(response);

    if (response.statusCode >= 400) {
      if (responseText.isNotEmpty) {
        try {
          final decoded = jsonDecode(responseText);
          if (decoded is Map<String, dynamic>) {
            throw NmdApiException.fromJson(response.statusCode, decoded);
          }
        } on FormatException {
          // Fall through to generic error
        }
      }
      throw NmdApiException(
        statusCode: response.statusCode,
        code: NmdApiException.statusCodeToCode(response.statusCode),
        message: response.reasonPhrase.isNotEmpty
            ? response.reasonPhrase
            : 'HTTP ${response.statusCode}',
      );
    }

    if (responseText.isEmpty) {
      return null;
    }

    try {
      return jsonDecode(responseText);
    } on FormatException {
      return responseText;
    }
  }

  int _parseChangeSeq(dynamic response) {
    if (response is Map<String, dynamic>) {
      final seq = response['changeSeq'] ?? response['change_seq'];
      if (seq is num) {
        return seq.toInt();
      }
    } else if (response is num) {
      return response.toInt();
    }
    return 0;
  }

  int _extractChangeSeq(Map<String, dynamic> map, [int fallback = 0]) {
    final seq = map['changeSeq'] ?? map['change_seq'];
    if (seq is num) {
      return seq.toInt();
    }
    return fallback;
  }

  Future<({SharedGroup group, String token, int changeSeq})> createGroup({
    required String name,
    String? deviceName,
    String? provider,
    String? idToken,
    String? idempotencyKey,
  }) async {
    final body = <String, dynamic>{'name': name};
    if (deviceName != null) body['deviceName'] = deviceName;
    if (provider != null) body['provider'] = provider;
    if (idToken != null) body['idToken'] = idToken;

    final response = await _send(
      method: 'POST',
      path: '/groups',
      idempotencyKey: idempotencyKey,
      body: body,
    );

    final map =
        response is Map<String, dynamic> ? response : <String, dynamic>{};
    final groupJson = map['group'] is Map<String, dynamic>
        ? map['group'] as Map<String, dynamic>
        : map;
    final group = SharedGroup.fromJson(groupJson);
    final token = (map['token'] as String?) ?? '';
    final changeSeq = _extractChangeSeq(map, group.changeSeq);

    return (group: group, token: token, changeSeq: changeSeq);
  }

  Future<({SharedGroup group, String token, int changeSeq})> joinGroup({
    required String code,
    bool asViewer = false,
    String? deviceName,
    String? provider,
    String? idToken,
    String? idempotencyKey,
  }) async {
    final body = <String, dynamic>{
      'code': code,
      'asViewer': asViewer,
    };
    if (deviceName != null) body['deviceName'] = deviceName;
    if (provider != null) body['provider'] = provider;
    if (idToken != null) body['idToken'] = idToken;

    final response = await _send(
      method: 'POST',
      path: '/groups/join',
      idempotencyKey: idempotencyKey,
      body: body,
    );

    final map =
        response is Map<String, dynamic> ? response : <String, dynamic>{};
    final groupJson = map['group'] is Map<String, dynamic>
        ? map['group'] as Map<String, dynamic>
        : map;
    final group = SharedGroup.fromJson(groupJson);
    final token = (map['token'] as String?) ?? '';
    final changeSeq = _extractChangeSeq(map, group.changeSeq);

    return (group: group, token: token, changeSeq: changeSeq);
  }

  Future<List<({SharedGroup group, String token})>> restoreTokens() async {
    final response = await _send(
      method: 'POST',
      path: '/groups/restore',
      body: const <String, dynamic>{},
    );

    final List<dynamic> list;
    if (response is List) {
      list = response;
    } else if (response is Map<String, dynamic>) {
      list = (response['groups'] ?? response['items'] ?? const <dynamic>[])
          as List<dynamic>;
    } else {
      list = const [];
    }

    return list.whereType<Map<String, dynamic>>().map((item) {
      final groupJson = item['group'] is Map<String, dynamic>
        ? item['group'] as Map<String, dynamic>
        : item;
      final group = SharedGroup.fromJson(groupJson);
      final token = (item['token'] as String?) ?? '';
      return (group: group, token: token);
    }).toList();
  }

  Future<SyncResponse> sync({
    String? cursor,
    required Map<String, String> tokens,
  }) async {
    final body = <String, dynamic>{'tokens': tokens};
    if (cursor != null) body['cursor'] = cursor;

    final response = await _send(
      method: 'POST',
      path: '/sync',
      body: body,
    );

    if (response is Map<String, dynamic>) {
      return SyncResponse.fromJson(response);
    }
    return const SyncResponse();
  }

  Future<({SharedGroup group, int changeSeq})> updateGroup(
    String groupId,
    String token, {
    String? name,
    bool? rotateCode,
    String? idempotencyKey,
  }) async {
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (rotateCode != null) body['rotateCode'] = rotateCode;

    final response = await _send(
      method: 'PATCH',
      path: '/groups/$groupId',
      token: token,
      idempotencyKey: idempotencyKey,
      body: body,
    );

    final map =
        response is Map<String, dynamic> ? response : <String, dynamic>{};
    final groupJson = map['group'] is Map<String, dynamic>
        ? map['group'] as Map<String, dynamic>
        : map;
    final group = SharedGroup.fromJson(groupJson);
    final changeSeq = _extractChangeSeq(map, group.changeSeq);

    return (group: group, changeSeq: changeSeq);
  }

  Future<int> deleteGroup(
    String groupId,
    String token, {
    String? idempotencyKey,
  }) async {
    final response = await _send(
      method: 'DELETE',
      path: '/groups/$groupId',
      token: token,
      idempotencyKey: idempotencyKey,
    );
    return _parseChangeSeq(response);
  }

  Future<int> leaveGroup(
    String groupId,
    String token, {
    String? idempotencyKey,
  }) async {
    final response = await _send(
      method: 'DELETE',
      path: '/groups/$groupId/members/me',
      token: token,
      idempotencyKey: idempotencyKey,
    );
    return _parseChangeSeq(response);
  }

  Future<GroupMember> updateMyMember(
    String groupId,
    String token, {
    String? deviceName,
    String? provider,
    String? idToken,
  }) async {
    final body = <String, dynamic>{};
    if (deviceName != null) body['deviceName'] = deviceName;
    if (provider != null) body['provider'] = provider;
    if (idToken != null) body['idToken'] = idToken;

    final response = await _send(
      method: 'PATCH',
      path: '/groups/$groupId/members/me',
      token: token,
      body: body,
    );

    final map =
        response is Map<String, dynamic> ? response : <String, dynamic>{};
    final memberJson = map['member'] is Map<String, dynamic>
        ? map['member'] as Map<String, dynamic>
        : map;
    return GroupMember.fromJson(memberJson);
  }

  Future<List<GroupMember>> listMembers(
    String groupId,
    String token,
  ) async {
    final response = await _send(
      method: 'GET',
      path: '/groups/$groupId/members',
      token: token,
    );

    final List<dynamic> list;
    if (response is List) {
      list = response;
    } else if (response is Map<String, dynamic>) {
      list = (response['members'] ?? response['items'] ?? const <dynamic>[])
          as List<dynamic>;
    } else {
      list = const [];
    }

    return list
        .whereType<Map<String, dynamic>>()
        .map(GroupMember.fromJson)
        .toList();
  }

  Future<int> revokeMember(
    String groupId,
    String token,
    String memberId,
  ) async {
    final response = await _send(
      method: 'DELETE',
      path: '/groups/$groupId/members/$memberId',
      token: token,
    );
    return _parseChangeSeq(response);
  }

  Future<({GroupPlace place, int changeSeq})> createPlace(
    String groupId,
    String token, {
    String? id,
    required String name,
    required String address,
    String? idempotencyKey,
  }) async {
    final body = <String, dynamic>{
      'name': name,
      'address': address,
    };
    if (id != null) body['id'] = id;

    final response = await _send(
      method: 'POST',
      path: '/groups/$groupId/places',
      token: token,
      idempotencyKey: idempotencyKey,
      body: body,
    );

    final map =
        response is Map<String, dynamic> ? response : <String, dynamic>{};
    final placeJson = map['place'] is Map<String, dynamic>
        ? map['place'] as Map<String, dynamic>
        : map;
    final place = GroupPlace.fromJson(placeJson);
    final changeSeq = _extractChangeSeq(map);

    return (place: place, changeSeq: changeSeq);
  }

  Future<({GroupPlace place, int changeSeq})> updatePlace(
    String groupId,
    String token,
    String placeId, {
    String? name,
    String? address,
    String? idempotencyKey,
  }) async {
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (address != null) body['address'] = address;

    final response = await _send(
      method: 'PATCH',
      path: '/groups/$groupId/places/$placeId',
      token: token,
      idempotencyKey: idempotencyKey,
      body: body,
    );

    final map =
        response is Map<String, dynamic> ? response : <String, dynamic>{};
    final placeJson = map['place'] is Map<String, dynamic>
        ? map['place'] as Map<String, dynamic>
        : map;
    final place = GroupPlace.fromJson(placeJson);
    final changeSeq = _extractChangeSeq(map);

    return (place: place, changeSeq: changeSeq);
  }

  Future<int> deletePlace(
    String groupId,
    String token,
    String placeId,
  ) async {
    final response = await _send(
      method: 'DELETE',
      path: '/groups/$groupId/places/$placeId',
      token: token,
    );
    return _parseChangeSeq(response);
  }

  Future<({GroupEvent event, int changeSeq})> createEvent(
    String groupId,
    String token, {
    String? id,
    required String title,
    required String address,
    required DateTime startsAt,
    required DateTime endsAt,
    String? idempotencyKey,
  }) async {
    final body = <String, dynamic>{
      'title': title,
      'address': address,
      'startsAt': startsAt.toIso8601String(),
      'endsAt': endsAt.toIso8601String(),
    };
    if (id != null) body['id'] = id;

    final response = await _send(
      method: 'POST',
      path: '/groups/$groupId/events',
      token: token,
      idempotencyKey: idempotencyKey,
      body: body,
    );

    final map =
        response is Map<String, dynamic> ? response : <String, dynamic>{};
    final eventJson = map['event'] is Map<String, dynamic>
        ? map['event'] as Map<String, dynamic>
        : map;
    final event = GroupEvent.fromJson(eventJson);
    final changeSeq = _extractChangeSeq(map);

    return (event: event, changeSeq: changeSeq);
  }

  Future<({GroupEvent event, int changeSeq})> updateEvent(
    String groupId,
    String token,
    String eventId, {
    String? title,
    String? address,
    DateTime? startsAt,
    DateTime? endsAt,
    String? idempotencyKey,
  }) async {
    final body = <String, dynamic>{};
    if (title != null) body['title'] = title;
    if (address != null) body['address'] = address;
    if (startsAt != null) body['startsAt'] = startsAt.toIso8601String();
    if (endsAt != null) body['endsAt'] = endsAt.toIso8601String();

    final response = await _send(
      method: 'PATCH',
      path: '/groups/$groupId/events/$eventId',
      token: token,
      idempotencyKey: idempotencyKey,
      body: body,
    );

    final map =
        response is Map<String, dynamic> ? response : <String, dynamic>{};
    final eventJson = map['event'] is Map<String, dynamic>
        ? map['event'] as Map<String, dynamic>
        : map;
    final event = GroupEvent.fromJson(eventJson);
    final changeSeq = _extractChangeSeq(map);

    return (event: event, changeSeq: changeSeq);
  }

  Future<int> deleteEvent(
    String groupId,
    String token,
    String eventId,
  ) async {
    final response = await _send(
      method: 'DELETE',
      path: '/groups/$groupId/events/$eventId',
      token: token,
    );
    return _parseChangeSeq(response);
  }

  Future<({GroupDaySheet daySheet, int changeSeq})> putDaySheet(
    String groupId,
    String token,
    String date,
    List<String> eventIds, {
    String? idempotencyKey,
  }) async {
    final response = await _send(
      method: 'PUT',
      path: '/groups/$groupId/daysheet/$date',
      token: token,
      idempotencyKey: idempotencyKey,
      body: {
        'eventIds': eventIds,
      },
    );

    final map =
        response is Map<String, dynamic> ? response : <String, dynamic>{};
    final sheetJson = map['daySheet'] is Map<String, dynamic>
        ? map['daySheet'] as Map<String, dynamic>
        : (map['daysheet'] is Map<String, dynamic>
            ? map['daysheet'] as Map<String, dynamic>
            : map);
    final daySheet = GroupDaySheet.fromJson(sheetJson);
    final changeSeq = _extractChangeSeq(map);

    return (daySheet: daySheet, changeSeq: changeSeq);
  }
}

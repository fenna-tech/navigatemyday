import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/features/groups/controllers/groups_controller.dart';
import 'package:navigatemyday/features/groups/data/nmd_api_client.dart';
import 'package:navigatemyday/features/groups/models/group_models.dart';

void main() {
  group('NmdApiClient HTTP Contract Tests', () {
    const testDeviceId = 'test-device-uuid-12345';
    late HttpServer server;
    late NmdApiClient apiClient;
    late Future<void> Function(HttpRequest request) requestHandler;

    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      apiClient = NmdApiClient(
        deviceId: testDeviceId,
        baseUrl: 'http://127.0.0.1:${server.port}',
        healthUrl: 'http://127.0.0.1:${server.port}/health',
      );
      server.listen((request) async {
        try {
          await requestHandler(request);
        } catch (e) {
          request.response.statusCode = HttpStatus.internalServerError;
          await request.response.close();
        }
      });
    });

    tearDown(() async {
      apiClient.close(force: true);
      await server.close(force: true);
    });

    test('createGroup: sends POST /groups, X-Device-Id header, Content-Type: application/json, and does NOT include deviceId in JSON body', () async {
      late String method;
      late String path;
      late String? deviceIdHeader;
      late String? contentTypeHeader;
      late Map<String, dynamic> requestBody;

      requestHandler = (request) async {
        method = request.method;
        path = request.uri.path;
        deviceIdHeader = request.headers.value('X-Device-Id');
        contentTypeHeader = request.headers.value(
          HttpHeaders.contentTypeHeader,
        );
        final rawText = await utf8.decodeStream(request);
        requestBody = jsonDecode(rawText) as Map<String, dynamic>;

        request.response.statusCode = HttpStatus.ok;
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode({
            'group': {
              'id': 'group_created_1',
              'name': 'Family Care Team',
              'joinCode': 'ABC999',
              'role': 'owner',
              'memberCount': 1,
              'changeSeq': 1,
            },
            'token': 'tok_owner_123',
            'changeSeq': 1,
          }),
        );
        await request.response.close();
      };

      final result = await apiClient.createGroup(name: 'Family Care Team');

      expect(method, 'POST');
      expect(path, '/groups');
      expect(deviceIdHeader, testDeviceId);
      expect(contentTypeHeader, contains('application/json'));
      expect(requestBody.containsKey('deviceId'), isFalse);
      expect(requestBody['name'], 'Family Care Team');
      expect(result.group.id, 'group_created_1');
      expect(result.group.name, 'Family Care Team');
      expect(result.group.role, GroupRole.owner);
      expect(result.token, 'tok_owner_123');
      expect(result.changeSeq, 1);
    });

    test('joinGroup: sends POST /groups/join with code and asViewer', () async {
      late String method;
      late String path;
      late Map<String, dynamic> requestBody;

      requestHandler = (request) async {
        method = request.method;
        path = request.uri.path;
        final rawText = await utf8.decodeStream(request);
        requestBody = jsonDecode(rawText) as Map<String, dynamic>;

        request.response.statusCode = HttpStatus.ok;
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode({
            'group': {
              'id': 'group_joined_2',
              'name': 'Shared Circle',
              'joinCode': 'JOIN77',
              'role': 'viewer',
              'memberCount': 2,
              'changeSeq': 5,
            },
            'token': 'tok_viewer_456',
            'changeSeq': 5,
          }),
        );
        await request.response.close();
      };

      final result = await apiClient.joinGroup(code: 'JOIN77', asViewer: true);

      expect(method, 'POST');
      expect(path, '/groups/join');
      expect(requestBody['code'], 'JOIN77');
      expect(requestBody['asViewer'], isTrue);
      expect(result.group.id, 'group_joined_2');
      expect(result.group.role, GroupRole.viewer);
      expect(result.token, 'tok_viewer_456');
      expect(result.changeSeq, 5);
    });

    test('sync: sends POST /sync with cursor and tokens', () async {
      late String method;
      late String path;
      late Map<String, dynamic> requestBody;

      requestHandler = (request) async {
        method = request.method;
        path = request.uri.path;
        final rawText = await utf8.decodeStream(request);
        requestBody = jsonDecode(rawText) as Map<String, dynamic>;

        request.response.statusCode = HttpStatus.ok;
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode({
            'cursor': 'cursor_page_2',
            'hasMore': false,
            'groups': [],
          }),
        );
        await request.response.close();
      };

      final response = await apiClient.sync(
        cursor: 'cursor_page_1',
        tokens: {'grp_a': 'tok_a'},
      );

      expect(method, 'POST');
      expect(path, '/sync');
      expect(requestBody['cursor'], 'cursor_page_1');
      expect(requestBody['tokens'], {'grp_a': 'tok_a'});
      expect(response.cursor, 'cursor_page_2');
      expect(response.hasMore, isFalse);
    });

    test('sync: when server returns 410 {"error":"cursor expired","code":"gone"}, GroupsController.syncAll() resets cursor = null and resyncs cleanly', () async {
      final recordedRequests = <Map<String, dynamic>>[];
      int syncCallCount = 0;

      requestHandler = (request) async {
        expect(request.method, 'POST');
        expect(request.uri.path, '/sync');
        final rawText = await utf8.decodeStream(request);
        final body = jsonDecode(rawText) as Map<String, dynamic>;
        recordedRequests.add(body);
        syncCallCount++;

        if (syncCallCount == 1) {
          // Initial sync call to establish an existing cursor
          request.response.statusCode = HttpStatus.ok;
          request.response.headers.contentType = ContentType.json;
          request.response.write(
            jsonEncode({
              'cursor': 'expired_cursor_token',
              'hasMore': false,
              'groups': [],
            }),
          );
          await request.response.close();
        } else if (syncCallCount == 2) {
          // Server responds with 410 cursor expired
          request.response.statusCode = HttpStatus.gone;
          request.response.headers.contentType = ContentType.json;
          request.response.write(
            jsonEncode({'error': 'cursor expired', 'code': 'gone'}),
          );
          await request.response.close();
        } else if (syncCallCount == 3) {
          // Clean resync with cursor reset to null
          request.response.statusCode = HttpStatus.ok;
          request.response.headers.contentType = ContentType.json;
          request.response.write(
            jsonEncode({
              'cursor': 'fresh_clean_cursor_3',
              'hasMore': false,
              'groups': [],
            }),
          );
          await request.response.close();
        }
      };

      final controller = GroupsController(apiClient: apiClient);
      addTearDown(() => controller.dispose());

      // Step 1: Initial sync sets cursor to 'expired_cursor_token'
      await controller.syncAll();
      expect(controller.cursor, 'expired_cursor_token');
      expect(recordedRequests[0]['cursor'], isNull);

      // Step 2: Next sync sends the cursor; server returns 410.
      // GroupsController catches 410, resets cursor = null, and resyncs cleanly.
      await controller.syncAll();

      expect(syncCallCount, 3);
      // The second request sent the expired cursor:
      expect(recordedRequests[1]['cursor'], 'expired_cursor_token');
      // The third request resynced cleanly with cursor = null (omitted from body):
      expect(recordedRequests[2].containsKey('cursor'), isFalse);
      expect(recordedRequests[2]['tokens'], isNotNull);
      // Controller has the updated cursor and no error:
      expect(controller.cursor, 'fresh_clean_cursor_3');
      expect(controller.error, isNull);
      expect(controller.isLoading, isFalse);
    });

    test('leaveGroup: sends DELETE /groups/:id/members/me with Authorization: Bearer <token>', () async {
      late String method;
      late String path;
      late String? authHeader;

      requestHandler = (request) async {
        method = request.method;
        path = request.uri.path;
        authHeader = request.headers.value(HttpHeaders.authorizationHeader);

        request.response.statusCode = HttpStatus.ok;
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode({'changeSeq': 12}));
        await request.response.close();
      };

      final changeSeq = await apiClient.leaveGroup(
        'group_leave_99',
        'token_member_secret',
      );

      expect(method, 'DELETE');
      expect(path, '/groups/group_leave_99/members/me');
      expect(authHeader, 'Bearer token_member_secret');
      expect(changeSeq, 12);
    });

    test(
      'putDaySheet: sends PUT /groups/:id/daysheet/2026-11-14 with eventIds',
      () async {
        late String method;
        late String path;
        late String? authHeader;
        late Map<String, dynamic> requestBody;

        requestHandler = (request) async {
          method = request.method;
          path = request.uri.path;
          authHeader = request.headers.value(HttpHeaders.authorizationHeader);
          final rawText = await utf8.decodeStream(request);
          requestBody = jsonDecode(rawText) as Map<String, dynamic>;

          request.response.statusCode = HttpStatus.ok;
          request.response.headers.contentType = ContentType.json;
          request.response.write(
            jsonEncode({
              'daySheet': {
                'groupId': 'group_sheet_1',
                'date': '2026-11-14',
                'eventIds': ['event_alpha', 'event_beta'],
              },
              'changeSeq': 6,
            }),
          );
          await request.response.close();
        };

        final result = await apiClient.putDaySheet(
          'group_sheet_1',
          'token_sheet_auth',
          '2026-11-14',
          ['event_alpha', 'event_beta'],
        );

        expect(method, 'PUT');
        expect(path, '/groups/group_sheet_1/daysheet/2026-11-14');
        expect(authHeader, 'Bearer token_sheet_auth');
        expect(requestBody['eventIds'], ['event_alpha', 'event_beta']);
        expect(result.daySheet.groupId, 'group_sheet_1');
        expect(result.daySheet.date, '2026-11-14');
        expect(result.daySheet.eventIds, ['event_alpha', 'event_beta']);
        expect(result.changeSeq, 6);
      },
    );

    test(
      'checkHealth: sends GET to healthUrl and returns true for {"ok": true}',
      () async {
        late String method;
        late String path;

        requestHandler = (request) async {
          method = request.method;
          path = request.uri.path;

          request.response.statusCode = HttpStatus.ok;
          request.response.headers.contentType = ContentType.json;
          request.response.write(jsonEncode({'ok': true}));
          await request.response.close();
        };

        final isHealthy = await apiClient.checkHealth();

        expect(method, 'GET');
        expect(path, '/health');
        expect(isHealthy, isTrue);
      },
    );

    test('checkHealth: returns false on HTTP error status', () async {
      requestHandler = (request) async {
        request.response.statusCode = HttpStatus.internalServerError;
        await request.response.close();
      };

      final isHealthy = await apiClient.checkHealth();

      expect(isHealthy, isFalse);
    });
  });
}

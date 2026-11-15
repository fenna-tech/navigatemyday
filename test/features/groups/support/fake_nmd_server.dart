import 'dart:convert';
import 'dart:io';

import 'package:navigatemyday/features/groups/data/nmd_api_client.dart';

/// One request received by [FakeNmdServer].
class RecordedRequest {
  RecordedRequest({
    required this.method,
    required this.path,
    required this.headers,
    required this.body,
  });

  final String method;
  final String path;
  final HttpHeaders headers;
  final Map<String, dynamic>? body;

  String? header(String name) => headers.value(name);
}

/// A canned response.
class FakeResponse {
  const FakeResponse(this.status, [this.json]);

  final int status;
  final Object? json;
}

/// Local loopback HTTP server for Groups tests (no real network).
/// Set [handler] per test; every request is appended to [requests].
class FakeNmdServer {
  FakeNmdServer._(this._server);

  static const deviceId = 'test-device-uuid-12345';

  final HttpServer _server;
  final List<RecordedRequest> requests = [];
  FakeResponse Function(RecordedRequest request, int index) handler = (
    request,
    index,
  ) => const FakeResponse(200, <String, dynamic>{});

  static Future<FakeNmdServer> start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final fake = FakeNmdServer._(server);
    server.listen(fake._handle);
    return fake;
  }

  Future<void> _handle(HttpRequest request) async {
    final text = await utf8.decodeStream(request);
    final body = text.isEmpty
        ? null
        : jsonDecode(text) as Map<String, dynamic>?;
    final recorded = RecordedRequest(
      method: request.method,
      path: request.uri.path,
      headers: request.headers,
      body: body,
    );
    requests.add(recorded);
    final response = handler(recorded, requests.length - 1);
    request.response.statusCode = response.status;
    request.response.headers.contentType = ContentType.json;
    if (response.json != null) {
      request.response.write(
        response.json is String ? response.json : jsonEncode(response.json),
      );
    }
    await request.response.close();
  }

  NmdApiClient newClient() => NmdApiClient(
    deviceId: deviceId,
    baseUrl: 'http://127.0.0.1:${_server.port}',
    healthUrl: 'http://127.0.0.1:${_server.port}/health',
  );

  Future<void> close() => _server.close(force: true);
}

Map<String, dynamic> groupJson(
  String id, {
  String name = 'Group',
  String code = 'ABC123',
  String role = 'owner',
  int memberCount = 1,
  int changeSeq = 1,
}) => {
  'id': id,
  'name': name,
  'joinCode': code,
  'role': role,
  'memberCount': memberCount,
  'changeSeq': changeSeq,
};

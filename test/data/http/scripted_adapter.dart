import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// One request captured by [ScriptedAdapter].
class SentRequest {
  SentRequest(this.method, this.uri, this.headers, this.body);

  final String method;
  final Uri uri;
  final Map<String, dynamic> headers;
  final Object? body;

  String? header(String name) {
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == name.toLowerCase()) {
        return entry.value?.toString();
      }
    }
    return null;
  }
}

/// A canned reply: a response, or a thrown [DioException] type.
class Reply {
  const Reply(this.status, [this.body = '', this.headers = const {}])
    : connectionError = false;

  const Reply.connectionError()
    : status = 0,
      body = '',
      headers = const {},
      connectionError = true;

  final int status;
  final String body;
  final Map<String, String> headers;
  final bool connectionError;
}

/// dio adapter that answers from a script, without any network.
class ScriptedAdapter implements HttpClientAdapter {
  ScriptedAdapter(this.script);

  final Reply Function(SentRequest request, int index) script;
  final List<SentRequest> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final sent = SentRequest(
      options.method,
      options.uri,
      Map.of(options.headers),
      options.data,
    );
    requests.add(sent);
    final reply = script(sent, requests.length - 1);
    if (reply.connectionError) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'scripted',
      );
    }
    return ResponseBody.fromString(
      reply.body,
      reply.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        for (final e in reply.headers.entries) e.key: [e.value],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

String jsonBody(Object? value) => jsonEncode(value);

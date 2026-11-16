import 'dart:convert';
import 'dart:io' show HttpDate;

import 'package:dio/dio.dart';
import 'package:navigatemyday/data/eta/route_time_source.dart';
import 'package:navigatemyday/data/http/nmd_dio.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';

/// Route times from the fenna.tech ETA proxy (`GET {base}/eta`, backed by
/// OpenRouteService; see `docs/integrations/eta-proxy.md`). Android only; it
/// has no traffic data.
///
/// Pass the app's NMD [Dio] (`createNmdDio`). The request carries no
/// `kGroupIdExtra`, so it gets `X-Device-Id` only: no group token and no 401
/// restore. Transient retries are switched off per request, because this
/// source backs off on its own via [backoffUntil].
class OrsRouteTimeSource implements RouteTimeSource {
  OrsRouteTimeSource(this._dio, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final Dio _dio;
  final DateTime Function() _now;

  /// Used when a 429/503 has no usable `Retry-After`.
  static const Duration defaultBackoff = Duration(seconds: 60);

  /// Upper bound on a server-requested wait.
  static const Duration maxBackoff = Duration(minutes: 10);

  static const Duration _timeout = Duration(seconds: 8);

  DateTime? _backoffUntil;

  /// While the clock is before this, no requests are made. Null when the
  /// proxy has not asked us to slow down.
  DateTime? get backoffUntil => _backoffUntil;

  @override
  Future<int?> minutes({
    required GeoPoint from,
    required GeoPoint to,
    required TravelMode mode,
  }) async {
    final modeName = switch (mode) {
      TravelMode.driving => 'driving',
      TravelMode.walking => 'walking',
      TravelMode.cycling => 'cycling',
      TravelMode.transit => null,
    };
    if (modeName == null) return null;

    final until = _backoffUntil;
    if (until != null) {
      if (_now().isBefore(until)) return null;
      _backoffUntil = null;
    }

    try {
      final response = await _dio.get<Object?>(
        '/eta',
        queryParameters: {
          'from': _point(from),
          'to': _point(to),
          'mode': modeName,
        },
        options: Options(
          responseType: ResponseType.plain,
          sendTimeout: _timeout,
          receiveTimeout: _timeout,
          validateStatus: (_) => true,
          extra: {kNoRetryExtra: true},
        ),
      );
      final status = response.statusCode;
      if (status == 429 || status == 503) {
        _backoffUntil = _now().add(_retryAfter(response));
        return null;
      }
      if (status != 200) return null;
      return _parseMinutes(response.data);
    } on Object {
      // DioException, timeouts, and anything unexpected: no estimate.
      return null;
    }
  }

  static String _point(GeoPoint p) =>
      '${_round6(p.latitude)},${_round6(p.longitude)}';

  static String _round6(double v) => v.toStringAsFixed(6);

  Duration _retryAfter(Response<Object?> response) {
    final raw = response.headers.value('retry-after')?.trim();
    if (raw == null || raw.isEmpty) return defaultBackoff;
    Duration? wait;
    final seconds = int.tryParse(raw);
    if (seconds != null) {
      wait = Duration(seconds: seconds);
    } else {
      try {
        wait = HttpDate.parse(raw).difference(_now());
      } on Exception {
        return defaultBackoff;
      }
    }
    if (wait.isNegative) return Duration.zero;
    return wait > maxBackoff ? maxBackoff : wait;
  }

  static int? _parseMinutes(Object? data) {
    final Object? body;
    if (data is String) {
      body = jsonDecode(data);
    } else {
      body = data;
    }
    if (body is! Map) return null;
    final minutes = body['minutes'];
    if (minutes is int && minutes >= 0) return minutes;
    if (minutes is double && minutes.isFinite && minutes >= 0) {
      return minutes.ceil();
    }
    return null;
  }
}

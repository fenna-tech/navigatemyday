import 'dart:math';

import 'package:dio/dio.dart';
import 'package:navigatemyday/core/config/app_env.dart';
import 'package:navigatemyday/data/calendars/microsoft/graph_event_mapper.dart';
import 'package:navigatemyday/data/calendars/microsoft/ms_event_id.dart';
import 'package:navigatemyday/data/calendars/microsoft/msal_client.dart';
import 'package:navigatemyday/data/calendars/models/calendar_info.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/models/provider_account.dart';
import 'package:navigatemyday/data/calendars/models/provider_events_page.dart';
import 'package:navigatemyday/data/calendars/providers/calendar_provider.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/http/nmd_dio.dart' show RetryPolicy;
import 'package:navigatemyday/data/http/provider_dio.dart';
import 'package:navigatemyday/data/http/provider_error_mapper.dart';
import 'package:navigatemyday/data/result.dart';

/// Graph v1.0 base URL, with the trailing slash that relative paths need.
const String kGraphBaseUrl = 'https://graph.microsoft.com/v1.0/';

/// The delegated scopes requested at sign-in. MSAL adds `openid`, `profile`
/// and `offline_access` itself.
const List<String> kMicrosoftCalendarScopes = [
  'User.Read',
  'Calendars.ReadWrite',
];

/// Events: UTC times, 200 events per page.
const String _preferEvents = 'outlook.timezone="UTC", odata.maxpagesize=200';

/// Writes: UTC times in the response.
const String _preferUtc = 'outlook.timezone="UTC"';

/// Delta pages followed per call before giving up (200 events a page).
const int _maxPages = 100;

/// [CalendarProvider] for Microsoft 365 / Outlook.com calendars over Microsoft
/// Graph v1.0, signing in with MSAL.
///
/// - Sign-in: scopes [kMicrosoftCalendarScopes], requested when the user
///   connects Microsoft. MSAL keeps the tokens (Keychain / Keystore); this
///   class stores nothing.
/// - Calendars: `GET me/calendars`, all pages, sorted by name.
/// - Events: `GET me/calendars/{id}/calendarView/delta` (all pages); the
///   `@odata.deltaLink` URL is the sync token.
/// - Writes: `POST me/calendars/{id}/events`, `PATCH me/events/{id}`,
///   `DELETE me/events/{id}`. Notes are never sent.
///
/// Events are mapped with the calendar's name, color and writability from the
/// calendar list. The list is kept in memory by [calendars] (and fetched on
/// demand by [events]).
class MicrosoftCalendarProvider implements CalendarProvider {
  /// [clientId] defaults to `AppEnv.msalClientId`. [deviceTimeZone] returns
  /// the device's IANA zone name (e.g. `Europe/Berlin`) for all-day writes;
  /// without it, or when it returns null, all-day events are written with
  /// `UTC`. The rest is for tests.
  MicrosoftCalendarProvider({
    required this._msal,
    String? clientId,
    this._deviceTimeZone,
    String baseUrl = kGraphBaseUrl,
    RetryPolicy policy = const RetryPolicy(),
    Future<void> Function(Duration)? sleep,
    HttpClientAdapter? httpClientAdapter,
    Random? random,
  }) : _clientId = clientId ?? AppEnv.msalClientId,
       _graphHost = Uri.parse(baseUrl).host {
    _dio = createProviderDio(
      baseUrl: baseUrl,
      accessToken: _token,
      // msal_auth cannot force a refresh: MSAL already renews a token that is
      // about to expire. If the token it hands back is the one Graph just
      // rejected, the Dio gives up with `needsReauth`.
      refreshAccessToken: _token,
      policy: policy,
      sleep: sleep,
      httpClientAdapter: httpClientAdapter,
      random: random,
    );
  }

  final MsalClient _msal;
  final String _clientId;
  final Future<String?> Function()? _deviceTimeZone;
  final String _graphHost;
  late final Dio _dio;

  String? _accountLabel;
  final Map<String, CalendarInfo> _calendars = {};

  /// Calendar of every event this session has read or written, to refuse an
  /// edit that would move an event.
  final Map<String, String> _eventCalendarIds = {};

  @override
  CalendarSource get source => CalendarSource.microsoft;

  @override
  bool get isConfigured => _clientId.isNotEmpty;

  // ---- account ----------------------------------------------------------

  @override
  Future<Result<ProviderAccount?, AppFailure>> restore() async {
    if (!isConfigured) return const Err(AppFailure.notConfigured());
    try {
      final token = await _msal.acquireTokenSilent(kMicrosoftCalendarScopes);
      return Ok(_account(token));
    } on MsalError catch (e) {
      if (e.kind == MsalErrorKind.noAccount) return const Ok(null);
      return Err(_failureFor(e));
    } on Object catch (e) {
      return Err(mapProviderError(e));
    }
  }

  @override
  Future<Result<ProviderAccount, AppFailure>> signIn() async {
    if (!isConfigured) return const Err(AppFailure.notConfigured());
    try {
      final token = await _msal.acquireTokenInteractive(
        kMicrosoftCalendarScopes,
      );
      _clearSession(); // a different account may have been picked
      return Ok(_account(token));
    } on MsalError catch (e) {
      return Err(_failureFor(e));
    } on Object catch (e) {
      return Err(mapProviderError(e));
    }
  }

  /// Removes the MSAL account (best effort) and, on every path, this
  /// provider's in-memory session, also when MSAL fails: a failure is still
  /// returned, but nothing of the old account stays in memory.
  @override
  Future<Result<void, AppFailure>> signOut() async {
    try {
      if (!isConfigured) return const Err(AppFailure.notConfigured());
      await _msal.signOut();
      return const Ok(null);
    } on MsalError catch (e) {
      if (e.kind == MsalErrorKind.noAccount) return const Ok(null);
      return Err(_failureFor(e));
    } on Object catch (e) {
      return Err(mapProviderError(e));
    } finally {
      _clearSession();
    }
  }

  ProviderAccount _account(MsalToken token) {
    final label = token.username ?? token.name ?? '';
    _accountLabel = label;
    return ProviderAccount(
      source: CalendarSource.microsoft,
      accountId: token.accountId,
      label: label,
    );
  }

  void _clearSession() {
    _accountLabel = null;
    _calendars.clear();
    _eventCalendarIds.clear();
  }

  /// Token callback of the Graph Dio: null when nobody is signed in.
  Future<String?> _token() async {
    try {
      final token = await _msal.acquireTokenSilent(kMicrosoftCalendarScopes);
      return token.accessToken;
    } on MsalError catch (e) {
      if (e.kind == MsalErrorKind.noAccount) return null;
      throw ProviderAuthException(_failureFor(e));
    }
  }

  static AppFailure _failureFor(MsalError e) => switch (e.kind) {
    MsalErrorKind.noAccount => AppFailure.signedOut(
      debugMessage: e.debugMessage,
    ),
    MsalErrorKind.uiRequired => AppFailure.needsReauth(
      debugMessage: e.debugMessage,
    ),
    MsalErrorKind.cancelled => AppFailure.cancelled(
      debugMessage: e.debugMessage,
    ),
    MsalErrorKind.offline => AppFailure.offline(debugMessage: e.debugMessage),
    MsalErrorKind.timeout => AppFailure.timeout(debugMessage: e.debugMessage),
    MsalErrorKind.serviceUnavailable => AppFailure.server(
      debugMessage: e.debugMessage,
    ),
    // The tenant blocks user consent: the user cannot fix this alone.
    MsalErrorKind.adminConsentRequired => AppFailure.forbidden(
      serverCode: kAdminConsentRequired,
      debugMessage: e.debugMessage,
    ),
    MsalErrorKind.declinedScope => AppFailure.forbidden(
      serverCode: kDeclinedScope,
      debugMessage: e.debugMessage,
    ),
    MsalErrorKind.other => AppFailure.unknown(debugMessage: e.debugMessage),
  };

  /// `AppFailure.serverCode` of the `forbidden` failure for a tenant that
  /// requires administrator approval of the app.
  static const String kAdminConsentRequired = 'admin_consent_required';

  /// `AppFailure.serverCode` of the `forbidden` failure when the sign-in
  /// granted fewer scopes than requested.
  static const String kDeclinedScope = 'declined_scope';

  // ---- calendars --------------------------------------------------------

  @override
  Future<Result<List<CalendarInfo>, AppFailure>> calendars() =>
      _guard(_fetchCalendars);

  Future<List<CalendarInfo>> _fetchCalendars() async {
    final label = await _label();
    final found = <CalendarInfo>[];
    // `$` is written literally: Graph documents `$select` / `$top`.
    String? url = r'me/calendars?$select=id,name,hexColor,canEdit&$top=100';
    for (var page = 0; url != null; page++) {
      if (page >= _maxPages) throw const _Fail(_pageCap);
      final response = await _dio.get<dynamic>(url);
      final body = decodeProviderJson(response.data);
      final value = body['value'];
      if (value is! List) {
        throw const FormatException('Calendar list has no value array.');
      }
      for (final item in value) {
        if (item is! Map) continue;
        final id = item['id'];
        if (id is! String || id.isEmpty) continue;
        final name = item['name'];
        final hex = item['hexColor'];
        found.add(
          CalendarInfo(
            id: id,
            // Graph always names a calendar; fall back like Google does.
            name: name is String && name.isNotEmpty ? name : id,
            accountLabel: label,
            colorValue: GraphEventMapper.colorFromHex(
              hex is String ? hex : null,
            ),
            isWritable: item['canEdit'] != false,
          ),
        );
      }
      url = _nextUrl(body['@odata.nextLink']);
    }
    found.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    _calendars
      ..clear()
      ..addEntries(found.map((c) => MapEntry(c.id, c)));
    return found;
  }

  /// The account label, from the last sign-in or restore, else from MSAL.
  Future<String> _label() async {
    final known = _accountLabel;
    if (known != null) return known;
    try {
      final token = await _msal.acquireTokenSilent(kMicrosoftCalendarScopes);
      return _accountLabel = token.username ?? token.name ?? '';
    } on MsalError catch (e) {
      throw _Fail(_failureFor(e));
    }
  }

  // ---- events (delta) ---------------------------------------------------

  @override
  Future<Result<ProviderEventsPage, AppFailure>> events({
    required String calendarId,
    required ({DateTime startUtc, DateTime endUtc}) window,
    String? syncToken,
  }) => _guard(() async {
    var calendar = _calendars[calendarId];
    if (calendar == null) {
      await _fetchCalendars();
      calendar = _calendars[calendarId];
    }
    if (calendar == null) {
      throw const _Fail(
        AppFailure.notFound(debugMessage: 'calendar not in the list'),
      );
    }

    // A stored token that is not a Graph URL is unusable (never send the
    // bearer token to another host): start over.
    var token = syncToken != null && _isGraphUrl(syncToken) ? syncToken : null;
    while (true) {
      try {
        return await _fetchDelta(calendar, window, token);
      } on DioException catch (e) {
        final status = e.response?.statusCode;
        // 410, or 400, on a stored token: it expired. One full refetch; a
        // second failure is mapped as usual (410 becomes `gone`).
        if (token == null || (status != 410 && status != 400)) rethrow;
        token = null;
      }
    }
  });

  Future<ProviderEventsPage> _fetchDelta(
    CalendarInfo calendar,
    ({DateTime startUtc, DateTime endUtc}) window,
    String? token,
  ) async {
    final upserts = <String, CalendarEvent>{};
    final removed = <String>{};
    final options = Options(headers: {'Prefer': _preferEvents});

    var response = token != null
        ? await _dio.get<dynamic>(token, options: options)
        : await _dio.get<dynamic>(
            'me/calendars/${MsEventId.pathSegment(calendar.id)}'
            '/calendarView/delta',
            queryParameters: {
              'startDateTime': window.startUtc.toUtc().toIso8601String(),
              'endDateTime': window.endUtc.toUtc().toIso8601String(),
            },
            options: options,
          );

    for (var page = 1; ; page++) {
      final body = decodeProviderJson(response.data);
      final value = body['value'];
      if (value is! List) {
        throw const FormatException('Delta page has no value array.');
      }
      for (final item in value) {
        if (item is! Map) continue;
        final change = GraphEventMapper.fromJson(
          item.cast<String, dynamic>(),
          calendarId: calendar.id,
          calendarName: calendar.name,
          colorValue: calendar.colorValue,
          isWritable: calendar.isWritable,
        );
        switch (change) {
          case GraphUpsert(:final event):
            upserts[event.id] = event;
            removed.remove(event.id);
            _eventCalendarIds[event.id] = calendar.id;
          case GraphRemoval(:final eventId):
            upserts.remove(eventId);
            removed.add(eventId);
            _eventCalendarIds.remove(eventId);
          case GraphSkipped():
            break;
        }
      }
      final next = _nextUrl(body['@odata.nextLink']);
      if (next != null) {
        if (page >= _maxPages) throw const _Fail(_pageCap);
        response = await _dio.get<dynamic>(next, options: options);
        continue;
      }
      final delta = body['@odata.deltaLink'];
      return ProviderEventsPage(
        upserts: upserts.values.toList(),
        removedIds: removed,
        nextSyncToken: delta is String && _isGraphUrl(delta) ? delta : null,
        fullResync: token == null,
      );
    }
  }

  // ---- writes -----------------------------------------------------------

  @override
  Future<Result<CalendarEvent, AppFailure>> createEvent(CalendarEvent event) =>
      _guard(() async {
        _requireWritable(event);
        final response = await _dio.post<dynamic>(
          'me/calendars/${MsEventId.pathSegment(event.calendarId)}/events',
          data: GraphEventMapper.toJson(
            event,
            forUpdate: false,
            allDayTimeZone: await _allDayZone(),
          ),
          options: Options(headers: {'Prefer': _preferUtc}),
        );
        return _saved(response, event);
      });

  @override
  Future<Result<CalendarEvent, AppFailure>> updateEvent(CalendarEvent event) =>
      _guard(() async {
        _requireWritable(event);
        final rawId = _rawId(event);
        final known = _eventCalendarIds[event.id];
        if (known != null && known != event.calendarId) {
          // Events are never moved between calendars.
          throw const _Fail(
            AppFailure.badRequest(debugMessage: 'calendar change on edit'),
          );
        }
        final response = await _dio.patch<dynamic>(
          'me/events/${MsEventId.pathSegment(rawId)}',
          data: GraphEventMapper.toJson(
            event,
            forUpdate: true,
            allDayTimeZone: await _allDayZone(),
          ),
          options: Options(headers: {'Prefer': _preferUtc}),
        );
        return _saved(response, event);
      });

  @override
  Future<Result<void, AppFailure>> deleteEvent(CalendarEvent event) => _guard(
    () async {
      _requireWritable(event);
      final rawId = _rawId(event);
      try {
        await _dio.delete<dynamic>('me/events/${MsEventId.pathSegment(rawId)}');
      } on DioException catch (e) {
        final status = e.response?.statusCode;
        if (status != 404 && status != 410) rethrow;
      }
      _eventCalendarIds.remove(event.id);
    },
  );

  void _requireWritable(CalendarEvent event) {
    if (!event.isWritable) {
      throw const _Fail(
        AppFailure.forbidden(debugMessage: 'calendar is read-only'),
      );
    }
  }

  String _rawId(CalendarEvent event) {
    final rawId = MsEventId.tryParse(event.id);
    if (rawId == null) {
      throw const _Fail(
        AppFailure.badRequest(debugMessage: 'not a Microsoft event id'),
      );
    }
    return rawId;
  }

  /// The event Graph answered with, carrying the calendar fields and the
  /// app-local fields of [sent].
  CalendarEvent _saved(Response<dynamic> response, CalendarEvent sent) {
    final change = GraphEventMapper.fromJson(
      decodeProviderJson(response.data),
      calendarId: sent.calendarId,
      calendarName: sent.calendarName,
      colorValue: sent.colorValue,
      isWritable: sent.isWritable,
    );
    if (change is! GraphUpsert) {
      throw const FormatException('Saved event could not be read.');
    }
    final saved = change.event.copyWith(
      groupName: sent.groupName,
      travelModeOverride: sent.travelModeOverride,
    );
    _eventCalendarIds[saved.id] = saved.calendarId;
    return saved;
  }

  Future<String> _allDayZone() async {
    try {
      final zone = await _deviceTimeZone?.call();
      if (zone != null && zone.trim().isNotEmpty) return zone.trim();
    } on Object {
      // Fall through: UTC midnight is a valid all-day start in any case.
    }
    return 'UTC';
  }

  // ---- shared -----------------------------------------------------------

  Future<Result<T, AppFailure>> _guard<T>(Future<T> Function() body) async {
    if (!isConfigured) return const Err(AppFailure.notConfigured());
    try {
      return Ok(await body());
    } on _Fail catch (e) {
      return Err(e.failure);
    } on MsalError catch (e) {
      return Err(_failureFor(e));
    } on Object catch (e) {
      return Err(mapProviderError(e));
    }
  }

  /// [link] when it is a usable `@odata.nextLink` on the Graph host, null when
  /// absent. Anything else is a malformed response.
  String? _nextUrl(Object? link) {
    if (link == null) return null;
    if (link is! String || !_isGraphUrl(link)) {
      throw const FormatException('Paging link is not a Graph URL.');
    }
    return link;
  }

  bool _isGraphUrl(String link) {
    final uri = Uri.tryParse(link);
    return uri != null && uri.scheme == 'https' && uri.host == _graphHost;
  }

  static const AppFailure _pageCap = AppFailure.server(
    debugMessage: 'page cap reached',
  );
}

/// A failure decided inside the provider (not by a transport error).
class _Fail implements Exception {
  const _Fail(this.failure);

  final AppFailure failure;
}

import 'dart:math';

import 'package:dio/dio.dart';
import 'package:navigatemyday/data/calendars/google/google_auth.dart';
import 'package:navigatemyday/data/calendars/google/google_event_id.dart';
import 'package:navigatemyday/data/calendars/google/google_event_mapper.dart';
import 'package:navigatemyday/data/calendars/google/models/google_dtos.dart';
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

/// Google Calendar v3 behind [CalendarProvider].
///
/// Scopes (requested together at sign-in): [kGoogleCalendarScopes]. Endpoints:
/// `users/me/calendarList`, `calendars/{id}/events` (list, insert, patch,
/// delete). Notes (`description`) are never requested or sent.
///
/// Calendar ids and event ids in the app are the raw Google ids; only
/// `CalendarEvent.id` is prefixed (`google:<calendarId>:<eventId>`, see
/// [GoogleEventId]).
class GoogleCalendarProvider implements CalendarProvider {
  GoogleCalendarProvider({
    required this._auth,
    String baseUrl = defaultBaseUrl,
    RetryPolicy policy = const RetryPolicy(),
    HttpClientAdapter? httpClientAdapter,
    Random? random,
    Future<void> Function(Duration)? sleep,
  }) {
    _dio = createProviderDio(
      baseUrl: baseUrl,
      accessToken: _accessToken,
      refreshAccessToken: _refreshAccessToken,
      policy: policy,
      httpClientAdapter: httpClientAdapter,
      random: random,
      sleep: sleep,
    );
  }

  /// Trailing slash on purpose: request paths are relative.
  static const String defaultBaseUrl =
      'https://www.googleapis.com/calendar/v3/';

  static const int _maxPages = 200;
  static const String _calendarFields =
      'nextPageToken,'
      'items(id,summary,summaryOverride,backgroundColor,accessRole,primary,'
      'deleted,hidden)';
  static const String _eventFields = 'id,status,summary,location,start,end';
  static const String _eventsFields =
      'nextPageToken,nextSyncToken,items($_eventFields)';

  final GoogleAuth _auth;
  late final Dio _dio;

  /// The last calendar list, for the name, color and writability of events.
  Map<String, CalendarInfo> _calendars = const {};

  @override
  CalendarSource get source => CalendarSource.google;

  @override
  bool get isConfigured => _auth.isConfigured;

  @override
  Future<Result<ProviderAccount?, AppFailure>> restore() => _run(() async {
    final account = await _auth.restore();
    return account == null ? null : _toAccount(account);
  });

  @override
  Future<Result<ProviderAccount, AppFailure>> signIn() => _run(() async {
    final account = await _auth.signIn(kGoogleCalendarScopes);
    _calendars = const {};
    return _toAccount(account);
  });

  @override
  Future<Result<void, AppFailure>> signOut() => _run(() async {
    await _auth.signOut();
    _calendars = const {};
  });

  @override
  Future<Result<List<CalendarInfo>, AppFailure>> calendars() =>
      _run(_loadCalendars);

  @override
  Future<Result<ProviderEventsPage, AppFailure>> events({
    required String calendarId,
    required ({DateTime startUtc, DateTime endUtc}) window,
    String? syncToken,
  }) => _run(() async {
    final calendar = await _calendar(calendarId);
    if (syncToken != null && syncToken.isNotEmpty) {
      try {
        return await _fetchEvents(calendar, window, syncToken);
      } on DioException catch (e) {
        // 410: the token expired. Fall through to one full refetch; a second
        // 410 there is not caught and becomes `gone`.
        if (e.response?.statusCode != 410) rethrow;
      }
    }
    return _fetchEvents(calendar, window, null);
  });

  @override
  Future<Result<CalendarEvent, AppFailure>> createEvent(CalendarEvent event) =>
      _run(() async {
        if (!event.isWritable) throw _readOnly();
        final calendar = await _calendar(event.calendarId);
        if (!calendar.isWritable) throw _readOnly();
        final response = await _dio.post<dynamic>(
          _eventsPath(calendar.id),
          queryParameters: {'fields': _eventFields},
          data: GoogleEventMapper.createBody(event),
        );
        return _saved(response, calendar, event);
      });

  @override
  Future<Result<CalendarEvent, AppFailure>> updateEvent(CalendarEvent event) =>
      _run(() async {
        final id = _ownId(event);
        if (!event.isWritable) throw _readOnly();
        final calendar = await _calendar(id.calendarId);
        if (!calendar.isWritable) throw _readOnly();
        final response = await _dio.patch<dynamic>(
          _eventPath(id),
          queryParameters: {'fields': _eventFields},
          data: GoogleEventMapper.patchBody(event),
        );
        return _saved(response, calendar, event);
      });

  @override
  Future<Result<void, AppFailure>> deleteEvent(CalendarEvent event) =>
      _run(() async {
        final id = _ownId(event);
        if (!event.isWritable) throw _readOnly();
        try {
          await _dio.delete<dynamic>(_eventPath(id));
        } on DioException catch (e) {
          // Already gone counts as deleted.
          final status = e.response?.statusCode;
          if (status != 404 && status != 410) rethrow;
        }
      });

  // -- calendars --------------------------------------------------------------

  Future<List<CalendarInfo>> _loadCalendars() async {
    final label = _auth.account?.email ?? '';
    final found = <CalendarInfo>[];
    String? pageToken;
    var pages = 0;
    do {
      final response = await _dio.get<dynamic>(
        'users/me/calendarList',
        queryParameters: {
          'maxResults': '250',
          'fields': _calendarFields,
          'pageToken': ?pageToken,
        },
      );
      final json = decodeProviderJson(response.data);
      for (final item in _items(json)) {
        final dto = _tryParse(item, GoogleCalendarListEntryDto.fromJson);
        final info = dto == null
            ? null
            : GoogleEventMapper.calendarFromDto(dto, accountLabel: label);
        if (info != null) found.add(info);
      }
      pageToken = _optionalString(json['nextPageToken']);
      if (++pages > _maxPages && pageToken != null) {
        throw const AppFailure.server(debugMessage: 'calendar list page cap');
      }
    } while (pageToken != null);

    found.sort((a, b) {
      final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      return byName != 0 ? byName : a.id.compareTo(b.id);
    });
    _calendars = {for (final c in found) c.id: c};
    return found;
  }

  /// The calendar's list entry: from the last list, loading it once if the
  /// calendar is not in it.
  Future<CalendarInfo> _calendar(String calendarId) async {
    final known = _calendars[calendarId];
    if (known != null) return known;
    await _loadCalendars();
    final loaded = _calendars[calendarId];
    if (loaded == null) {
      throw const AppFailure.notFound(debugMessage: 'calendar not in the list');
    }
    return loaded;
  }

  // -- events -----------------------------------------------------------------

  Future<ProviderEventsPage> _fetchEvents(
    CalendarInfo calendar,
    ({DateTime startUtc, DateTime endUtc}) window,
    String? syncToken,
  ) async {
    final upserts = <String, CalendarEvent>{};
    final removed = <String>{};
    String? pageToken;
    String? nextSyncToken;
    var pages = 0;
    do {
      final response = await _dio.get<dynamic>(
        _eventsPath(calendar.id),
        queryParameters: {
          'singleEvents': 'true',
          'maxResults': '250',
          'showDeleted': 'true',
          'fields': _eventsFields,
          if (syncToken != null)
            'syncToken': syncToken
          else ...{
            'timeMin': GoogleEventMapper.formatInstant(window.startUtc),
            'timeMax': GoogleEventMapper.formatInstant(window.endUtc),
          },
          'pageToken': ?pageToken,
        },
      );
      final json = decodeProviderJson(response.data);
      for (final item in _items(json)) {
        final dto = _tryParse(item, GoogleEventDto.fromJson);
        if (dto == null) continue;
        final gone = GoogleEventMapper.removedId(dto, calendar.id);
        if (gone != null) {
          upserts.remove(gone);
          removed.add(gone);
          continue;
        }
        final event = GoogleEventMapper.eventFromDto(dto, calendar);
        if (event == null) continue;
        removed.remove(event.id);
        upserts[event.id] = event;
      }
      pageToken = _optionalString(json['nextPageToken']);
      nextSyncToken = _optionalString(json['nextSyncToken']) ?? nextSyncToken;
      if (++pages > _maxPages && pageToken != null) {
        throw const AppFailure.server(debugMessage: 'events page cap');
      }
    } while (pageToken != null);

    return ProviderEventsPage(
      upserts: upserts.values.toList(),
      removedIds: removed,
      nextSyncToken: nextSyncToken,
      fullResync: syncToken == null,
    );
  }

  // -- writes -----------------------------------------------------------------

  /// The Google id of [event], which must belong to its own calendar: moving an
  /// event to another calendar is not supported.
  GoogleEventId _ownId(CalendarEvent event) {
    final id = GoogleEventId.tryParse(event.id);
    if (id == null) {
      throw const AppFailure.badRequest(debugMessage: 'not a Google event id');
    }
    if (id.calendarId != event.calendarId) {
      throw const AppFailure.badRequest(
        debugMessage: 'moving an event to another calendar is not supported',
      );
    }
    return id;
  }

  CalendarEvent _saved(
    Response<dynamic> response,
    CalendarInfo calendar,
    CalendarEvent sent,
  ) {
    final dto = GoogleEventDto.fromJson(decodeProviderJson(response.data));
    final saved = GoogleEventMapper.eventFromDto(dto, calendar);
    if (saved == null) {
      throw const FormatException('The saved event cannot be read.');
    }
    // The travel mode override and the group are app-local.
    return saved.copyWith(
      groupName: sent.groupName,
      travelModeOverride: sent.travelModeOverride,
    );
  }

  AppFailure _readOnly() =>
      const AppFailure.forbidden(debugMessage: 'calendar is read-only');

  // -- plumbing ---------------------------------------------------------------

  Future<Result<T, AppFailure>> _run<T>(Future<T> Function() body) async {
    if (!isConfigured) {
      return Err(
        const AppFailure.notConfigured(
          debugMessage: 'Google client id missing',
        ),
      );
    }
    try {
      return Ok(await body());
    } on Object catch (e) {
      return Err(mapProviderError(e));
    }
  }

  Future<String?> _accessToken() async {
    final token = await _auth.accessToken(kGoogleCalendarScopes);
    if (token == null || token.isEmpty) {
      throw const ProviderAuthException(
        AppFailure.needsReauth(debugMessage: 'calendar scopes not authorized'),
      );
    }
    return token;
  }

  Future<String?> _refreshAccessToken() =>
      _auth.refreshAccessToken(kGoogleCalendarScopes);

  static ProviderAccount _toAccount(GoogleAccountInfo account) =>
      ProviderAccount(
        source: CalendarSource.google,
        accountId: account.id,
        label: account.email,
      );

  static String _eventsPath(String calendarId) =>
      'calendars/${Uri.encodeComponent(calendarId)}/events';

  static String _eventPath(GoogleEventId id) =>
      '${_eventsPath(id.calendarId)}/${Uri.encodeComponent(id.eventId)}';

  /// The `items` array of a list response; a wrong type is malformed.
  static List<Map<String, dynamic>> _items(Map<String, dynamic> json) {
    final items = json['items'];
    if (items == null) return const [];
    if (items is! List) {
      throw const FormatException('items is not a list');
    }
    return [
      for (final item in items)
        if (item is Map<String, dynamic>) item,
    ];
  }

  static String? _optionalString(Object? value) {
    if (value == null) return null;
    if (value is! String) {
      throw const FormatException('A page token is not a string');
    }
    return value.isEmpty ? null : value;
  }

  /// One unusable item is skipped, it never fails the page.
  static T? _tryParse<T>(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    try {
      return fromJson(json);
    } on TypeError {
      return null;
    } on FormatException {
      return null;
    }
  }
}

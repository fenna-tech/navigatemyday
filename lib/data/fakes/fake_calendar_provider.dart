import 'dart:async';

import 'package:navigatemyday/data/calendars/models/calendar_info.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/models/provider_account.dart';
import 'package:navigatemyday/data/calendars/models/provider_events_page.dart';
import 'package:navigatemyday/data/calendars/providers/calendar_provider.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';
import 'package:navigatemyday/data/fakes/sample_calendars.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';

/// One recorded `events` call of a [FakeCalendarProvider].
typedef FakeEventsCall = ({
  String calendarId,
  ({DateTime startUtc, DateTime endUtc}) window,
  String? syncToken,
});

/// In-memory [CalendarProvider]. Demo flavor and tests only.
///
/// By default it is signed in as [account], lists [calendars], serves empty
/// full snapshots, and echoes writes back. Set the `...Result` fields or the
/// `on...` hooks to script anything else. Every call is recorded.
class FakeCalendarProvider implements CalendarProvider {
  FakeCalendarProvider({
    required this.source,
    this.configured = true,
    this.account,
    this.calendarList = const <CalendarInfo>[],
  });

  /// A signed-in provider with the sample calendars of [source] (the demo
  /// profile): connected, and the account label of its first calendar.
  factory FakeCalendarProvider.demo(CalendarSource source) {
    final calendars = sampleCalendarsBySource[source] ?? const <CalendarInfo>[];
    return FakeCalendarProvider(
      source: source,
      account: ProviderAccount(
        source: source,
        accountId: 'demo-${source.name}',
        label: calendars.isEmpty ? source.name : calendars.first.accountLabel,
      ),
      calendarList: calendars,
    );
  }

  @override
  final CalendarSource source;

  /// What [isConfigured] reports.
  bool configured;

  /// The signed-in account, or null when signed out. [restore] returns it;
  /// [signIn] sets it (to [signInAccount] when given); [signOut] clears it.
  ProviderAccount? account;

  /// The account a successful [signIn] ends with (default: a fixed one).
  ProviderAccount? signInAccount;

  List<CalendarInfo> calendarList;

  Result<ProviderAccount?, AppFailure>? restoreResult;
  Result<ProviderAccount, AppFailure>? signInResult;
  Result<void, AppFailure>? signOutResult;
  Result<List<CalendarInfo>, AppFailure>? calendarsResult;

  /// Replaces the default answer of [events]: an empty page with the token
  /// `token-<n>`, a full snapshot when the call has no sync token and an
  /// incremental page otherwise.
  FutureOr<Result<ProviderEventsPage, AppFailure>> Function(
    FakeEventsCall call,
  )?
  onEvents;

  /// Replace the default write results (the event echoed back, or `Ok`).
  FutureOr<Result<CalendarEvent, AppFailure>> Function(CalendarEvent event)?
  onCreate;
  FutureOr<Result<CalendarEvent, AppFailure>> Function(CalendarEvent event)?
  onUpdate;
  FutureOr<Result<void, AppFailure>> Function(CalendarEvent event)? onDelete;

  /// Completes before [restore] returns, to test overlapping calls.
  Future<void>? restoreGate;

  /// Completes before [signIn] returns, to test overlapping calls.
  Future<void>? signInGate;

  int restoreCalls = 0;
  int signInCalls = 0;
  int signOutCalls = 0;
  int calendarsCalls = 0;
  final List<FakeEventsCall> eventCalls = [];
  final List<CalendarEvent> created = [];
  final List<CalendarEvent> updated = [];
  final List<CalendarEvent> deleted = [];

  int _tokens = 0;

  @override
  bool get isConfigured => configured;

  @override
  Future<Result<ProviderAccount?, AppFailure>> restore() async {
    restoreCalls++;
    await restoreGate;
    return restoreResult ?? Ok(account);
  }

  @override
  Future<Result<ProviderAccount, AppFailure>> signIn() async {
    signInCalls++;
    await signInGate;
    final scripted = signInResult;
    if (scripted != null) {
      account = scripted.valueOrNull ?? account;
      return scripted;
    }
    final signedIn =
        signInAccount ??
        ProviderAccount(
          source: source,
          accountId: 'fake-${source.name}',
          label: '${source.name}@example.com',
        );
    account = signedIn;
    return Ok(signedIn);
  }

  @override
  Future<Result<void, AppFailure>> signOut() async {
    signOutCalls++;
    final scripted = signOutResult;
    if (scripted != null) {
      if (scripted.isOk) account = null;
      return scripted;
    }
    account = null;
    return const Ok(null);
  }

  @override
  Future<Result<List<CalendarInfo>, AppFailure>> calendars() async {
    calendarsCalls++;
    return calendarsResult ?? Ok(calendarList);
  }

  @override
  Future<Result<ProviderEventsPage, AppFailure>> events({
    required String calendarId,
    required ({DateTime startUtc, DateTime endUtc}) window,
    String? syncToken,
  }) async {
    final call = (calendarId: calendarId, window: window, syncToken: syncToken);
    eventCalls.add(call);
    final hook = onEvents;
    if (hook != null) return hook(call);
    return Ok(
      ProviderEventsPage(
        nextSyncToken: 'token-${++_tokens}',
        fullResync: syncToken == null,
      ),
    );
  }

  @override
  Future<Result<CalendarEvent, AppFailure>> createEvent(
    CalendarEvent event,
  ) async {
    created.add(event);
    final hook = onCreate;
    return hook == null ? Ok(event) : hook(event);
  }

  @override
  Future<Result<CalendarEvent, AppFailure>> updateEvent(
    CalendarEvent event,
  ) async {
    updated.add(event);
    final hook = onUpdate;
    return hook == null ? Ok(event) : hook(event);
  }

  @override
  Future<Result<void, AppFailure>> deleteEvent(CalendarEvent event) async {
    deleted.add(event);
    final hook = onDelete;
    return hook == null ? const Ok(null) : hook(event);
  }
}

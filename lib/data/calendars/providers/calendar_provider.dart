import 'package:navigatemyday/data/calendars/models/calendar_info.dart';
import 'package:navigatemyday/data/calendars/models/calendar_source.dart';
import 'package:navigatemyday/data/calendars/models/provider_account.dart';
import 'package:navigatemyday/data/calendars/models/provider_events_page.dart';
import 'package:navigatemyday/data/events/models/calendar_event.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/result.dart';

/// One calendar provider (Google, Microsoft or Apple): its account and its
/// calendars and events.
///
/// Every method returns a [Result]; no `DioException`, `PlatformException` or
/// provider exception escapes. Event ids carry the provider prefix:
/// `google:<calendarId>:<eventId>`, `ms:<eventId>`, `apple:<eventIdentifier>`.
///
/// One account per provider. Edits to a recurring event change that single
/// occurrence. Events are never moved between calendars, and the notes of an
/// event are neither read nor written.
abstract interface class CalendarProvider {
  /// The provider this implementation talks to.
  CalendarSource get source;

  /// Whether the platform supports this provider and its configuration
  /// (client ids) is present. When false, every other call returns
  /// `Err(AppFailure.notConfigured())`.
  bool get isConfigured;

  /// Silently restores the previous session at launch. Never shows UI.
  ///
  /// `Ok(null)` when there is no stored account. Failing because the device is
  /// offline is not "signed out": it returns `Err(offline)`.
  Future<Result<ProviderAccount?, AppFailure>> restore();

  /// Interactive sign-in, also requesting the scopes the provider needs.
  ///
  /// `Err(AppFailure.cancelled())` if the user dismissed it.
  Future<Result<ProviderAccount, AppFailure>> signIn();

  /// Signs out, revokes the grant where the provider supports it, and drops
  /// the local session. Safe to call when already signed out.
  Future<Result<void, AppFailure>> signOut();

  /// The calendars of the signed-in account, all pages, sorted by name.
  Future<Result<List<CalendarInfo>, AppFailure>> calendars();

  /// One calendar's changes.
  ///
  /// [syncToken] null means a full fetch of [window] (UTC instants); a stored
  /// token means an incremental fetch, and [window] is not sent.
  ///
  /// A provider-side "token expired" (Google 410, Graph 410, or 400 while
  /// holding a token) is handled inside: the provider refetches in full once
  /// and returns `fullResync: true`. A second expiry fails with
  /// `AppFailure.gone`.
  Future<Result<ProviderEventsPage, AppFailure>> events({
    required String calendarId,
    required ({DateTime startUtc, DateTime endUtc}) window,
    String? syncToken,
  });

  /// Creates [event] in its calendar and returns it as the provider saved it
  /// (with the provider id). `description`/`body` are never sent.
  Future<Result<CalendarEvent, AppFailure>> createEvent(CalendarEvent event);

  /// Updates the event with [CalendarEvent.id] and returns it as saved. Changes
  /// only that occurrence of a recurring event, never moves it to another
  /// calendar, and never sends `description`/`body`.
  Future<Result<CalendarEvent, AppFailure>> updateEvent(CalendarEvent event);

  /// Deletes [event]. A 404 or 410 means it is already gone and counts as
  /// success.
  Future<Result<void, AppFailure>> deleteEvent(CalendarEvent event);
}

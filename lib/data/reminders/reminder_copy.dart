import 'package:navigatemyday/l10n/app_localizations.dart';

/// The user-visible text of a leave-by reminder.
///
/// An interface so the planner stays free of localization lookups and a
/// background isolate (no `BuildContext`) can supply its own copy, for example
/// `AppLocalizationsReminderCopy(lookupAppLocalizations(const Locale('en')))`.
abstract interface class ReminderCopy {
  /// Notification title: "Leave in 10 min for Dentist".
  String title({required String eventTitle, required int leadMinutes});

  /// Notification body: "25 min trip to 12 Main St".
  String body({required int travelMinutes, required String location});
}

/// [ReminderCopy] backed by the generated [AppLocalizations].
class AppLocalizationsReminderCopy implements ReminderCopy {
  const AppLocalizationsReminderCopy(this._l10n);

  final AppLocalizations _l10n;

  @override
  String title({required String eventTitle, required int leadMinutes}) =>
      _l10n.reminderTitle(leadMinutes, eventTitle);

  @override
  String body({required int travelMinutes, required String location}) =>
      _l10n.reminderBody(travelMinutes, location);
}

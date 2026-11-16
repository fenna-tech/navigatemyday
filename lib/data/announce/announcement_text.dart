import 'package:navigatemyday/l10n/app_localizations.dart';

/// The sentence spoken (and shown by Siri/CarPlay) before maps opens.
///
/// "Heading to {address}." when [name] is empty or equals [address]
/// (case-insensitive, after trimming), else "Heading to {name}, at {address}.".
String destinationAnnouncement(
  AppLocalizations l10n, {
  required String name,
  required String address,
}) {
  final n = name.trim();
  final a = address.trim();
  if (n.isEmpty || n.toLowerCase() == a.toLowerCase()) {
    return l10n.announceDestinationAddressOnly(a);
  }
  return l10n.announceDestinationNamed(n, a);
}

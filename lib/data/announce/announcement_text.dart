import 'package:navigatemyday/data/announce/address_speech.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';

/// The sentence spoken (and shown by Siri/CarPlay) before maps opens.
///
/// "Heading to {address}." when [name] is empty or equals [address]
/// (case-insensitive, after trimming), else "Heading to {name}, at {address}.".
///
/// The equality check compares the raw trimmed inputs. The address is then
/// rewritten with [speakableAddress]; when the name equals the address only
/// the (normalized) address is used, so the name needs no separate treatment.
String destinationAnnouncement(
  AppLocalizations l10n, {
  required String name,
  required String address,
}) {
  final n = name.trim();
  final a = address.trim();
  final spoken = speakableAddress(a);
  if (n.isEmpty || n.toLowerCase() == a.toLowerCase()) {
    return l10n.announceDestinationAddressOnly(spoken);
  }
  return l10n.announceDestinationNamed(n, spoken);
}

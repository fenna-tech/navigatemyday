import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';

/// Encodes its inputs so tests can see which mode and app were used; null for
/// a blank address, like the real builder.
Uri? fakeUri({
  required String address,
  required TravelMode mode,
  MapsAppPreference? app,
}) {
  final trimmed = address.trim();
  if (trimmed.isEmpty) return null;
  return Uri.parse(
    'https://maps.test/?a=${Uri.encodeComponent(trimmed)}'
    '&m=${mode.name}&app=${app?.name}',
  );
}

HomeStop stop(
  String id, {
  String address = '1 Main St',
  TravelMode mode = TravelMode.driving,
}) => HomeStop(
  eventId: id,
  title: 'Stop $id',
  address: address,
  startsAt: DateTime.utc(2026, 11, 15, 9),
  endsAt: DateTime.utc(2026, 11, 15, 10),
  travelMode: mode,
);

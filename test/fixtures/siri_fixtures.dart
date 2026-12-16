import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/settings/models/app_settings.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';

import 'places_fixtures.dart';

/// Encodes its inputs so tests can see which mode, app and auto-start flag were
/// used (`&as=1` only when [autoStart] is true); null for a blank address, like
/// the real builder.
Uri? fakeUri({
  required String address,
  required TravelMode mode,
  MapsAppPreference? app,
  bool autoStart = false,
  String? googlePlaceId,
}) {
  final trimmed = address.trim();
  if (trimmed.isEmpty) return null;
  return Uri.parse(
    'https://maps.test/?a=${Uri.encodeComponent(trimmed)}'
    '&m=${mode.name}&app=${app?.name}${autoStart ? '&as=1' : ''}'
    '${googlePlaceId == null ? '' : '&pid=$googlePlaceId'}',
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

/// A stop starting at [startsAt] (a local `DateTime` gives a predictable
/// `timeLabel`).
HomeStop stopAt(
  String id,
  DateTime startsAt, {
  String? address,
  String? title,
}) => HomeStop(
  eventId: id,
  title: title ?? 'Stop $id',
  address: address ?? '1 Main St',
  startsAt: startsAt,
  endsAt: startsAt.add(const Duration(hours: 1)),
  travelMode: TravelMode.driving,
);

/// Encodes its inputs so tests can see which app and auto-start flag were used
/// (`&as=1` on [carUrl] only when [autoStart] is true); the fallback is set only
/// for Google Maps, like the real builder; null for a blank address.
({String carUrl, String? carFallbackUrl})? fakeCarUrls(
  String address,
  MapsAppPreference app, {
  bool autoStart = false,
}) {
  final trimmed = address.trim();
  if (trimmed.isEmpty) return null;
  final enc = Uri.encodeComponent(trimmed);
  return (
    carUrl: 'car://?a=$enc&app=${app.name}${autoStart ? '&as=1' : ''}',
    carFallbackUrl: app == MapsAppPreference.googleMaps
        ? 'carfb://?a=$enc'
        : null,
  );
}

/// A private place entry for the CarPlay tests.
PlaceEntry fxPrivateEntry(
  String id, {
  String? name,
  String address = '1 Test St',
  bool isPinned = false,
  int? pinOrder,
  int minutesAgo = 60,
}) => PlaceEntry.private(
  fxSaved(
    id,
    name: name,
    address: address,
    isPinned: isPinned,
    pinOrder: pinOrder,
    minutesAgo: minutesAgo,
  ),
);

/// A shared place entry in group [groupId] named [groupName].
PlaceEntry fxSharedEntry(
  String id, {
  String? name,
  String address = '1 Shared St',
  String groupId = 'g1',
  String groupName = 'Family',
  int? pinOrder,
}) => PlaceEntry.shared(
  place: GroupPlace(
    id: id,
    groupId: groupId,
    name: name ?? 'Shared $id',
    address: address,
  ),
  groupName: groupName,
  role: GroupRole.editor,
  pinOrder: pinOrder,
);

import 'package:flutter/foundation.dart';

import 'package:navigatemyday/data/announce/announcement_text.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/features/events/event_leave_by.dart';
import 'package:navigatemyday/features/home/models/home_stop.dart';

/// Where the "Starting directions" sheet takes the user (V-DIR-2, 3).
@immutable
class DirectionsDestination {
  const DirectionsDestination({
    required this.title,
    required this.address,
    required this.mode,
    required this.target,
    this.etaMinutes,
    this.etaPending = false,
    this.leaveBy,
    this.googlePlaceId,
  });

  /// A Home stop: its effective mode and ETA; leave-by derived from [now].
  factory DirectionsDestination.fromHomeStop(
    HomeStop stop, {
    required DateTime now,
  }) => DirectionsDestination.fromEvent(
    title: stop.title,
    address: stop.address,
    startsAt: stop.startsAt,
    mode: stop.travelMode,
    etaMinutes: stop.etaMinutes,
    etaPending: stop.etaPending,
    now: now,
  );

  /// A saved place (V-DIR-2): the default mode, no ETA, leave now.
  factory DirectionsDestination.fromPlace(
    PlaceEntry place, {
    required TravelMode defaultMode,
  }) => DirectionsDestination(
    title: place.name,
    address: place.address.trim(),
    mode: defaultMode,
    target: PlaceAnnounceTarget(place.name),
    leaveBy: const LeaveNow(),
    googlePlaceId: place.googlePlaceId,
  );

  /// An event; [mode] is the effective mode already resolved by the caller.
  factory DirectionsDestination.fromEvent({
    required String title,
    required String address,
    required DateTime startsAt,
    required TravelMode mode,
    int? etaMinutes,
    bool etaPending = false,
    required DateTime now,
  }) {
    final trimmed = address.trim();
    return DirectionsDestination(
      title: title,
      address: trimmed,
      mode: mode,
      target: EventAnnounceTarget(title, trimmed),
      etaMinutes: etaMinutes,
      etaPending: etaPending,
      leaveBy: leaveByFor(startsAt: startsAt, etaMinutes: etaMinutes, now: now),
    );
  }

  /// Event title or place name.
  final String title;

  /// Raw text handed to Maps (trimmed).
  final String address;
  final TravelMode mode;
  final AnnounceTarget target;
  final int? etaMinutes;
  final bool etaPending;

  /// Null: no Leave by cell.
  final LeaveBy? leaveBy;

  /// A saved place's Google place id, so Google Maps opens that exact place;
  /// null for events and places without one.
  final String? googlePlaceId;
}

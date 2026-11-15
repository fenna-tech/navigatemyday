import 'package:flutter/foundation.dart';

/// Travel modalities supported for route eta calculations.
enum TravelMode {
  driving('Driving'),
  walking('Walking'),
  transit('Transit'),
  cycling('Cycling');

  const TravelMode(this.label);

  final String label;
}

/// Represents a scheduled stop or destination on the user's daily itinerary.
@immutable
class HomeStop {
  const HomeStop({
    required this.id,
    required this.title,
    required this.location,
    required this.startTimeLabel,
    required this.timeRangeLabel,
    required this.leaveByLabel,
    required this.etaMinutes,
    required this.travelMode,
    required this.calendarName,
    required this.isWritable,
    this.groupName,
  });

  final String id;
  final String title;
  final String location;
  final String startTimeLabel;
  final String timeRangeLabel;
  final String leaveByLabel;
  final int etaMinutes;
  final TravelMode travelMode;
  final String calendarName;
  final bool isWritable;
  final String? groupName;

  HomeStop copyWith({
    String? id,
    String? title,
    String? location,
    String? startTimeLabel,
    String? timeRangeLabel,
    String? leaveByLabel,
    int? etaMinutes,
    TravelMode? travelMode,
    String? calendarName,
    bool? isWritable,
    String? groupName,
  }) {
    return HomeStop(
      id: id ?? this.id,
      title: title ?? this.title,
      location: location ?? this.location,
      startTimeLabel: startTimeLabel ?? this.startTimeLabel,
      timeRangeLabel: timeRangeLabel ?? this.timeRangeLabel,
      leaveByLabel: leaveByLabel ?? this.leaveByLabel,
      etaMinutes: etaMinutes ?? this.etaMinutes,
      travelMode: travelMode ?? this.travelMode,
      calendarName: calendarName ?? this.calendarName,
      isWritable: isWritable ?? this.isWritable,
      groupName: groupName ?? this.groupName,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is HomeStop &&
        other.id == id &&
        other.title == title &&
        other.location == location &&
        other.startTimeLabel == startTimeLabel &&
        other.timeRangeLabel == timeRangeLabel &&
        other.leaveByLabel == leaveByLabel &&
        other.etaMinutes == etaMinutes &&
        other.travelMode == travelMode &&
        other.calendarName == calendarName &&
        other.isWritable == isWritable &&
        other.groupName == groupName;
  }

  @override
  int get hashCode => Object.hash(
        id,
        title,
        location,
        startTimeLabel,
        timeRangeLabel,
        leaveByLabel,
        etaMinutes,
        travelMode,
        calendarName,
        isWritable,
        groupName,
      );
}

/// Lightweight banner notice for auth warnings, offline state, or sync issues.
@immutable
class HomeNotice {
  const HomeNotice({
    required this.message,
    required this.actionLabel,
  });

  final String message;
  final String actionLabel;

  HomeNotice copyWith({
    String? message,
    String? actionLabel,
  }) {
    return HomeNotice(
      message: message ?? this.message,
      actionLabel: actionLabel ?? this.actionLabel,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is HomeNotice &&
        other.message == message &&
        other.actionLabel == actionLabel;
  }

  @override
  int get hashCode => Object.hash(message, actionLabel);
}

/// Controller managing the home screen schedule state, sample data, and banners.
class HomeController extends ChangeNotifier {
  HomeController({
    List<HomeStop>? initialStops,
    HomeNotice? initialNotice,
  })  : _stops = initialStops != null
            ? List<HomeStop>.from(initialStops)
            : List<HomeStop>.from(defaultSampleStops),
        _notice = initialNotice;

  /// Default storyboard sample stops.
  static const List<HomeStop> defaultSampleStops = [
    HomeStop(
      id: 'sample-dentist',
      title: 'Dentist Appointment',
      location: '123 Main St, Suite 400',
      startTimeLabel: '2:00 PM',
      timeRangeLabel: '2:00 – 2:45 PM',
      leaveByLabel: '1:42 PM',
      etaMinutes: 18,
      travelMode: TravelMode.driving,
      calendarName: 'Personal',
      isWritable: true,
    ),
    HomeStop(
      id: 'sample-pharmacy',
      title: 'Pharmacy Pickup',
      location: '450 Oak Ave',
      startTimeLabel: '4:00 PM',
      timeRangeLabel: '4:00 – 4:15 PM',
      leaveByLabel: '3:48 PM',
      etaMinutes: 12,
      travelMode: TravelMode.driving,
      calendarName: 'Personal',
      isWritable: true,
    ),
    HomeStop(
      id: 'sample-dinner',
      title: 'Dinner with Alex',
      location: '78 Market St',
      startTimeLabel: '6:30 PM',
      timeRangeLabel: '6:30 – 8:00 PM',
      leaveByLabel: '6:05 PM',
      etaMinutes: 25,
      travelMode: TravelMode.driving,
      calendarName: 'Personal',
      isWritable: true,
    ),
  ];

  List<HomeStop> _stops;
  HomeNotice? _notice;

  List<HomeStop> get stops => List<HomeStop>.unmodifiable(_stops);
  HomeNotice? get notice => _notice;

  void setNotice(HomeNotice? notice) {
    _notice = notice;
    notifyListeners();
  }

  void clearNotice() {
    _notice = null;
    notifyListeners();
  }

  void setStops(List<HomeStop> stops) {
    _stops = List<HomeStop>.from(stops);
    notifyListeners();
  }

  void clearStopsForPreview() {
    _stops = <HomeStop>[];
    notifyListeners();
  }

  void restoreSampleStops() {
    _stops = List<HomeStop>.from(defaultSampleStops);
    notifyListeners();
  }
}

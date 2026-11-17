import 'package:navigatemyday/features/home/models/home_stop.dart';
import 'package:navigatemyday/theme/app_icons.dart';

/// The icon of a stop's effective travel mode (hero ETA chip, row badge).
AppIcon homeModeIcon(TravelMode mode) => switch (mode) {
  TravelMode.driving => AppIcons.car,
  TravelMode.walking => AppIcons.walk,
  TravelMode.transit => AppIcons.transit,
  TravelMode.cycling => AppIcons.bike,
};

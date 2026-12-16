import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:navigatemyday/data/places/place_icon_keys.dart';

/// Phosphor glyph fonts are vendored from phosphor_flutter 2.1.0 (MIT,
/// `assets/fonts/phosphor/LICENSE`) because the package's `IconData` subclass
/// does not compile on Flutter 3.47.
void registerPhosphorLicense() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(<String>[
      'Phosphor Icons',
    ], await rootBundle.loadString('assets/fonts/phosphor/LICENSE'));
  });
}

/// One icon use: Phosphor Regular by default, Fill for selected or active.
@immutable
class AppIcon {
  const AppIcon(this.regular, this.fill, {this.mirrorInRtl = false});

  final IconData regular;
  final IconData fill;

  /// Directional glyph (carets, back, forward arrows): the glyph sets matchTextDirection, so Icon mirrors it under RTL; widgets must not flip it again.
  final bool mirrorInRtl;

  IconData resolve({bool active = false}) => active ? fill : regular;
}

/// Semantic icon map (V-GLB-10). One name per use, not per glyph.
abstract final class AppIcons {
  static const String _regular = 'PhosphorRegular';
  static const String _fill = 'PhosphorFill';

  /// Back / previous navigation.
  static const AppIcon back = AppIcon(
    // Phosphor 'caretLeft'
    IconData(0xe138, fontFamily: _regular, matchTextDirection: true),
    IconData(0xe138, fontFamily: _fill, matchTextDirection: true),
    mirrorInRtl: true,
  );

  /// Forward chevron on drill-in rows.
  static const AppIcon chevronForward = AppIcon(
    // Phosphor 'caretRight'
    IconData(0xe13a, fontFamily: _regular, matchTextDirection: true),
    IconData(0xe13a, fontFamily: _fill, matchTextDirection: true),
    mirrorInRtl: true,
  );

  /// Close a sheet or dialog.
  static const AppIcon close = AppIcon(
    // Phosphor 'x'
    IconData(0xe4f6, fontFamily: _regular),
    IconData(0xe4f6, fontFamily: _fill),
  );

  /// Add / create.
  static const AppIcon add = AppIcon(
    // Phosphor 'plus'
    IconData(0xe3d4, fontFamily: _regular),
    IconData(0xe3d4, fontFamily: _fill),
  );

  /// Settings.
  static const AppIcon settings = AppIcon(
    // Phosphor 'gear'
    IconData(0xe270, fontFamily: _regular),
    IconData(0xe270, fontFamily: _fill),
  );

  /// Overflow menu.
  static const AppIcon more = AppIcon(
    // Phosphor 'dotsThree'
    IconData(0xe1fe, fontFamily: _regular),
    IconData(0xe1fe, fontFamily: _fill),
  );

  /// Search field.
  static const AppIcon search = AppIcon(
    // Phosphor 'magnifyingGlass'
    IconData(0xe30c, fontFamily: _regular),
    IconData(0xe30c, fontFamily: _fill),
  );

  /// Clear a text field or remove a chip.
  static const AppIcon clear = AppIcon(
    // Phosphor 'xCircle'
    IconData(0xe4f8, fontFamily: _regular),
    IconData(0xe4f8, fontFamily: _fill),
  );

  /// Selected-option checkmark.
  static const AppIcon check = AppIcon(
    // Phosphor 'check'
    IconData(0xe182, fontFamily: _regular),
    IconData(0xe182, fontFamily: _fill),
  );

  /// Share.
  static const AppIcon share = AppIcon(
    // Phosphor 'export'
    IconData(0xeaf0, fontFamily: _regular),
    IconData(0xeaf0, fontFamily: _fill),
  );

  /// Copy to clipboard.
  static const AppIcon copy = AppIcon(
    // Phosphor 'copy'
    IconData(0xe1ca, fontFamily: _regular),
    IconData(0xe1ca, fontFamily: _fill),
  );

  /// Delete.
  static const AppIcon delete = AppIcon(
    // Phosphor 'trash'
    IconData(0xe4a6, fontFamily: _regular),
    IconData(0xe4a6, fontFamily: _fill),
  );

  /// Refresh or regenerate.
  static const AppIcon refresh = AppIcon(
    // Phosphor 'arrowsClockwise'
    IconData(0xe094, fontFamily: _regular),
    IconData(0xe094, fontFamily: _fill),
  );

  /// Undo / reset to defaults.
  static const AppIcon undo = AppIcon(
    // Phosphor 'arrowCounterClockwise'
    IconData(0xe038, fontFamily: _regular),
    IconData(0xe038, fontFamily: _fill),
  );

  /// Edit.
  static const AppIcon edit = AppIcon(
    // Phosphor 'pencilSimple'
    IconData(0xe3b4, fontFamily: _regular),
    IconData(0xe3b4, fontFamily: _fill),
  );

  /// Informational notice.
  static const AppIcon info = AppIcon(
    // Phosphor 'info'
    IconData(0xe2ce, fontFamily: _regular),
    IconData(0xe2ce, fontFamily: _fill),
  );

  /// Success status.
  static const AppIcon success = AppIcon(
    // Phosphor 'checkCircle'
    IconData(0xe184, fontFamily: _regular),
    IconData(0xe184, fontFamily: _fill),
  );

  /// Warning status.
  static const AppIcon warning = AppIcon(
    // Phosphor 'warning'
    IconData(0xe4e0, fontFamily: _regular),
    IconData(0xe4e0, fontFamily: _fill),
  );

  /// Error status.
  static const AppIcon error = AppIcon(
    // Phosphor 'warningCircle'
    IconData(0xe4e2, fontFamily: _regular),
    IconData(0xe4e2, fontFamily: _fill),
  );

  /// Locked item.
  static const AppIcon lock = AppIcon(
    // Phosphor 'lock'
    IconData(0xe2fa, fontFamily: _regular),
    IconData(0xe2fa, fontFamily: _fill),
  );

  /// Read-only item or calendar.
  static const AppIcon readOnly = AppIcon(
    // Phosphor 'lock'
    IconData(0xe2fa, fontFamily: _regular),
    IconData(0xe2fa, fontFamily: _fill),
  );

  /// Place; the default place icon.
  static const AppIcon place = AppIcon(
    // Phosphor 'mapPin'
    IconData(0xe316, fontFamily: _regular),
    IconData(0xe316, fontFamily: _fill),
  );

  /// No places / location unavailable (closest to Cupertino map_pin_slash; the package has no slash variant).
  static const AppIcon placeOff = AppIcon(
    // Phosphor 'mapPinLine'
    IconData(0xe318, fontFamily: _regular),
    IconData(0xe318, fontFamily: _fill),
  );

  /// Pinned item.
  static const AppIcon pin = AppIcon(
    // Phosphor 'pushPin'
    IconData(0xe3e2, fontFamily: _regular),
    IconData(0xe3e2, fontFamily: _fill),
  );

  /// Home.
  static const AppIcon home = AppIcon(
    // Phosphor 'house'
    IconData(0xe2c2, fontFamily: _regular),
    IconData(0xe2c2, fontFamily: _fill),
  );

  /// Calendar.
  static const AppIcon calendar = AppIcon(
    // Phosphor 'calendarBlank'
    IconData(0xe10a, fontFamily: _regular),
    IconData(0xe10a, fontFamily: _fill),
  );

  /// Today in the calendar.
  static const AppIcon calendarToday = AppIcon(
    // Phosphor 'calendarDot'
    IconData(0xe7b2, fontFamily: _regular),
    IconData(0xe7b2, fontFamily: _fill),
  );

  /// Add a calendar or event.
  static const AppIcon calendarAdd = AppIcon(
    // Phosphor 'calendarPlus'
    IconData(0xe714, fontFamily: _regular),
    IconData(0xe714, fontFamily: _fill),
  );

  /// Time.
  static const AppIcon clock = AppIcon(
    // Phosphor 'clock'
    IconData(0xe19a, fontFamily: _regular),
    IconData(0xe19a, fontFamily: _fill),
  );

  /// Timer or duration.
  static const AppIcon timer = AppIcon(
    // Phosphor 'timer'
    IconData(0xe492, fontFamily: _regular),
    IconData(0xe492, fontFamily: _fill),
  );

  /// Current location / start navigation.
  static const AppIcon navigation = AppIcon(
    // Phosphor 'navigationArrow'
    IconData(0xeade, fontFamily: _regular),
    IconData(0xeade, fontFamily: _fill),
  );

  /// Directions and the generic travel mode.
  static const AppIcon directions = AppIcon(
    // Phosphor 'navigationArrow'
    IconData(0xeade, fontFamily: _regular),
    IconData(0xeade, fontFamily: _fill),
  );

  /// Compass; app mark and Today.
  static const AppIcon compass = AppIcon(
    // Phosphor 'compass'
    IconData(0xe1c8, fontFamily: _regular),
    IconData(0xe1c8, fontFamily: _fill),
  );

  /// Drive travel mode.
  static const AppIcon car = AppIcon(
    // Phosphor 'car'
    IconData(0xe112, fontFamily: _regular),
    IconData(0xe112, fontFamily: _fill),
  );

  /// Transit travel mode.
  static const AppIcon transit = AppIcon(
    // Phosphor 'train'
    IconData(0xe496, fontFamily: _regular),
    IconData(0xe496, fontFamily: _fill),
  );

  /// Walk travel mode.
  static const AppIcon walk = AppIcon(
    // Phosphor 'personSimpleWalk'
    IconData(0xe73a, fontFamily: _regular),
    IconData(0xe73a, fontFamily: _fill),
  );

  /// Bike travel mode.
  static const AppIcon bike = AppIcon(
    // Phosphor 'bicycle'
    IconData(0xe0d6, fontFamily: _regular),
    IconData(0xe0d6, fontFamily: _fill),
  );

  /// One person.
  static const AppIcon user = AppIcon(
    // Phosphor 'user'
    IconData(0xe4c2, fontFamily: _regular),
    IconData(0xe4c2, fontFamily: _fill),
  );

  /// A few people.
  static const AppIcon users = AppIcon(
    // Phosphor 'users'
    IconData(0xe4d6, fontFamily: _regular),
    IconData(0xe4d6, fontFamily: _fill),
  );

  /// Groups.
  static const AppIcon groups = AppIcon(
    // Phosphor 'usersThree'
    IconData(0xe68e, fontFamily: _regular),
    IconData(0xe68e, fontFamily: _fill),
  );

  /// Group owner role.
  static const AppIcon owner = AppIcon(
    // Phosphor 'crown'
    IconData(0xe614, fontFamily: _regular),
    IconData(0xe614, fontFamily: _fill),
  );

  /// Group editor role.
  static const AppIcon editor = AppIcon(
    // Phosphor 'pencilSimple'
    IconData(0xe3b4, fontFamily: _regular),
    IconData(0xe3b4, fontFamily: _fill),
  );

  /// Group viewer role.
  static const AppIcon viewer = AppIcon(
    // Phosphor 'eye'
    IconData(0xe220, fontFamily: _regular),
    IconData(0xe220, fontFamily: _fill),
  );

  /// Notifications.
  static const AppIcon bell = AppIcon(
    // Phosphor 'bell'
    IconData(0xe0ce, fontFamily: _regular),
    IconData(0xe0ce, fontFamily: _fill),
  );

  /// Reminder.
  static const AppIcon reminder = AppIcon(
    // Phosphor 'alarm'
    IconData(0xe006, fontFamily: _regular),
    IconData(0xe006, fontFamily: _fill),
  );

  /// Voice input.
  static const AppIcon microphone = AppIcon(
    // Phosphor 'microphone'
    IconData(0xe326, fontFamily: _regular),
    IconData(0xe326, fontFamily: _fill),
  );

  /// Spoken announcements.
  static const AppIcon speaker = AppIcon(
    // Phosphor 'speakerHigh'
    IconData(0xe44a, fontFamily: _regular),
    IconData(0xe44a, fontFamily: _fill),
  );

  /// Report a problem (groups).
  static const AppIcon flag = AppIcon(
    // Phosphor 'flag'
    IconData(0xe244, fontFamily: _regular),
    IconData(0xe244, fontFamily: _fill),
  );

  /// Mail; Microsoft calendar source, Contact support.
  static const AppIcon mail = AppIcon(
    // Phosphor 'envelope'
    IconData(0xe214, fontFamily: _regular),
    IconData(0xe214, fontFamily: _fill),
  );

  /// Privacy and data protection.
  static const AppIcon privacy = AppIcon(
    // Phosphor 'shieldCheck'
    IconData(0xe40c, fontFamily: _regular),
    IconData(0xe40c, fontFamily: _fill),
  );

  /// Appearance settings.
  static const AppIcon appearance = AppIcon(
    // Phosphor 'paintBrush'
    IconData(0xe6f0, fontFamily: _regular),
    IconData(0xe6f0, fontFamily: _fill),
  );

  /// Assisted care mode.
  static const AppIcon assistedCare = AppIcon(
    // Phosphor 'heart'
    IconData(0xe2a8, fontFamily: _regular),
    IconData(0xe2a8, fontFamily: _fill),
  );

  /// Scan a QR code.
  static const AppIcon qrScan = AppIcon(
    // Phosphor 'scan'
    IconData(0xebb6, fontFamily: _regular),
    IconData(0xebb6, fontFamily: _fill),
  );

  /// Show a QR code.
  static const AppIcon qr = AppIcon(
    // Phosphor 'qrCode'
    IconData(0xe3e6, fontFamily: _regular),
    IconData(0xe3e6, fontFamily: _fill),
  );

  /// Camera.
  static const AppIcon camera = AppIcon(
    // Phosphor 'camera'
    IconData(0xe10e, fontFamily: _regular),
    IconData(0xe10e, fontFamily: _fill),
  );

  /// Scanner torch.
  static const AppIcon flashlight = AppIcon(
    // Phosphor 'flashlight'
    IconData(0xe246, fontFamily: _regular),
    IconData(0xe246, fontFamily: _fill),
  );

  /// Lightning bolt (energy, fitness).
  static const AppIcon flash = AppIcon(
    // Phosphor 'lightning'
    IconData(0xe2de, fontFamily: _regular),
    IconData(0xe2de, fontFamily: _fill),
  );

  /// Sparkle; automatic or default choice.
  static const AppIcon sparkle = AppIcon(
    // Phosphor 'sparkle'
    IconData(0xe6a2, fontFamily: _regular),
    IconData(0xe6a2, fontFamily: _fill),
  );

  /// Flame (fitness category).
  static const AppIcon flame = AppIcon(
    // Phosphor 'flame'
    IconData(0xe624, fontFamily: _regular),
    IconData(0xe624, fontFamily: _fill),
  );

  /// Care and clinic.
  static const AppIcon bandage = AppIcon(
    // Phosphor 'bandaids'
    IconData(0xe0b2, fontFamily: _regular),
    IconData(0xe0b2, fontFamily: _fill),
  );

  /// Work.
  static const AppIcon briefcase = AppIcon(
    // Phosphor 'briefcase'
    IconData(0xe0ee, fontFamily: _regular),
    IconData(0xe0ee, fontFamily: _fill),
  );

  /// Verified or all done.
  static const AppIcon verified = AppIcon(
    // Phosphor 'sealCheck'
    IconData(0xe606, fontFamily: _regular),
    IconData(0xe606, fontFamily: _fill),
  );

  /// Solid status dot; use fill.
  static const AppIcon dot = AppIcon(
    // Phosphor 'circle'
    IconData(0xe18a, fontFamily: _regular),
    IconData(0xe18a, fontFamily: _fill),
  );

  /// Radio option, unselected; use fill for a solid dot.
  static const AppIcon radioOff = AppIcon(
    // Phosphor 'circle'
    IconData(0xe18a, fontFamily: _regular),
    IconData(0xe18a, fontFamily: _fill),
  );

  /// Radio option, selected (use fill).
  static const AppIcon radioOn = AppIcon(
    // Phosphor 'checkCircle'
    IconData(0xe184, fontFamily: _regular),
    IconData(0xe184, fontFamily: _fill),
  );

  // Place picker (V-PL-12).

  /// Place picker: house.
  static const AppIcon placeHouse = AppIcon(
    // Phosphor 'house'
    IconData(0xe2c2, fontFamily: _regular),
    IconData(0xe2c2, fontFamily: _fill),
  );

  /// Place picker: briefcase.
  static const AppIcon placeBriefcase = AppIcon(
    // Phosphor 'briefcase'
    IconData(0xe0ee, fontFamily: _regular),
    IconData(0xe0ee, fontFamily: _fill),
  );

  /// Place picker: graduation-cap.
  static const AppIcon placeGraduationCap = AppIcon(
    // Phosphor 'graduationCap'
    IconData(0xe62c, fontFamily: _regular),
    IconData(0xe62c, fontFamily: _fill),
  );

  /// Place picker: barbell.
  static const AppIcon placeBarbell = AppIcon(
    // Phosphor 'barbell'
    IconData(0xe0b6, fontFamily: _regular),
    IconData(0xe0b6, fontFamily: _fill),
  );

  /// Place picker: coffee.
  static const AppIcon placeCoffee = AppIcon(
    // Phosphor 'coffee'
    IconData(0xe1c2, fontFamily: _regular),
    IconData(0xe1c2, fontFamily: _fill),
  );

  /// Place picker: first-aid.
  static const AppIcon placeFirstAid = AppIcon(
    // Phosphor 'firstAid'
    IconData(0xe56e, fontFamily: _regular),
    IconData(0xe56e, fontFamily: _fill),
  );

  /// Place picker: shopping-cart.
  static const AppIcon placeShoppingCart = AppIcon(
    // Phosphor 'shoppingCart'
    IconData(0xe41e, fontFamily: _regular),
    IconData(0xe41e, fontFamily: _fill),
  );

  /// Place picker: tree.
  static const AppIcon placeTree = AppIcon(
    // Phosphor 'tree'
    IconData(0xe6da, fontFamily: _regular),
    IconData(0xe6da, fontFamily: _fill),
  );

  /// Place picker: airplane.
  static const AppIcon placeAirplane = AppIcon(
    // Phosphor 'airplane'
    IconData(0xe002, fontFamily: _regular),
    IconData(0xe002, fontFamily: _fill),
  );

  /// Place picker: fork-knife.
  static const AppIcon placeForkKnife = AppIcon(
    // Phosphor 'forkKnife'
    IconData(0xe262, fontFamily: _regular),
    IconData(0xe262, fontFamily: _fill),
  );

  /// Place picker: heart.
  static const AppIcon placeHeart = AppIcon(
    // Phosphor 'heart'
    IconData(0xe2a8, fontFamily: _regular),
    IconData(0xe2a8, fontFamily: _fill),
  );

  /// Place picker: star.
  static const AppIcon placeStar = AppIcon(
    // Phosphor 'star'
    IconData(0xe46a, fontFamily: _regular),
    IconData(0xe46a, fontFamily: _fill),
  );

  /// Place picker: church.
  static const AppIcon placeChurch = AppIcon(
    // Phosphor 'church'
    IconData(0xecea, fontFamily: _regular),
    IconData(0xecea, fontFamily: _fill),
  );

  /// Place picker: book-open.
  static const AppIcon placeBookOpen = AppIcon(
    // Phosphor 'bookOpen'
    IconData(0xe0e6, fontFamily: _regular),
    IconData(0xe0e6, fontFamily: _fill),
  );

  /// Place picker: baby.
  static const AppIcon placeBaby = AppIcon(
    // Phosphor 'baby'
    IconData(0xe774, fontFamily: _regular),
    IconData(0xe774, fontFamily: _fill),
  );

  /// Place picker: dog.
  static const AppIcon placeDog = AppIcon(
    // Phosphor 'dog'
    IconData(0xe74a, fontFamily: _regular),
    IconData(0xe74a, fontFamily: _fill),
  );

  /// Picker keys in V-PL-12 order.
  static const List<String> placeIconKeys = kPlaceIconKeys;

  /// Icon for a stored place key; null or unknown falls back to [place] (map pin).
  static AppIcon placeIcon(String? key) => switch (key) {
    'house' => placeHouse,
    'briefcase' => placeBriefcase,
    'graduation-cap' => placeGraduationCap,
    'barbell' => placeBarbell,
    'coffee' => placeCoffee,
    'first-aid' => placeFirstAid,
    'shopping-cart' => placeShoppingCart,
    'tree' => placeTree,
    'airplane' => placeAirplane,
    'fork-knife' => placeForkKnife,
    'heart' => placeHeart,
    'star' => placeStar,
    'church' => placeChurch,
    'book-open' => placeBookOpen,
    'baby' => placeBaby,
    'dog' => placeDog,
    _ => place,
  };
}

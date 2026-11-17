import 'package:flutter/widgets.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

/// One icon use: Phosphor Regular by default, Fill for selected or active.
@immutable
class AppIcon {
  const AppIcon(this.regular, this.fill, {this.mirrorInRtl = false});

  final IconData regular;
  final IconData fill;

  /// Directional glyph (carets, back, forward arrows): widgets flip it under RTL.
  final bool mirrorInRtl;

  IconData resolve({bool active = false}) => active ? fill : regular;
}

/// Semantic icon map (V-GLB-10). One name per use, not per glyph.
abstract final class AppIcons {
  /// Back / previous navigation.
  static const AppIcon back = AppIcon(
    PhosphorIconsRegular.caretLeft,
    PhosphorIconsFill.caretLeft,
    mirrorInRtl: true,
  );

  /// Forward chevron on drill-in rows.
  static const AppIcon chevronForward = AppIcon(
    PhosphorIconsRegular.caretRight,
    PhosphorIconsFill.caretRight,
    mirrorInRtl: true,
  );

  /// Close a sheet or dialog.
  static const AppIcon close = AppIcon(
    PhosphorIconsRegular.x,
    PhosphorIconsFill.x,
  );

  /// Add / create.
  static const AppIcon add = AppIcon(
    PhosphorIconsRegular.plus,
    PhosphorIconsFill.plus,
  );

  /// Settings.
  static const AppIcon settings = AppIcon(
    PhosphorIconsRegular.gear,
    PhosphorIconsFill.gear,
  );

  /// Overflow menu.
  static const AppIcon more = AppIcon(
    PhosphorIconsRegular.dotsThree,
    PhosphorIconsFill.dotsThree,
  );

  /// Search field.
  static const AppIcon search = AppIcon(
    PhosphorIconsRegular.magnifyingGlass,
    PhosphorIconsFill.magnifyingGlass,
  );

  /// Clear a text field or remove a chip.
  static const AppIcon clear = AppIcon(
    PhosphorIconsRegular.xCircle,
    PhosphorIconsFill.xCircle,
  );

  /// Selected-option checkmark.
  static const AppIcon check = AppIcon(
    PhosphorIconsRegular.check,
    PhosphorIconsFill.check,
  );

  /// Share.
  static const AppIcon share = AppIcon(
    PhosphorIconsRegular.export,
    PhosphorIconsFill.export,
  );

  /// Copy to clipboard.
  static const AppIcon copy = AppIcon(
    PhosphorIconsRegular.copy,
    PhosphorIconsFill.copy,
  );

  /// Delete.
  static const AppIcon delete = AppIcon(
    PhosphorIconsRegular.trash,
    PhosphorIconsFill.trash,
  );

  /// Refresh or regenerate.
  static const AppIcon refresh = AppIcon(
    PhosphorIconsRegular.arrowsClockwise,
    PhosphorIconsFill.arrowsClockwise,
  );

  /// Undo / reset to defaults.
  static const AppIcon undo = AppIcon(
    PhosphorIconsRegular.arrowCounterClockwise,
    PhosphorIconsFill.arrowCounterClockwise,
  );

  /// Edit.
  static const AppIcon edit = AppIcon(
    PhosphorIconsRegular.pencilSimple,
    PhosphorIconsFill.pencilSimple,
  );

  /// Informational notice.
  static const AppIcon info = AppIcon(
    PhosphorIconsRegular.info,
    PhosphorIconsFill.info,
  );

  /// Success status.
  static const AppIcon success = AppIcon(
    PhosphorIconsRegular.checkCircle,
    PhosphorIconsFill.checkCircle,
  );

  /// Warning status.
  static const AppIcon warning = AppIcon(
    PhosphorIconsRegular.warning,
    PhosphorIconsFill.warning,
  );

  /// Error status.
  static const AppIcon error = AppIcon(
    PhosphorIconsRegular.warningCircle,
    PhosphorIconsFill.warningCircle,
  );

  /// Locked item.
  static const AppIcon lock = AppIcon(
    PhosphorIconsRegular.lock,
    PhosphorIconsFill.lock,
  );

  /// Read-only item or calendar.
  static const AppIcon readOnly = AppIcon(
    PhosphorIconsRegular.lock,
    PhosphorIconsFill.lock,
  );

  /// Place; the default place icon.
  static const AppIcon place = AppIcon(
    PhosphorIconsRegular.mapPin,
    PhosphorIconsFill.mapPin,
  );

  /// No places / location unavailable (closest to Cupertino map_pin_slash; the package has no slash variant).
  static const AppIcon placeOff = AppIcon(
    PhosphorIconsRegular.mapPinLine,
    PhosphorIconsFill.mapPinLine,
  );

  /// Pinned item.
  static const AppIcon pin = AppIcon(
    PhosphorIconsRegular.pushPin,
    PhosphorIconsFill.pushPin,
  );

  /// Home.
  static const AppIcon home = AppIcon(
    PhosphorIconsRegular.house,
    PhosphorIconsFill.house,
  );

  /// Calendar.
  static const AppIcon calendar = AppIcon(
    PhosphorIconsRegular.calendarBlank,
    PhosphorIconsFill.calendarBlank,
  );

  /// Today in the calendar.
  static const AppIcon calendarToday = AppIcon(
    PhosphorIconsRegular.calendarDot,
    PhosphorIconsFill.calendarDot,
  );

  /// Add a calendar or event.
  static const AppIcon calendarAdd = AppIcon(
    PhosphorIconsRegular.calendarPlus,
    PhosphorIconsFill.calendarPlus,
  );

  /// Time.
  static const AppIcon clock = AppIcon(
    PhosphorIconsRegular.clock,
    PhosphorIconsFill.clock,
  );

  /// Timer or duration.
  static const AppIcon timer = AppIcon(
    PhosphorIconsRegular.timer,
    PhosphorIconsFill.timer,
  );

  /// Current location / start navigation.
  static const AppIcon navigation = AppIcon(
    PhosphorIconsRegular.navigationArrow,
    PhosphorIconsFill.navigationArrow,
  );

  /// Directions and the generic travel mode.
  static const AppIcon directions = AppIcon(
    PhosphorIconsRegular.navigationArrow,
    PhosphorIconsFill.navigationArrow,
  );

  /// Compass; app mark and Today.
  static const AppIcon compass = AppIcon(
    PhosphorIconsRegular.compass,
    PhosphorIconsFill.compass,
  );

  /// Drive travel mode.
  static const AppIcon car = AppIcon(
    PhosphorIconsRegular.car,
    PhosphorIconsFill.car,
  );

  /// Transit travel mode.
  static const AppIcon transit = AppIcon(
    PhosphorIconsRegular.train,
    PhosphorIconsFill.train,
  );

  /// Walk travel mode.
  static const AppIcon walk = AppIcon(
    PhosphorIconsRegular.personSimpleWalk,
    PhosphorIconsFill.personSimpleWalk,
  );

  /// Bike travel mode.
  static const AppIcon bike = AppIcon(
    PhosphorIconsRegular.bicycle,
    PhosphorIconsFill.bicycle,
  );

  /// One person.
  static const AppIcon user = AppIcon(
    PhosphorIconsRegular.user,
    PhosphorIconsFill.user,
  );

  /// A few people.
  static const AppIcon users = AppIcon(
    PhosphorIconsRegular.users,
    PhosphorIconsFill.users,
  );

  /// Groups.
  static const AppIcon groups = AppIcon(
    PhosphorIconsRegular.usersThree,
    PhosphorIconsFill.usersThree,
  );

  /// Group owner role.
  static const AppIcon owner = AppIcon(
    PhosphorIconsRegular.crown,
    PhosphorIconsFill.crown,
  );

  /// Group editor role.
  static const AppIcon editor = AppIcon(
    PhosphorIconsRegular.pencilSimple,
    PhosphorIconsFill.pencilSimple,
  );

  /// Group viewer role.
  static const AppIcon viewer = AppIcon(
    PhosphorIconsRegular.eye,
    PhosphorIconsFill.eye,
  );

  /// Notifications.
  static const AppIcon bell = AppIcon(
    PhosphorIconsRegular.bell,
    PhosphorIconsFill.bell,
  );

  /// Reminder.
  static const AppIcon reminder = AppIcon(
    PhosphorIconsRegular.alarm,
    PhosphorIconsFill.alarm,
  );

  /// Voice input.
  static const AppIcon microphone = AppIcon(
    PhosphorIconsRegular.microphone,
    PhosphorIconsFill.microphone,
  );

  /// Spoken announcements.
  static const AppIcon speaker = AppIcon(
    PhosphorIconsRegular.speakerHigh,
    PhosphorIconsFill.speakerHigh,
  );

  /// Mail; Microsoft calendar source.
  static const AppIcon mail = AppIcon(
    PhosphorIconsRegular.envelope,
    PhosphorIconsFill.envelope,
  );

  /// Privacy and data protection.
  static const AppIcon privacy = AppIcon(
    PhosphorIconsRegular.shieldCheck,
    PhosphorIconsFill.shieldCheck,
  );

  /// Appearance settings.
  static const AppIcon appearance = AppIcon(
    PhosphorIconsRegular.paintBrush,
    PhosphorIconsFill.paintBrush,
  );

  /// Assisted care mode.
  static const AppIcon assistedCare = AppIcon(
    PhosphorIconsRegular.heart,
    PhosphorIconsFill.heart,
  );

  /// Scan a QR code.
  static const AppIcon qrScan = AppIcon(
    PhosphorIconsRegular.scan,
    PhosphorIconsFill.scan,
  );

  /// Show a QR code.
  static const AppIcon qr = AppIcon(
    PhosphorIconsRegular.qrCode,
    PhosphorIconsFill.qrCode,
  );

  /// Camera.
  static const AppIcon camera = AppIcon(
    PhosphorIconsRegular.camera,
    PhosphorIconsFill.camera,
  );

  /// Scanner torch.
  static const AppIcon flashlight = AppIcon(
    PhosphorIconsRegular.flashlight,
    PhosphorIconsFill.flashlight,
  );

  /// Lightning bolt (energy, fitness).
  static const AppIcon flash = AppIcon(
    PhosphorIconsRegular.lightning,
    PhosphorIconsFill.lightning,
  );

  /// Sparkle; automatic or default choice.
  static const AppIcon sparkle = AppIcon(
    PhosphorIconsRegular.sparkle,
    PhosphorIconsFill.sparkle,
  );

  /// Flame (fitness category).
  static const AppIcon flame = AppIcon(
    PhosphorIconsRegular.flame,
    PhosphorIconsFill.flame,
  );

  /// Care and clinic.
  static const AppIcon bandage = AppIcon(
    PhosphorIconsRegular.bandaids,
    PhosphorIconsFill.bandaids,
  );

  /// Work.
  static const AppIcon briefcase = AppIcon(
    PhosphorIconsRegular.briefcase,
    PhosphorIconsFill.briefcase,
  );

  /// Verified or all done.
  static const AppIcon verified = AppIcon(
    PhosphorIconsRegular.sealCheck,
    PhosphorIconsFill.sealCheck,
  );

  /// Radio option, unselected; use fill for a solid dot.
  static const AppIcon radioOff = AppIcon(
    PhosphorIconsRegular.circle,
    PhosphorIconsFill.circle,
  );

  /// Radio option, selected (use fill).
  static const AppIcon radioOn = AppIcon(
    PhosphorIconsRegular.checkCircle,
    PhosphorIconsFill.checkCircle,
  );

  // Place picker (V-PL-12).

  /// Place picker: house.
  static const AppIcon placeHouse = AppIcon(
    PhosphorIconsRegular.house,
    PhosphorIconsFill.house,
  );

  /// Place picker: briefcase.
  static const AppIcon placeBriefcase = AppIcon(
    PhosphorIconsRegular.briefcase,
    PhosphorIconsFill.briefcase,
  );

  /// Place picker: graduation-cap.
  static const AppIcon placeGraduationCap = AppIcon(
    PhosphorIconsRegular.graduationCap,
    PhosphorIconsFill.graduationCap,
  );

  /// Place picker: barbell.
  static const AppIcon placeBarbell = AppIcon(
    PhosphorIconsRegular.barbell,
    PhosphorIconsFill.barbell,
  );

  /// Place picker: coffee.
  static const AppIcon placeCoffee = AppIcon(
    PhosphorIconsRegular.coffee,
    PhosphorIconsFill.coffee,
  );

  /// Place picker: first-aid.
  static const AppIcon placeFirstAid = AppIcon(
    PhosphorIconsRegular.firstAid,
    PhosphorIconsFill.firstAid,
  );

  /// Place picker: shopping-cart.
  static const AppIcon placeShoppingCart = AppIcon(
    PhosphorIconsRegular.shoppingCart,
    PhosphorIconsFill.shoppingCart,
  );

  /// Place picker: tree.
  static const AppIcon placeTree = AppIcon(
    PhosphorIconsRegular.tree,
    PhosphorIconsFill.tree,
  );

  /// Place picker: airplane.
  static const AppIcon placeAirplane = AppIcon(
    PhosphorIconsRegular.airplane,
    PhosphorIconsFill.airplane,
  );

  /// Place picker: fork-knife.
  static const AppIcon placeForkKnife = AppIcon(
    PhosphorIconsRegular.forkKnife,
    PhosphorIconsFill.forkKnife,
  );

  /// Place picker: heart.
  static const AppIcon placeHeart = AppIcon(
    PhosphorIconsRegular.heart,
    PhosphorIconsFill.heart,
  );

  /// Place picker: star.
  static const AppIcon placeStar = AppIcon(
    PhosphorIconsRegular.star,
    PhosphorIconsFill.star,
  );

  /// Place picker: church.
  static const AppIcon placeChurch = AppIcon(
    PhosphorIconsRegular.church,
    PhosphorIconsFill.church,
  );

  /// Place picker: book-open.
  static const AppIcon placeBookOpen = AppIcon(
    PhosphorIconsRegular.bookOpen,
    PhosphorIconsFill.bookOpen,
  );

  /// Place picker: baby.
  static const AppIcon placeBaby = AppIcon(
    PhosphorIconsRegular.baby,
    PhosphorIconsFill.baby,
  );

  /// Place picker: dog.
  static const AppIcon placeDog = AppIcon(
    PhosphorIconsRegular.dog,
    PhosphorIconsFill.dog,
  );

  /// Picker keys in V-PL-12 order.
  static const List<String> placeIconKeys = <String>[
    'house',
    'briefcase',
    'graduation-cap',
    'barbell',
    'coffee',
    'first-aid',
    'shopping-cart',
    'tree',
    'airplane',
    'fork-knife',
    'heart',
    'star',
    'church',
    'book-open',
    'baby',
    'dog',
  ];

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

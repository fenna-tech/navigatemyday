/// Shared component sizes.
abstract final class AppSizes {
  /// Minimum interactive target, in logical pixels.
  static const double minTapTarget = 48;

  /// Minimum height of AppButton, in logical pixels.
  static const double buttonHeight = 52;

  /// Minimum height of a setting row; rows grow with text.
  static const double rowSetting = 56;

  /// Minimum height of a place row; rows grow with text.
  static const double rowPlace = 74;

  /// Minimum height of an event row; rows grow with text.
  static const double rowEvent = 76;

  /// Visual height of a place pill; the hit area stays [minTapTarget].
  static const double chipPlace = 44;

  /// Height of a text field.
  static const double fieldHeight = 52;

  /// Square icon cell size.
  static const double iconCell = 52;

  /// Sheet grabber width.
  static const double grabberWidth = 36;

  /// Sheet grabber height.
  static const double grabberHeight = 5;

  /// Small avatar diameter.
  static const double avatarSmall = 36;

  /// Large avatar diameter.
  static const double avatarLarge = 40;

  /// QR code size.
  static const double qr = 170;

  /// Small icon size.
  static const double iconSm = 16;

  /// Medium icon size.
  static const double iconMd = 20;

  /// Large icon size.
  static const double iconLg = 24;

  /// Extra large icon size.
  static const double iconXl = 28;

  /// Color dot diameter.
  static const double colorDot = 12;

  /// Spinner diameter.
  static const double spinner = 20;

  /// Square icon badge size in setting rows.
  static const double settingBadge = 32;

  /// Skeleton text line height.
  static const double skeletonLine = 14;

  /// Skeleton hero block height.
  static const double skeletonHero = 160;

  /// Theme card preview height.
  static const double themeCardPreview = 72;

  /// Maximum content width on wide layouts.
  static const double contentMaxWidth = 640;

  // Nav bar metrics are legacy values kept until the redesign.

  /// Bottom navigation bar minimum height, in logical pixels.
  static const double navBarHeight = 52;

  /// Bottom navigation bar icon size.
  static const double navBarIconSize = 22;

  /// Gap between the nav bar icon and its label.
  static const double navBarLabelGap = 3;

  /// Bottom navigation bar label font size.
  static const double navBarLabelFontSize = 10;
}

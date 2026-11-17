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

  // Nav pill (v2, V-NAV-3, V-NAV-15).

  /// Minimum nav pill height; the pill grows with text.
  static const double navPillHeight = 68;

  /// Nav pill width at 393 dp; the pill is at most screen width minus
  /// 2 x [navPillScreenMargin].
  static const double navPillWidth = 296;

  /// Minimum width of one nav pill item.
  static const double navPillItemWidth = 92;

  /// Gap between the nav pill and the bottom safe inset.
  static const double navPillBottomGap = 8;

  /// Minimum margin between the nav pill and each screen edge.
  static const double navPillScreenMargin = 16;

  /// Horizontal padding inside a nav pill item.
  static const double navPillItemPadding = 8;

  /// Horizontal item padding when a label measures wider (V-NAV-15).
  static const double navPillItemPaddingTight = 4;

  /// Padding between the nav pill edge and its items.
  static const double navPillPadding = 6;

  /// Nav pill item icon size.
  static const double navPillIconSize = 22;

  /// Nav pill background blur.
  static const double navPillBlur = 20;

  /// Nav pill shadow blur.
  static const double navPillShadowBlur = 24;

  /// Nav pill shadow vertical offset.
  static const double navPillShadowY = 8;

  // Legacy nav bar metrics; R3-2 removes the last use.

  /// Bottom navigation bar minimum height, in logical pixels.
  @Deprecated('R3: replaced by navPill*')
  static const double navBarHeight = 52;

  /// Bottom navigation bar icon size.
  @Deprecated('R3: replaced by navPill*')
  static const double navBarIconSize = 22;

  /// Gap between the nav bar icon and its label.
  @Deprecated('R3: replaced by navPill*')
  static const double navBarLabelGap = 3;

  /// Bottom navigation bar label font size.
  @Deprecated('R3: replaced by navPill*')
  static const double navBarLabelFontSize = 10;
}

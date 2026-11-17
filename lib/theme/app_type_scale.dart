/// Font sizes used by the v2 design (Figma page `v2`,
/// `docs/design/v2/flow.md`). Weights are set per component. The font is the
/// platform system font (SF Pro on iOS, Roboto on Android); Inter in Figma is
/// a stand-in, so no `fontFamily` is set anywhere.
abstract final class AppFontSize {
  static const double caption = 12;
  static const double footnote = 13;
  static const double subhead = 14;
  static const double callout = 15;
  static const double body = 16;
  static const double headline = 17;
  static const double title3 = 20;
  static const double title2 = 22;
  static const double display3 = 30;
  static const double display2 = 32;
  static const double display1 = 34;
}

import 'package:flutter_test/flutter_test.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/ui/app_pressable.dart';

/// The 48 dp back chevron of a v2 `LargeTitleBar` (every Settings page).
///
/// The v2 bar has no tooltip: the control is an `AppPressable` around the
/// back icon, labelled "Back" for assistive technology (`uiBack`).
Finder largeTitleBackButton() => find.ancestor(
  of: find.byIcon(AppIcons.back.regular),
  matching: find.byType(AppPressable),
);

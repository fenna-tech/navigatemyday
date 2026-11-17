import 'package:flutter/widgets.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/ui/app_radio_row.dart';

/// v2 `row/checkbox` (Figma 119:31). Multi-select option row; same layout as
/// `AppRadioRow` with a check glyph. [readOnly] shows the lock and "Read-only"
/// text; the row stays tappable when [onTap] is given.
class AppCheckboxRow extends StatelessWidget {
  const AppCheckboxRow({
    super.key,
    required this.title,
    this.subtitle,
    required this.checked,
    required this.onTap,
    this.leading,
    this.readOnly = false,
    this.disabledHint,
  });

  final String title;
  final String? subtitle;
  final bool checked;
  final VoidCallback? onTap;
  final Widget? leading;
  final bool readOnly;
  final String? disabledHint;

  @override
  Widget build(BuildContext context) {
    return AppChoiceRowBase(
      title: title,
      subtitle: subtitle,
      checked: checked,
      onTap: onTap,
      leading: leading,
      readOnly: readOnly,
      onGlyph: AppIcons.success,
      exclusiveGroup: false,
      disabledHint: disabledHint,
    );
  }
}

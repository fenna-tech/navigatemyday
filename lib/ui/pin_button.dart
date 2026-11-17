import 'package:flutter/material.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_pressable.dart';

/// v2 `btn/pin` (Figma 121:164). Circular 48x48 pin toggle for a place.
class PinButton extends StatelessWidget {
  const PinButton({
    super.key,
    required this.pinned,
    required this.onChanged,
    required this.placeName,
  });

  final bool pinned;
  final ValueChanged<bool>? onChanged;
  final String placeName;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final enabled = onChanged != null;
    Widget button = AppPressable(
      onPressed: enabled ? () => onChanged!(!pinned) : null,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: SizedBox(
        width: AppSizes.minTapTarget,
        height: AppSizes.minTapTarget,
        child: Center(
          child: Icon(
            AppIcons.pin.resolve(active: pinned),
            size: AppSizes.iconLg,
            color: pinned ? palette.primary : palette.mutedForeground,
          ),
        ),
      ),
    );
    if (!enabled) {
      button = Opacity(opacity: AppOpacity.disabled, child: button);
    }
    return Semantics(
      button: true,
      toggled: pinned,
      enabled: enabled,
      onTap: onChanged == null ? null : () => onChanged!(!pinned),
      label: AppLocalizations.of(context).uiPinToHome(placeName),
      child: ExcludeSemantics(child: button),
    );
  }
}

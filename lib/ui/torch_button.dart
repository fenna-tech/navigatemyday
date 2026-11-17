import 'package:flutter/material.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_pressable.dart';

/// v2 `groups/torch` (Figma 140:5985): the 48 dp flashlight toggle on the QR
/// scan sheet. [onChanged] null disables it.
class TorchButton extends StatelessWidget {
  const TorchButton({super.key, required this.on, required this.onChanged});

  final bool on;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final enabled = onChanged != null;
    final radius = BorderRadius.circular(AppRadius.pill);
    void toggle() => onChanged?.call(!on);

    return Semantics(
      button: true,
      toggled: on,
      enabled: enabled,
      label: AppLocalizations.of(context).uiFlashlight,
      onTap: enabled ? toggle : null,
      child: ExcludeSemantics(
        child: Opacity(
          opacity: enabled ? 1 : AppOpacity.disabled,
          child: SizedBox.square(
            dimension: AppSizes.minTapTarget,
            child: AppPressable(
              onPressed: enabled ? toggle : null,
              borderRadius: radius,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: on ? palette.primaryFill : palette.surface,
                  shape: BoxShape.circle,
                  border: on
                      ? null
                      : Border.all(
                          color: palette.borderStrong,
                          width: AppStroke.hairline,
                        ),
                ),
                child: Center(
                  child: Icon(
                    AppIcons.flashlight.resolve(active: on),
                    size: AppSizes.iconLg,
                    color: on ? palette.primaryForeground : palette.foreground,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

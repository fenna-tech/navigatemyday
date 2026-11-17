import 'package:flutter/material.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// v2 `groups/qr-placeholder` (Figma 138:4340). Real QR code on a light tile
/// in both modes (tile `foreground` with `background` modules in dark).
class InviteQr extends StatelessWidget {
  const InviteQr({super.key, required this.data, required this.semanticLabel});

  final String data;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tile = dark ? palette.foreground : palette.surface;
    final modules = dark ? palette.background : palette.foreground;
    return Semantics(
      image: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tile,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: QrImageView(
          data: data,
          size: AppSizes.qr,
          padding: const EdgeInsets.all(AppSpacing.md),
          backgroundColor: Colors.transparent,
          eyeStyle: QrEyeStyle(eyeShape: QrEyeShape.square, color: modules),
          dataModuleStyle: QrDataModuleStyle(
            dataModuleShape: QrDataModuleShape.square,
            color: modules,
          ),
        ),
      ),
    );
  }
}

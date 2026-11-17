import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:navigatemyday/data/links/join_link.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/torch_button.dart';

/// What the QR scanner sheet returns. Closing it any other way returns null.
sealed class QrScanResult {
  const QrScanResult();
}

/// An invite code read from a QR code (already uppercased and validated).
final class QrScannedCode extends QrScanResult {
  const QrScannedCode(this.code);

  final String code;
}

/// The user chose to type the code by hand.
final class QrManualEntry extends QrScanResult {
  const QrManualEntry();
}

/// Builds a stand-in for the camera preview; receives the raw-value callback.
typedef QrScannerBuilder = Widget Function(ValueChanged<String> onRawValue);

/// Bottom sheet with a camera preview that reads a group invite QR code (v2,
/// Figma 140:5988). The live camera is uncontrolled, so every overlay text and
/// the viewfinder outline sit on a `scrim` layer of at least 0.6 and the area
/// outside the viewfinder is dimmed (V-GR-8, A11Y-GR-7).
class QrScanSheet extends StatefulWidget {
  const QrScanSheet({super.key, @visibleForTesting this.scannerOverride});

  /// Replaces the camera preview in tests. Receives the raw-value callback.
  final QrScannerBuilder? scannerOverride;

  static Future<QrScanResult?> show(
    BuildContext context, {
    QrScannerBuilder? scannerOverride,
  }) {
    return showModalBottomSheet<QrScanResult>(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.palette.surface,
      builder: (ctx) => FractionallySizedBox(
        heightFactor: 0.9,
        child: QrScanSheet(scannerOverride: scannerOverride),
      ),
    );
  }

  @override
  State<QrScanSheet> createState() => _QrScanSheetState();
}

class _QrScanSheetState extends State<QrScanSheet> {
  /// Alpha of the scrim layer over the camera (>= 0.6, A11Y-GR-7).
  static const double _scrimAlpha = 0.6;

  /// Cancel button minimum width (A11Y-GR-7: 74 x 48).
  static const double _cancelMinWidth = 74;

  /// Smallest height of the viewfinder area before the sheet scrolls.
  static const double _minViewfinderArea = 200;

  // Traversal order: "Enter code instead" comes before the preview.
  static const double _orderTitle = 0;
  static const double _orderCancel = 1;
  static const double _orderMessage = 2;
  static const double _orderEnterCode = 3;
  static const double _orderTorch = 4;
  static const double _orderPreview = 5;

  MobileScannerController? _controller;
  final ValueNotifier<MobileScannerException?> _error =
      ValueNotifier<MobileScannerException?>(null);
  bool _showNotInvite = false;
  bool _popped = false;

  @override
  void initState() {
    super.initState();
    if (widget.scannerOverride == null) {
      _controller = MobileScannerController(
        formats: const <BarcodeFormat>[BarcodeFormat.qrCode],
        detectionSpeed: DetectionSpeed.noDuplicates,
      );
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _error.dispose();
    super.dispose();
  }

  void _onRaw(String raw) {
    if (_popped || !mounted) return;
    final code = JoinLinks.codeFromText(raw);
    if (code == null) {
      // The message stays until the next scan.
      setState(() => _showNotInvite = true);
      A11yAnnouncer.announce(
        context,
        AppLocalizations.of(context).qrScanNotInvite,
      );
      return;
    }
    _popped = true;
    Navigator.of(context).pop<QrScanResult>(QrScannedCode(code));
  }

  void _onDetect(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw != null) _onRaw(raw);
    }
  }

  void _manualEntry() {
    if (_popped) return;
    _popped = true;
    Navigator.of(context).pop<QrScanResult>(const QrManualEntry());
  }

  Widget _buildPreview(AppLocalizations l10n) {
    final override = widget.scannerOverride;
    if (override != null) return override(_onRaw);
    return MobileScanner(
      controller: _controller,
      onDetect: _onDetect,
      errorBuilder: (ctx, error) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _error.value?.errorCode != error.errorCode) {
            _error.value = error;
          }
        });
        return ColoredBox(color: ctx.palette.surface);
      },
    );
  }

  Widget _ordered(double order, Widget child) =>
      Semantics(container: true, sortKey: OrdinalSortKey(order), child: child);

  Widget _buildTorch() {
    final controller = _controller;
    if (controller == null) return const SizedBox.shrink();
    return ValueListenableBuilder<MobileScannerState>(
      valueListenable: controller,
      builder: (context, state, _) {
        if (state.torchState == TorchState.unavailable) {
          return const SizedBox.shrink();
        }
        return _ordered(
          _orderTorch,
          TorchButton(
            on: state.torchState == TorchState.on,
            onChanged: (_) => unawaited(controller.toggleTorch()),
          ),
        );
      },
    );
  }

  Widget _buildErrorPanel(
    BuildContext context,
    AppLocalizations l10n,
    MobileScannerException error,
    Color fg,
  ) {
    final palette = context.palette;
    final denied = error.errorCode == MobileScannerErrorCode.permissionDenied;
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ExcludeSemantics(
              child: Icon(
                AppIcons.camera.regular,
                color: palette.mutedForeground,
                size: AppSizes.minTapTarget,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              denied
                  ? l10n.qrScanPermissionDenied
                  : l10n.qrScanCameraUnavailable,
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(color: fg),
            ),
            if (denied) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.qrScanPermissionDeniedBody,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: palette.mutedForeground,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return ValueListenableBuilder<MobileScannerException?>(
      valueListenable: _error,
      builder: (context, error, _) {
        final live = error == null;
        // Over the live camera: scrim layer with light text. Without a camera:
        // the plain surface with normal text.
        final layer = live
            ? palette.scrim.withValues(alpha: _scrimAlpha)
            : palette.surface;
        final fg = live ? palette.onAccent : palette.foreground;

        final header = ColoredBox(
          color: layer,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(
              start: AppSpacing.lg,
              end: AppSpacing.sm,
              top: AppSpacing.sm,
              bottom: AppSpacing.sm,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: _ordered(
                    _orderTitle,
                    Semantics(
                      header: true,
                      child: Text(
                        l10n.qrScanTitle,
                        style: textTheme.titleLarge?.copyWith(color: fg),
                      ),
                    ),
                  ),
                ),
                _ordered(
                  _orderCancel,
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: fg,
                      minimumSize: const Size(
                        _cancelMinWidth,
                        AppSizes.minTapTarget,
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop<QrScanResult>(),
                    child: Text(l10n.qrScanCancel),
                  ),
                ),
              ],
            ),
          ),
        );

        final middle = live
            ? ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: _minViewfinderArea,
                ),
                child: CustomPaint(
                  painter: _ViewfinderPainter(
                    scrim: layer,
                    outline: palette.onAccent,
                    margin: AppSpacing.lg,
                    radius: AppRadius.lg,
                    strokeWidth: AppStroke.selected,
                  ),
                  child: const SizedBox.expand(),
                ),
              )
            : _buildErrorPanel(context, l10n, error, fg);

        final footer = ColoredBox(
          color: layer,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (live)
                  _ordered(
                    _orderMessage,
                    Semantics(
                      liveRegion: _showNotInvite,
                      child: Text(
                        _showNotInvite ? l10n.qrScanNotInvite : l10n.qrScanHint,
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(color: fg),
                      ),
                    ),
                  ),
                if (live) ...<Widget>[
                  const SizedBox(height: AppSpacing.sm),
                  Center(child: _buildTorch()),
                ],
                const SizedBox(height: AppSpacing.sm),
                _ordered(
                  _orderEnterCode,
                  AppButton(
                    label: l10n.qrScanEnterCode,
                    kind: AppButtonKind.secondary,
                    expand: true,
                    onPressed: _manualEntry,
                  ),
                ),
              ],
            ),
          ),
        );

        final preview = _ordered(
          _orderPreview,
          live
              ? Semantics(
                  label: l10n.groupsScanViewfinder,
                  image: true,
                  child: _buildPreview(l10n),
                )
              : ExcludeSemantics(child: _buildPreview(l10n)),
        );

        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Positioned.fill(child: preview),
            // Scrolls when the content does not fit (large text, small
            // screens); normal sizes fill the sheet.
            _ordered(
              _orderTitle,
              LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          header,
                          Expanded(child: middle),
                          footer,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Scrim over the camera with a rounded square hole (the viewfinder) and its
/// outline.
class _ViewfinderPainter extends CustomPainter {
  const _ViewfinderPainter({
    required this.scrim,
    required this.outline,
    required this.margin,
    required this.radius,
    required this.strokeWidth,
  });

  final Color scrim;
  final Color outline;
  final double margin;
  final double radius;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final side = (size.shortestSide - 2 * margin).clamp(0.0, double.infinity);
    final hole = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: size.center(Offset.zero),
        width: side,
        height: side,
      ),
      Radius.circular(radius),
    );
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(hole);
    canvas.drawPath(path, Paint()..color = scrim);
    canvas.drawRRect(
      hole,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = outline,
    );
  }

  @override
  bool shouldRepaint(_ViewfinderPainter old) =>
      old.scrim != scrim ||
      old.outline != outline ||
      old.margin != margin ||
      old.radius != radius ||
      old.strokeWidth != strokeWidth;
}

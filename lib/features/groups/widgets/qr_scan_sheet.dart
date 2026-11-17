import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:navigatemyday/data/links/join_link.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_icons.dart';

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

/// Bottom sheet with a camera preview that reads a group invite QR code.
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
  static const Duration _messageDuration = Duration(seconds: 3);

  MobileScannerController? _controller;
  Timer? _messageTimer;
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
    _messageTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  void _onRaw(String raw) {
    if (_popped || !mounted) return;
    final code = JoinLinks.codeFromText(raw);
    if (code == null) {
      _messageTimer?.cancel();
      setState(() => _showNotInvite = true);
      _messageTimer = Timer(_messageDuration, () {
        if (mounted) setState(() => _showNotInvite = false);
      });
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

  Widget _buildError(
    BuildContext context,
    MobileScannerException error,
    AppLocalizations l10n,
  ) {
    final palette = context.palette;
    final denied = error.errorCode == MobileScannerErrorCode.permissionDenied;
    return ColoredBox(
      color: palette.background,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                AppIcons.camera.regular,
                color: palette.mutedForeground,
                size: AppSizes.minTapTarget,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                denied
                    ? l10n.qrScanPermissionDenied
                    : l10n.qrScanCameraUnavailable,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: palette.foreground),
              ),
              if (denied) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.qrScanPermissionDeniedBody,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: palette.mutedForeground),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreview(BuildContext context, AppLocalizations l10n) {
    final override = widget.scannerOverride;
    if (override != null) return override(_onRaw);
    return MobileScanner(
      controller: _controller,
      onDetect: _onDetect,
      errorBuilder: (ctx, error) => _buildError(ctx, error, l10n),
    );
  }

  Widget _buildTorchButton(AppLocalizations l10n) {
    final controller = _controller;
    if (controller == null) return const SizedBox.shrink();
    final palette = context.palette;
    return ValueListenableBuilder<MobileScannerState>(
      valueListenable: controller,
      builder: (context, state, _) {
        if (state.torchState == TorchState.unavailable) {
          return const SizedBox.shrink();
        }
        final on = state.torchState == TorchState.on;
        final label = on ? l10n.qrScanTorchOff : l10n.qrScanTorchOn;
        return IconButton(
          tooltip: label,
          constraints: const BoxConstraints(
            minWidth: AppSizes.minTapTarget,
            minHeight: AppSizes.minTapTarget,
          ),
          onPressed: () => unawaited(controller.toggleTorch()),
          icon: Icon(
            AppIcons.flashlight.resolve(active: on),
            color: palette.primary,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    l10n.qrScanTitle,
                    style: textTheme.titleLarge?.copyWith(
                      color: palette.foreground,
                    ),
                  ),
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(
                    AppSizes.minTapTarget,
                    AppSizes.minTapTarget,
                  ),
                ),
                onPressed: () => Navigator.of(context).pop<QrScanResult>(),
                child: Text(l10n.qrScanCancel),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      child: _buildPreview(context, l10n),
                    ),
                    IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          border: Border.all(
                            color: palette.primary,
                            width: AppStroke.selected,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (_showNotInvite)
            Semantics(
              liveRegion: true,
              child: Text(
                l10n.qrScanNotInvite,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(color: palette.error),
              ),
            )
          else
            Text(
              l10n.qrScanHint,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: palette.mutedForeground,
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          Center(child: _buildTorchButton(l10n)),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(AppSizes.minTapTarget),
            ),
            onPressed: _manualEntry,
            child: Text(l10n.qrScanEnterCode),
          ),
        ],
      ),
    );
  }
}

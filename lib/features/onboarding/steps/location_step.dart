import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/features/onboarding/widgets/onboarding_step_scaffold.dart';
import 'package:navigatemyday/features/settings/providers/permission_status_provider.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_button.dart';

// no token: icon tile and glyph on the permission steps (frame 124:776).
const double _iconTileSize = 72;
const double _iconGlyphSize = 40;

/// Step 3 of 6: Location (V-ONB-5). "Allow location" asks the OS and moves on
/// whatever the answer; "Not now" moves on without asking.
class LocationStep extends ConsumerStatefulWidget {
  const LocationStep({
    super.key,
    required this.headingFocusNode,
    required this.onNext,
    required this.onBack,
    this.onBusyChanged,
    this.reverse = false,
  });

  final FocusNode headingFocusNode;
  final VoidCallback onNext;
  final VoidCallback onBack;

  /// Reports a pending request so the flow can swallow Back meanwhile.
  final ValueChanged<bool>? onBusyChanged;
  final bool reverse;

  @override
  ConsumerState<LocationStep> createState() => _LocationStepState();
}

class _LocationStepState extends ConsumerState<LocationStep> {
  bool _requesting = false;

  Future<void> _allow() async {
    if (_requesting) return;
    setState(() => _requesting = true);
    widget.onBusyChanged?.call(true);
    try {
      await ref
          .read(permissionStatusNotifierProvider.notifier)
          .requestLocation();
    } on Object {
      // A failed request counts as not granted; the step moves on either way.
    }
    if (!mounted) return;
    widget.onNext();
  }

  void _notNow() {
    if (_requesting) return;
    widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    return OnboardingStepScaffold(
      step: 3,
      heading: l10n.onbLocationTitle,
      headingFocusNode: widget.headingFocusNode,
      body: l10n.onbLocationBody,
      reverse: widget.reverse,
      onBack: widget.onBack,
      visual: Align(
        alignment: AlignmentDirectional.centerStart,
        child: ExcludeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: palette.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.xl),
            ),
            child: SizedBox(
              width: _iconTileSize,
              height: _iconTileSize,
              child: Icon(
                AppIcons.navigation.fill,
                size: _iconGlyphSize,
                color: palette.primarySoftForeground,
              ),
            ),
          ),
        ),
      ),
      primaryAction: AppButton(
        label: l10n.onbAllowLocation,
        expand: true,
        loading: _requesting,
        onPressed: _allow,
      ),
      secondaryAction: AppButton(
        label: l10n.onbNotNow,
        kind: AppButtonKind.text,
        expand: true,
        onPressed: _notNow,
      ),
    );
  }
}

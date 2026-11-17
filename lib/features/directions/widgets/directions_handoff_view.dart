import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/app_button.dart';

/// v2 "Starting directions" hand-off view (V-DIR-5, A11Y-DIR-4). Full-screen
/// status shown while the maps app opens. Escape and the system back action
/// call [onCancel]. Presentational only: it announces nothing itself.
class DirectionsHandoffView extends StatelessWidget {
  const DirectionsHandoffView({
    super.key,
    required this.mapsAppName,
    required this.onCancel,
  });

  /// e.g. "Apple Maps".
  final String mapsAppName;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);

    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: l10n.directionsOpeningAnnouncement(mapsAppName),
      onDismiss: onCancel,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) onCancel();
        },
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): onCancel,
          },
          // Holds focus so Escape reaches the shortcut above without a Tab. The
          // node is not traversable, so Cancel stays the first control.
          child: Focus(
            autofocus: true,
            skipTraversal: true,
            includeSemantics: false,
            child: ColoredBox(
              color: palette.background,
              child: SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                maxWidth: AppSizes.contentMaxWidth,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Semantics(
                                    label: l10n.directionsOpeningAnnouncement(
                                      mapsAppName,
                                    ),
                                    excludeSemantics: true,
                                    child: SizedBox(
                                      width: AppSizes.iconXl,
                                      height: AppSizes.iconXl,
                                      child: CircularProgressIndicator(
                                        strokeWidth: AppStroke.selected,
                                        color: palette.primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.lg),
                                  ExcludeSemantics(
                                    child: Text(
                                      l10n.directionsOpening(mapsAppName),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: AppFontSize.body,
                                        color: palette.foreground,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xl),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      minHeight: AppSizes.buttonHeight,
                                    ),
                                    child: AppButton(
                                      kind: AppButtonKind.text,
                                      label: l10n.commonCancel,
                                      onPressed: onCancel,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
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

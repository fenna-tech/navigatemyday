import 'package:flutter/material.dart';
import 'package:navigatemyday/features/onboarding/widgets/onboarding_step_scaffold.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/app_button.dart';

// no token: app icon tile and glyph on Welcome (frame 124:644).
const double _iconTileSize = 88;
const double _iconGlyphSize = 48;

/// Step 1 of 6: Welcome (V-ONB-3). Three feature cards, Continue, and the
/// "Join a shared group" text button. No Back.
class WelcomeStep extends StatefulWidget {
  const WelcomeStep({
    super.key,
    required this.headingFocusNode,
    required this.onContinue,
    required this.onJoinGroup,
    this.reverse = false,
  });

  final FocusNode headingFocusNode;
  final VoidCallback onContinue;
  final VoidCallback onJoinGroup;
  final bool reverse;

  @override
  State<WelcomeStep> createState() => _WelcomeStepState();
}

class _WelcomeStepState extends State<WelcomeStep> {
  bool _joining = false;

  void _join() {
    if (_joining) return;
    _joining = true;
    widget.onJoinGroup();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    return OnboardingStepScaffold(
      step: 1,
      heading: l10n.onbWelcomeTitle,
      headingFocusNode: widget.headingFocusNode,
      body: l10n.onbWelcomeBody,
      reverse: widget.reverse,
      visual: Align(
        alignment: AlignmentDirectional.centerStart,
        // Decorative: the app icon carries no information (A11Y-ONB-4).
        child: ExcludeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: palette.primaryFill,
              borderRadius: BorderRadius.circular(AppRadius.xl),
            ),
            child: SizedBox(
              width: _iconTileSize,
              height: _iconTileSize,
              child: Icon(
                AppIcons.compass.fill,
                size: _iconGlyphSize,
                color: palette.primaryForeground,
              ),
            ),
          ),
        ),
      ),
      primaryAction: AppButton(
        label: l10n.onboardingContinue,
        expand: true,
        onPressed: widget.onContinue,
      ),
      secondaryAction: AppButton(
        label: l10n.onboardingJoinGroup,
        kind: AppButtonKind.text,
        expand: true,
        onPressed: _join,
      ),
      children: [
        _FeatureCard(
          icon: AppIcons.calendarToday,
          title: l10n.onbFeatureNextTitle,
          body: l10n.onbFeatureNextBody,
        ),
        _FeatureCard(
          icon: AppIcons.place,
          title: l10n.onbFeaturePlacesTitle,
          body: l10n.onbFeaturePlacesBody,
        ),
        _FeatureCard(
          icon: AppIcons.groups,
          title: l10n.onbFeatureGroupsTitle,
          body: l10n.onbFeatureGroupsBody,
        ),
      ],
    );
  }
}

/// Icon, title and body as one merged text node; the icon is decorative and
/// the card is not a button (A11Y-ONB-4).
class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final AppIcon icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return MergeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: palette.border, width: AppStroke.hairline),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.primarySoft,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: SizedBox(
                    width: AppSizes.settingBadge,
                    height: AppSizes.settingBadge,
                    child: Icon(
                      icon.regular,
                      size: AppSizes.iconMd,
                      color: palette.primarySoftForeground,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTextStyles.rowTitle(palette)),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      body,
                      style: TextStyle(
                        fontSize: AppFontSize.callout,
                        color: palette.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

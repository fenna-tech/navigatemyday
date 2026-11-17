import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:navigatemyday/features/onboarding/widgets/onboarding_entrance.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/ui/step_progress.dart';

/// Shared chrome of the six Onboarding v2 steps (spec 8.1, V-ONB-2,
/// V-ONB-15, A11Y-ONB-2/3/10, A11Y-GLB-8).
///
/// Top row (Back + progress), scrolling content, and an action bar pinned at
/// the bottom. When the measured action bar is taller than a third of the
/// available height (text 2.0 on 320 x 640, landscape) the bar scrolls with
/// the content instead.
class OnboardingStepScaffold extends StatefulWidget {
  const OnboardingStepScaffold({
    super.key,
    required this.step,
    this.total = 6,
    required this.heading,
    required this.headingFocusNode,
    this.body,
    this.visual,
    this.children = const [],
    required this.primaryAction,
    this.secondaryAction,
    this.onBack,
    this.animate = true,
    this.reverse = false,
  });

  final int step;
  final int total;
  final String heading;
  final FocusNode headingFocusNode;
  final String? body;
  final Widget? visual;
  final List<Widget> children;
  final Widget primaryAction;
  final Widget? secondaryAction;
  final VoidCallback? onBack;
  final bool animate;

  /// Back navigation: the entrance fades only, without the rise (V-ONB-14).
  final bool reverse;

  @override
  State<OnboardingStepScaffold> createState() => _OnboardingStepScaffoldState();
}

class _OnboardingStepScaffoldState extends State<OnboardingStepScaffold> {
  // Keeps the bar's subtree alive when it moves between pinned and scrolling.
  final GlobalKey _barKey = GlobalKey();
  double _barHeight = 0;

  void _onBarHeight(double height) {
    if ((height - _barHeight).abs() < 0.5 || !mounted) return;
    setState(() => _barHeight = height);
  }

  Widget _heading(BuildContext context) {
    final palette = context.palette;
    return Focus(
      focusNode: widget.headingFocusNode,
      skipTraversal: true,
      child: Semantics(
        header: true,
        child: Text(widget.heading, style: AppTextStyles.largeTitle(palette)),
      ),
    );
  }

  List<Widget> _blocks(BuildContext context) {
    final palette = context.palette;
    return [
      if (widget.visual != null)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
          child: widget.visual,
        ),
      _heading(context),
      if (widget.body != null)
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm),
          child: Text(
            widget.body!,
            style: TextStyle(
              fontSize: AppFontSize.body,
              color: palette.mutedForeground,
            ),
          ),
        ),
      for (final child in widget.children)
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.lg),
          child: child,
        ),
    ];
  }

  Widget _actionBar() {
    return KeyedSubtree(
      key: _barKey,
      child: _MeasureSize(
        onChange: _onBarHeight,
        child: Padding(
          padding: const EdgeInsets.only(
            top: AppSpacing.md,
            bottom: AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              widget.primaryAction,
              if (widget.secondaryAction != null) ...[
                const SizedBox(height: AppSpacing.md),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppSizes.buttonHeight,
                  ),
                  child: widget.secondaryAction!,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final blocks = _blocks(context);
    final content = widget.animate
        ? OnboardingEntrance(reverse: widget.reverse, children: blocks)
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: blocks,
          );
    return Scaffold(
      backgroundColor: context.palette.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSizes.contentMaxWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // The bar's height does not depend on the mode (same
                  // width), and the viewport height used here is the full
                  // available height, so this decision cannot flip-flop.
                  final inside =
                      _barHeight * 3 > constraints.maxHeight &&
                      constraints.maxHeight.isFinite;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _TopRow(
                        step: widget.step,
                        total: widget.total,
                        onBack: widget.onBack,
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.only(
                            top: AppSpacing.lg,
                            bottom: AppSpacing.lg,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [content, if (inside) _actionBar()],
                          ),
                        ),
                      ),
                      if (!inside) _actionBar(),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TopRow extends StatelessWidget {
  const _TopRow({required this.step, required this.total, this.onBack});

  final int step;
  final int total;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    const slot = SizedBox(
      width: AppSizes.minTapTarget,
      height: AppSizes.minTapTarget,
    );
    return Row(
      children: [
        if (onBack != null) _BackButton(onBack: onBack!) else slot,
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: StepProgress(step: step, total: total),
        ),
        const SizedBox(width: AppSpacing.sm),
        const ExcludeSemantics(child: slot),
      ],
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: AppLocalizations.of(context).onboardingBackTooltip,
      onTap: onBack,
      excludeSemantics: true,
      child: SizedBox(
        width: AppSizes.minTapTarget,
        height: AppSizes.minTapTarget,
        child: AppPressable(
          onPressed: onBack,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: Center(
            child: Icon(
              AppIcons.back.regular,
              size: AppSizes.iconLg,
              color: context.palette.primary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Reports its child's height after layout, once per change, from a
/// post-frame callback (no layout-phase setState).
class _MeasureSize extends SingleChildRenderObjectWidget {
  const _MeasureSize({required this.onChange, required super.child});

  final ValueChanged<double> onChange;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeasureSize(onChange);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderMeasureSize renderObject,
  ) {
    renderObject.onChange = onChange;
  }
}

class _RenderMeasureSize extends RenderProxyBox {
  _RenderMeasureSize(this.onChange);

  ValueChanged<double> onChange;
  double? _last;

  @override
  void performLayout() {
    super.performLayout();
    final height = size.height;
    if (_last == height) return;
    _last = height;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (attached) onChange(height);
    });
  }
}

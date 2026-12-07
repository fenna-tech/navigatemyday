import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/app_pressable.dart';

/// The three shell branches; the index is the branch index.
enum NavPillDestination { places, home, events }

/// v2 `nav/pill` (Figma 121:105, frame 123:71): the floating bottom
/// navigation pill (V-NAV-2, V-NAV-3, V-NAV-4, V-NAV-10, V-NAV-11, V-NAV-15).
///
/// The widget does not position itself; the shell centers it
/// [AppSizes.navPillBottomGap] above the bottom safe inset.
///
/// Hiding fades opacity only and keeps the pill in the semantics tree and
/// keyboard-focusable (a11y D-1, A11Y-NAV-3). While hidden, pointers pass
/// through it to the content below (A11Y-NAV-4).
class NavPill extends StatefulWidget {
  const NavPill({
    super.key,
    required this.selected,
    required this.onSelect,
    this.visible = true,
    this.onReveal,
    this.onFocusChange,
    this.onHeightChanged,
  });

  /// The current branch.
  final NavPillDestination selected;

  /// Called with the tapped destination; not called for [selected] (V-NAV-5).
  final ValueChanged<NavPillDestination> onSelect;

  /// False while auto-hidden.
  final bool visible;

  /// Called before any action when the hidden pill gets keyboard focus,
  /// semantic focus, accessibility focus or a semantic tap.
  final VoidCallback? onReveal;

  /// True while any pill item has keyboard focus.
  final ValueChanged<bool>? onFocusChange;

  /// The laid-out pill height, reported after layout when it changes.
  final ValueChanged<double>? onHeightChanged;

  @override
  State<NavPill> createState() => _NavPillState();
}

class _NavPillState extends State<NavPill> with SingleTickerProviderStateMixin {
  static const int _count = 3;

  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: AppMotion.medium,
    value: widget.visible ? 1 : 0,
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _fade,
    curve: AppMotion.standard,
    reverseCurve: AppMotion.exit,
  );
  final List<FocusNode> _nodes = List<FocusNode>.generate(
    _count,
    (i) => FocusNode(debugLabel: 'NavPillItem$i'),
  );
  late final List<VoidCallback> _nodeListeners;
  bool _anyFocus = false;
  double? _reportedHeight;

  @override
  void initState() {
    super.initState();
    _nodeListeners = List<VoidCallback>.generate(_count, (i) {
      void listener() => _onNodeFocus(i);
      return listener;
    });
    for (var i = 0; i < _count; i++) {
      _nodes[i].addListener(_nodeListeners[i]);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reduce Motion: no fade, including one already running.
    if (MediaQuery.disableAnimationsOf(context)) _fade.value = _target;
  }

  @override
  void didUpdateWidget(NavPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.visible == widget.visible) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _fade.value = _target;
    } else {
      _fade.animateTo(_target);
    }
  }

  double get _target => widget.visible ? 1 : 0;

  @override
  void dispose() {
    for (var i = 0; i < _count; i++) {
      _nodes[i]
        ..removeListener(_nodeListeners[i])
        ..dispose();
    }
    _fade.dispose();
    super.dispose();
  }

  void _onNodeFocus(int index) {
    final any = _nodes.any((n) => n.hasFocus);
    if (_nodes[index].hasFocus && !widget.visible) widget.onReveal?.call();
    if (any != _anyFocus) {
      _anyFocus = any;
      widget.onFocusChange?.call(any);
    }
  }

  void _reveal() {
    if (!widget.visible) widget.onReveal?.call();
  }

  void _activate(NavPillDestination destination) {
    _reveal();
    if (destination != widget.selected) widget.onSelect(destination);
  }

  void _reportHeight(double height) {
    if (_reportedHeight == height) return;
    _reportedHeight = height;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onHeightChanged?.call(height);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final media = MediaQuery.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final highContrast = media.highContrast;
    final direction = Directionality.of(context);
    final labelScaler = media.textScaler.clamp(maxScaleFactor: 2.0);

    final names = <NavPillDestination, String>{
      NavPillDestination.places: l10n.navPillPlaces,
      NavPillDestination.home: l10n.navPillHome,
      NavPillDestination.events: l10n.navPillEvents,
    };
    // The pill sits outside the Scaffold's Material, so it must not read
    // DefaultTextStyle (which falls back to a yellow underline there).
    final baseStyle =
        Theme.of(context).textTheme.bodyMedium ?? const TextStyle();
    final labelStyle = baseStyle.merge(
      const TextStyle(
        fontSize: AppFontSize.caption,
        fontWeight: FontWeight.w600,
      ),
    );

    // Measure the labels with the real style, scale and direction.
    var widest = 0.0;
    var labelHeight = 0.0;
    for (final name in names.values) {
      final painter = TextPainter(
        text: TextSpan(text: name, style: labelStyle),
        textDirection: direction,
        textScaler: labelScaler,
        maxLines: 1,
      )..layout();
      widest = math.max(widest, painter.width);
      labelHeight = math.max(labelHeight, painter.height);
      painter.dispose();
    }

    const padding = AppSizes.navPillPadding;
    final maxWidth = math.max(
      0.0,
      media.size.width - 2 * AppSizes.navPillScreenMargin,
    );
    final wantedItem = math.max(
      AppSizes.navPillItemWidth,
      widest + 2 * AppSizes.navPillItemPadding,
    );
    final content = math.max(
      AppSizes.navPillWidth,
      _count * wantedItem + 2 * padding,
    );
    final width = math.min(content, maxWidth);
    final itemWidth = (width - 2 * padding) / _count;
    final itemPadding = widest + 2 * AppSizes.navPillItemPadding > itemWidth
        ? AppSizes.navPillItemPaddingTight
        : AppSizes.navPillItemPadding;
    final itemContent = AppSizes.navPillIconSize + AppSpacing.xxs + labelHeight;
    final itemMinHeight = math.max(
      AppSizes.navPillHeight - 2 * padding,
      itemContent + 2 * padding,
    );
    final height = itemMinHeight + 2 * padding;
    _reportHeight(height);

    final radius = BorderRadius.circular(AppRadius.pill);
    final surfaceColor = highContrast
        ? palette.navSurface
        : palette.navSurface.withValues(alpha: AppOpacity.navSurface);
    final shadowAlpha = dark
        ? AppOpacity.navShadowDark
        : AppOpacity.navShadowLight;

    Widget surface = DecoratedBox(
      decoration: BoxDecoration(color: surfaceColor, borderRadius: radius),
      child: Padding(
        padding: const EdgeInsets.all(padding),
        child: Row(
          children: [
            for (final destination in NavPillDestination.values)
              Expanded(
                child: _NavPillItem(
                  icon: switch (destination) {
                    NavPillDestination.places => AppIcons.place,
                    NavPillDestination.home => AppIcons.home,
                    NavPillDestination.events => AppIcons.calendar,
                  },
                  label: names[destination]!,
                  labelStyle: labelStyle,
                  labelScaler: labelScaler,
                  selected: destination == widget.selected,
                  minHeight: itemMinHeight,
                  horizontalPadding: itemPadding,
                  focusNode: _nodes[destination.index],
                  semanticsLabel: l10n.navPillItemSemantics(
                    names[destination]!,
                    destination.index + 1,
                    _count,
                  ),
                  onActivate: () => _activate(destination),
                  onSemanticFocus: _reveal,
                ),
              ),
          ],
        ),
      ),
    );
    if (!highContrast) {
      surface = BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: AppSizes.navPillBlurSigma,
          sigmaY: AppSizes.navPillBlurSigma,
        ),
        child: surface,
      );
    }

    final pill = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: palette.navShadow.withValues(alpha: shadowAlpha),
            blurRadius: AppSizes.navPillShadowBlur,
            offset: const Offset(0, AppSizes.navPillShadowY),
          ),
        ],
      ),
      child: ClipRRect(borderRadius: radius, child: surface),
    );

    return SizedBox(
      width: width,
      height: height,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        role: SemanticsRole.tabBar,
        child: FadeTransition(
          opacity: _opacity,
          alwaysIncludeSemantics: true,
          child: _HitTestGate(passThrough: !widget.visible, child: pill),
        ),
      ),
    );
  }
}

class _NavPillItem extends StatelessWidget {
  const _NavPillItem({
    required this.icon,
    required this.label,
    required this.labelStyle,
    required this.labelScaler,
    required this.selected,
    required this.minHeight,
    required this.horizontalPadding,
    required this.focusNode,
    required this.semanticsLabel,
    required this.onActivate,
    required this.onSemanticFocus,
  });

  final AppIcon icon;
  final String label;
  final TextStyle labelStyle;
  final TextScaler labelScaler;
  final bool selected;
  final double minHeight;
  final double horizontalPadding;
  final FocusNode focusNode;
  final String semanticsLabel;
  final VoidCallback onActivate;
  final VoidCallback onSemanticFocus;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = selected
        ? palette.primaryForeground
        : palette.mutedForeground;
    final radius = BorderRadius.circular(AppRadius.pill);
    return Semantics(
      container: true,
      excludeSemantics: true,
      role: SemanticsRole.tab,
      button: true,
      selected: selected,
      focusable: true,
      focused: focusNode.hasFocus,
      label: semanticsLabel,
      onTap: onActivate,
      onDidGainAccessibilityFocus: onSemanticFocus,
      onFocus: () {
        onSemanticFocus();
        focusNode.requestFocus();
      },
      child: AppPressable(
        onPressed: onActivate,
        borderRadius: radius,
        focusNode: focusNode,
        ringInside: true,
        // AppPressable lays its child out in a Stack, which loosens the
        // slot's tight width. Fill the slot so the capsule is the full item
        // width (Figma 121:105), not a box hugging the icon and label.
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: math.max(minHeight, AppSizes.minTapTarget),
            minWidth: double.infinity,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: selected ? palette.primaryFill : Colors.transparent,
              borderRadius: radius,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    selected ? icon.fill : icon.regular,
                    size: AppSizes.navPillIconSize,
                    color: color,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                    textScaler: labelScaler,
                    style: labelStyle.copyWith(
                      color: color,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Makes the subtree ignore pointer hits while [passThrough] is true, so a
/// tap reaches the content behind it. Unlike an ignore-pointer widget it leaves the
/// semantics tree and its actions untouched (a11y D-1, A11Y-NAV-4).
class _HitTestGate extends SingleChildRenderObjectWidget {
  const _HitTestGate({required this.passThrough, super.child});

  final bool passThrough;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderHitTestGate(passThrough);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderHitTestGate renderObject,
  ) {
    renderObject.passThrough = passThrough;
  }
}

class _RenderHitTestGate extends RenderProxyBox {
  _RenderHitTestGate(this.passThrough);

  bool passThrough;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      passThrough ? false : super.hitTest(result, position: position);
}

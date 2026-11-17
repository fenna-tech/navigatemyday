import 'dart:async';

import 'package:flutter/material.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_theme.dart';

/// Placeholder shapes of [AppSkeleton].
enum AppSkeletonKind { line, pill, circle, hero, row }

/// v2 `skeleton` (Figma 119:217). Static placeholder block (no shimmer),
/// excluded from semantics; wrap groups in [AppSkeletonGroup].
class AppSkeleton extends StatelessWidget {
  const AppSkeleton({super.key, required this.kind, this.width});

  final AppSkeletonKind kind;

  /// Width for `line` and `pill`; others ignore it. Null = full width
  /// (`line`) or the default pill width.
  final double? width;

  @override
  Widget build(BuildContext context) {
    final double? w;
    final double h;
    final double radius;
    switch (kind) {
      case AppSkeletonKind.line:
        w = width;
        h = AppSizes.skeletonLine;
        radius = AppRadius.xs;
      case AppSkeletonKind.pill:
        w = width ?? AppSizes.rowPlace;
        h = AppSizes.chipPlace;
        radius = AppRadius.pill;
      case AppSkeletonKind.circle:
        w = AppSizes.avatarLarge;
        h = AppSizes.avatarLarge;
        radius = AppRadius.pill;
      case AppSkeletonKind.hero:
        w = null;
        h = AppSizes.skeletonHero;
        radius = AppRadius.xxl;
      case AppSkeletonKind.row:
        w = null;
        h = AppSizes.rowEvent;
        radius = AppRadius.lg;
    }
    return ExcludeSemantics(
      child: SizedBox(
        width: w,
        height: h,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.palette.border,
            borderRadius: BorderRadius.circular(radius),
          ),
        ),
      ),
    );
  }
}

/// Groups skeleton blocks into one polite "Loading" semantics node (V-SYS-2).
class AppSkeletonGroup extends StatelessWidget {
  const AppSkeletonGroup({super.key, required this.child, this.label});

  final Widget child;

  /// Spoken name of the loading region; defaults to "Loading".
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label ?? AppLocalizations.of(context).uiLoading,
      child: ExcludeSemantics(child: child),
    );
  }
}

/// Skeleton timing per V-SYS-2: nothing new for [AppMotion.skeletonDelay];
/// if still loading, the skeleton shows for at least
/// [AppMotion.skeletonMinShow]; then [child]. No swap animation.
class AppLoadingSwitcher extends StatefulWidget {
  const AppLoadingSwitcher({
    super.key,
    required this.loading,
    required this.skeleton,
    required this.child,
    this.semanticLabel,
  });

  final bool loading;
  final Widget skeleton;
  final Widget child;

  /// Spoken name of the skeleton group; defaults to "Loading".
  final String? semanticLabel;

  @override
  State<AppLoadingSwitcher> createState() => _AppLoadingSwitcherState();
}

enum _Phase { content, waiting, skeleton }

class _AppLoadingSwitcherState extends State<AppLoadingSwitcher> {
  _Phase _phase = _Phase.content;
  bool _hadContent = false;
  bool _minShowDone = true;
  Timer? _delayTimer;
  Timer? _minTimer;

  @override
  void initState() {
    super.initState();
    if (widget.loading) {
      _startWaiting();
    } else {
      _hadContent = true;
    }
  }

  @override
  void didUpdateWidget(AppLoadingSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.loading == oldWidget.loading) return;
    if (widget.loading) {
      _startWaiting();
    } else if (_phase == _Phase.waiting) {
      _delayTimer?.cancel();
      _showContent();
    } else if (_phase == _Phase.skeleton && _minShowDone) {
      _showContent();
    }
    // Skeleton still within its minimum time: the min timer ends it.
  }

  void _startWaiting() {
    if (_phase != _Phase.content) return; // Already waiting or showing.
    _phase = _Phase.waiting;
    _delayTimer = Timer(AppMotion.skeletonDelay, () {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.skeleton;
        _minShowDone = false;
      });
      _minTimer = Timer(AppMotion.skeletonMinShow, () {
        if (!mounted) return;
        _minShowDone = true;
        if (!widget.loading) setState(_showContent);
      });
    });
  }

  void _showContent() {
    _phase = _Phase.content;
    _hadContent = true;
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _minTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    switch (_phase) {
      case _Phase.skeleton:
        return AppSkeletonGroup(
          label: widget.semanticLabel,
          child: widget.skeleton,
        );
      case _Phase.waiting:
        return _hadContent ? widget.child : const SizedBox.shrink();
      case _Phase.content:
        return widget.child;
    }
  }
}

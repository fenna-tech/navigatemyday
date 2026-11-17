import 'package:flutter/material.dart';
import 'package:navigatemyday/theme/app_motion.dart';

// no token: onboarding entrance stagger (V-ONB-14).
const Duration _stagger = Duration(milliseconds: 100);

// no token: onboarding entrance rise in dp (V-ONB-14).
const double _rise = 12;

/// Animates its [children] once on mount (V-ONB-14, A11Y-ONB-8, A11Y-GLB-14).
///
/// Each block fades in with a 12 dp upward rise, staggered 100 ms. With
/// [reverse] (Back) only opacity animates. With Reduce Motion there is no
/// stagger and no rise (no `Transform` in the tree): all blocks fade together
/// over [AppMotion.fast]. Semantics are complete from frame 0 and children
/// stay tappable throughout.
class OnboardingEntrance extends StatefulWidget {
  const OnboardingEntrance({
    super.key,
    required this.children,
    this.reverse = false,
  });

  final List<Widget> children;
  final bool reverse;

  @override
  State<OnboardingEntrance> createState() => _OnboardingEntranceState();
}

class _OnboardingEntranceState extends State<OnboardingEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  bool _started = false;
  bool _reduceMotion = false;

  Duration _totalDuration(int count) {
    if (_reduceMotion) return AppMotion.fast;
    final extra = count > 1 ? _stagger * (count - 1) : Duration.zero;
    return AppMotion.slow + extra;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _controller.duration = _totalDuration(widget.children.length);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Animation<double> _progress(int index, int count) {
    final Interval interval;
    if (_reduceMotion) {
      interval = const Interval(0, 1, curve: AppMotion.standard);
    } else {
      final total = _totalDuration(count).inMilliseconds;
      final begin = (_stagger * index).inMilliseconds / total;
      final end = ((_stagger * index) + AppMotion.slow).inMilliseconds / total;
      interval = Interval(begin, end.clamp(0, 1), curve: AppMotion.standard);
    }
    return CurveTween(curve: interval).animate(_controller);
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.children.length;
    final rise = !_reduceMotion && !widget.reverse;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < count; i++)
          _block(_progress(i, count), widget.children[i], rise),
      ],
    );
  }

  Widget _block(Animation<double> progress, Widget child, bool rise) {
    final faded = FadeTransition(
      opacity: progress,
      alwaysIncludeSemantics: true,
      child: child,
    );
    if (!rise) return faded;
    return AnimatedBuilder(
      animation: progress,
      child: faded,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, _rise * (1 - progress.value)),
        child: child,
      ),
    );
  }
}

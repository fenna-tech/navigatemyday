import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/app/pill_visibility_controller.dart';
import 'package:navigatemyday/features/onboarding/coach_mark.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';

/// Shows the one-time [CoachMark] above the nav pill and owns its rules
/// (V-ONB-9, V-ONB-16, A11Y-ONB-9, A11Y-NAV-6).
///
/// Eligible when onboarding is done, `coachMarkSeen` is false, Home is the
/// current branch and the shell route is not covered. When it first becomes
/// eligible while `accessibleNavigation` or "Always show navigation" is on, it
/// is not shown (its text would be false) and `coachMarkSeen` is set. While
/// shown it holds the pill visible through [pillHoldVisibleProvider] and is
/// announced once, politely; it takes no focus. "Got it", Escape and any
/// pointer down dismiss it and set `coachMarkSeen`; being covered or leaving
/// Home only hides it.
///
/// Mount it in the shell `Stack` between the content and the pill, so it is in
/// traversal just before the pill. It renders nothing while not shown. Its
/// global pointer route observes every pointer down without consuming it, so
/// touches still reach whatever they hit, the pill included.
class CoachMarkHost extends ConsumerStatefulWidget {
  const CoachMarkHost({
    super.key,
    required this.onHome,
    required this.covered,
    required this.bottomOffset,
  });

  /// The Home branch is the current one.
  final bool onHome;

  /// A sheet, dialog or pushed page is above the shell route.
  final bool covered;

  /// Distance from the bottom of the screen to the top of the nav pill.
  final double bottomOffset;

  @override
  ConsumerState<CoachMarkHost> createState() => _CoachMarkHostState();
}

class _CoachMarkHostState extends ConsumerState<CoachMarkHost> {
  late final ValueNotifier<bool> _hold;
  late final SettingsNotifier _settings;

  /// What the latest build decided; applied after the frame by [_sync].
  bool _wantShow = false;
  bool _wantSuppress = false;

  /// True while the hold is set and the mark counts as shown.
  bool _active = false;
  bool _announced = false;
  bool _syncScheduled = false;

  @override
  void initState() {
    super.initState();
    _hold = ref.read(pillHoldVisibleProvider);
    _settings = ref.read(settingsNotifierProvider.notifier);
    HardwareKeyboard.instance.addHandler(_onKeyEvent);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKeyEvent);
    _release();
    super.dispose();
  }

  bool _onKeyEvent(KeyEvent event) {
    if (!_wantShow ||
        event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape) {
      return false;
    }
    _dismiss();
    return true;
  }

  /// Hides the mark, releases the pill and records it as seen.
  void _dismiss() {
    _release();
    _settings.markCoachMarkSeen();
  }

  void _release() {
    if (!_active) return;
    _active = false;
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    _hold.value = false;
  }

  /// Any pointer down, wherever it lands (the pill included), dismisses the
  /// mark. A global route observes the event without consuming it, so the
  /// widget that was hit still handles it.
  void _onPointer(PointerEvent event) {
    if (event is PointerDownEvent && mounted) _dismiss();
  }

  /// Applies the build's decision after the frame: the pill hold and the
  /// announcement change widgets above this one, which must not rebuild while
  /// the tree builds.
  void _sync() {
    _syncScheduled = false;
    if (!mounted) return;
    if (_wantSuppress) {
      _release();
      _settings.markCoachMarkSeen();
    } else if (_wantShow && !_active) {
      _active = true;
      GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
      _hold.value = true;
      if (!_announced) {
        _announced = true;
        A11yAnnouncer.announce(
          context,
          AppLocalizations.of(context).coachMarkAnnouncement,
        );
      }
    } else if (!_wantShow) {
      _release();
    }
  }

  @override
  Widget build(BuildContext context) {
    final (hasOnboarded, seen, alwaysShow) = ref.watch(
      settingsNotifierProvider.select(
        (s) => (s.hasOnboarded, s.coachMarkSeen, s.alwaysShowNavigation),
      ),
    );
    final eligible = hasOnboarded && !seen && widget.onHome && !widget.covered;
    final suppress =
        eligible && (MediaQuery.accessibleNavigationOf(context) || alwaysShow);
    final show = eligible && !suppress;
    _wantShow = show;
    _wantSuppress = suppress;

    if ((suppress || show != _active) && !_syncScheduled) {
      _syncScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
    }
    if (!show) return const SizedBox.shrink();

    final padding = MediaQuery.paddingOf(context);
    return Stack(
      children: [
        Positioned(
          left: math.max(AppSpacing.lg, padding.left),
          right: math.max(AppSpacing.lg, padding.right),
          bottom: widget.bottomOffset + AppSpacing.sm,
          child: Align(
            alignment: Alignment.bottomCenter,
            heightFactor: 1,
            child: CoachMark(onDismiss: _dismiss),
          ),
        ),
      ],
    );
  }
}

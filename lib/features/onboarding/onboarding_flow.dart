import 'dart:async';

import 'package:flutter/gestures.dart' show kDoubleTapTimeout;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/features/onboarding/steps/calendar_step.dart';
import 'package:navigatemyday/features/onboarding/steps/location_step.dart';
import 'package:navigatemyday/features/onboarding/steps/maps_mode_step.dart';
import 'package:navigatemyday/features/onboarding/steps/notifications_step.dart';
import 'package:navigatemyday/features/onboarding/steps/theme_step.dart';
import 'package:navigatemyday/features/onboarding/steps/welcome_step.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';

const int _stepCount = 6;

/// The six Onboarding v2 steps (V-ONB-1..16): Welcome, Calendar, Location,
/// Notifications, Maps and mode, Theme. The step is local state and is never
/// persisted; relaunching restarts at Welcome. Choices persist as they are
/// made, through the settings notifier.
class OnboardingFlow extends ConsumerStatefulWidget {
  const OnboardingFlow({super.key, this.onJoinGroup});

  /// Called by "Join a shared group". When null it only completes onboarding.
  final VoidCallback? onJoinGroup;

  @override
  ConsumerState<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends ConsumerState<OnboardingFlow> {
  int _step = 0;
  bool _reverse = false;

  // A step reports a pending connect or permission request; Back and Android
  // back do nothing meanwhile.
  bool _busy = false;

  // True for kDoubleTapTimeout after each step change: a fast double tap must
  // not land on the next step's button, which sits at the same position.
  // The shield blocks touch only; semantics actions (VoiceOver, TalkBack,
  // Switch Control) stay available.
  bool _settling = false;
  Timer? _settleTimer;

  // One heading focus node per step (V-ONB-2).
  final List<FocusNode> _headingFocus = List.generate(
    _stepCount,
    (i) => FocusNode(debugLabel: 'onboarding step ${i + 1} heading'),
  );

  @override
  void dispose() {
    _settleTimer?.cancel();
    for (final node in _headingFocus) {
      node.dispose();
    }
    super.dispose();
  }

  String _heading(AppLocalizations l10n, int step) => switch (step) {
    0 => l10n.onbWelcomeTitle,
    1 => l10n.onbCalendarTitle,
    2 => l10n.onbLocationTitle,
    3 => l10n.onbNotificationsTitle,
    4 => l10n.onbMapsTitle,
    _ => l10n.onbThemeTitle,
  };

  /// Moves to [target]: focus goes to the new heading and "Step n of 6:
  /// heading" is announced once, politely (V-ONB-2, A11Y-ONB-2).
  void _goTo(int target) {
    if (target < 0 || target >= _stepCount || target == _step) return;
    setState(() {
      _reverse = target < _step;
      _step = target;
      _busy = false;
      _settling = true;
    });
    _settleTimer?.cancel();
    _settleTimer = Timer(kDoubleTapTimeout, () {
      if (mounted) setState(() => _settling = false);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _headingFocus[_step].requestFocus();
      final l10n = AppLocalizations.of(context);
      A11yAnnouncer.announce(
        context,
        l10n.onbStepAnnouncement(_step + 1, _stepCount, _heading(l10n, _step)),
      );
    });
  }

  void _next() => _goTo(_step + 1);

  void _back() {
    if (_busy) return;
    _goTo(_step - 1);
  }

  void _setBusy(bool busy) {
    if (_busy == busy) return;
    setState(() => _busy = busy);
  }

  void _complete() =>
      ref.read(settingsNotifierProvider.notifier).completeOnboarding();

  void _joinGroup() {
    final onJoinGroup = widget.onJoinGroup;
    if (onJoinGroup != null) {
      onJoinGroup();
    } else {
      _complete();
    }
  }

  Widget _buildStep() {
    final focus = _headingFocus[_step];
    final key = ValueKey<int>(_step);
    return switch (_step) {
      0 => WelcomeStep(
        key: key,
        headingFocusNode: focus,
        reverse: _reverse,
        onContinue: _next,
        onJoinGroup: _joinGroup,
      ),
      1 => CalendarStep(
        key: key,
        headingFocusNode: focus,
        reverse: _reverse,
        onNext: _next,
        onBack: _back,
        onBusyChanged: _setBusy,
      ),
      2 => LocationStep(
        key: key,
        headingFocusNode: focus,
        reverse: _reverse,
        onNext: _next,
        onBack: _back,
        onBusyChanged: _setBusy,
      ),
      3 => NotificationsStep(
        key: key,
        headingFocusNode: focus,
        reverse: _reverse,
        onNext: _next,
        onBack: _back,
        onBusyChanged: _setBusy,
      ),
      4 => MapsModeStep(
        key: key,
        headingFocusNode: focus,
        reverse: _reverse,
        onNext: _next,
        onBack: _back,
      ),
      _ => ThemeStep(
        key: key,
        headingFocusNode: focus,
        reverse: _reverse,
        onFinish: _complete,
        onBack: _back,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    // Android back goes to the previous step; on Welcome it exits (V-ONB-10).
    return PopScope(
      canPop: _step == 0 && !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          _buildStep(),
          if (_settling)
            const Positioned.fill(
              child: Listener(behavior: HitTestBehavior.opaque),
            ),
        ],
      ),
    );
  }
}

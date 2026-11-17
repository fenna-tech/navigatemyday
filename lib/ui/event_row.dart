import 'package:flutter/material.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/app_pressable.dart';

/// Which screen an [EventRow] is laid out for.
enum EventRowVariant { events, home }

/// Trailing badge of an [EventRow].
sealed class EventRowBadge {
  const EventRowBadge();
}

/// Lock icon with the localized "Read-only" label.
final class EventRowReadOnlyBadge extends EventRowBadge {
  const EventRowReadOnlyBadge();
}

/// Pill with the group icon and [label].
final class EventRowGroupBadge extends EventRowBadge {
  const EventRowGroupBadge(this.label, {this.semanticLabel});

  final String label;

  /// Spoken form; the visible [label] is excluded from semantics when set.
  final String? semanticLabel;
}

/// Travel-mode icon with a preformatted ETA [label] (e.g. "12 min").
final class EventRowEtaBadge extends EventRowBadge {
  const EventRowEtaBadge({
    required this.modeIcon,
    required this.label,
    this.semanticLabel,
  });

  final AppIcon modeIcon;
  final String label;

  /// Spoken form (e.g. "12 minutes by car"); the visible [label] is excluded
  /// from semantics when set.
  final String? semanticLabel;
}

/// v2 `row/event` (Figma 121:236). Events and Home variants; [time] and badge
/// labels arrive preformatted by the caller.
class EventRow extends StatelessWidget {
  const EventRow({
    super.key,
    required this.title,
    required this.time,
    this.timeSemanticLabel,
    this.location,
    this.badge,
    this.onTap,
    this.variant = EventRowVariant.events,
    this.focusNode,
  });

  final String title;
  final String time;

  /// Spoken form of [time] (e.g. "9:45 to 10:30 AM"); the visible [time] is
  /// excluded from semantics when set.
  final String? timeSemanticLabel;
  final String? location;
  final EventRowBadge? badge;
  final VoidCallback? onTap;
  final EventRowVariant variant;

  /// Optional focus node of the row's pressable (focus return).
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final timeStyle = AppTextStyles.tabular(
      TextStyle(fontSize: AppFontSize.subhead, color: palette.mutedForeground),
    );
    final detailStyle = TextStyle(
      fontSize: AppFontSize.callout,
      color: palette.mutedForeground,
    );
    final titleText = Text(title, style: AppTextStyles.rowTitle(palette));
    final timeSpoken = timeSemanticLabel;
    final timeVisual = Text(
      time,
      style: variant == EventRowVariant.events ? timeStyle : detailStyle,
    );
    final Widget timeText = timeSpoken == null
        ? timeVisual
        : Semantics(
            label: timeSpoken,
            excludeSemantics: true,
            child: timeVisual,
          );
    final locationText = location == null
        ? null
        : Text(location!, style: detailStyle);
    final lines = variant == EventRowVariant.events
        ? <Widget>[timeText, titleText, ?locationText]
        : <Widget>[titleText, timeText, ?locationText];

    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.rowEvent),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: lines,
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: AppSpacing.md),
              Flexible(child: _Badge(badge: badge!)),
            ],
            if (onTap != null) ...[
              const SizedBox(width: AppSpacing.xs),
              const _Chevron(),
            ],
          ],
        ),
      ),
    );

    final pressable = AppPressable(
      onPressed: onTap,
      focusNode: focusNode,
      scaleOnPress: false,
      ringInside: true,
      child: content,
    );

    if (variant == EventRowVariant.events) {
      // Title first, then time, location and badge (V-EV-24, A11Y-EV-2); the
      // visual order (time first) is excluded from semantics.
      final l10n = AppLocalizations.of(context);
      final spokenBadge = switch (badge) {
        EventRowReadOnlyBadge() => l10n.uiReadOnly,
        EventRowGroupBadge(:final label, :final semanticLabel) =>
          semanticLabel ?? label,
        EventRowEtaBadge(:final label, :final semanticLabel) =>
          semanticLabel ?? label,
        null => null,
      };
      final spoken = <String>[
        title,
        timeSpoken ?? time,
        if (location != null && location!.isNotEmpty) location!,
        ?spokenBadge,
      ].join(', ');
      return Semantics(
        button: onTap != null,
        onTap: onTap,
        label: spoken,
        excludeSemantics: true,
        child: pressable,
      );
    }

    return MergeSemantics(
      child: Semantics(button: onTap != null, onTap: onTap, child: pressable),
    );
  }
}

class _Chevron extends StatelessWidget {
  const _Chevron();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Icon(
        AppIcons.chevronForward.regular,
        size: AppSizes.iconMd,
        color: context.palette.mutedForeground,
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.badge});

  final EventRowBadge badge;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final captionStyle = TextStyle(
      fontSize: AppFontSize.caption,
      color: palette.mutedForeground,
    );
    switch (badge) {
      case EventRowReadOnlyBadge():
        return _IconLabel(
          icon: AppIcons.lock.regular,
          label: AppLocalizations.of(context).uiReadOnly,
          style: captionStyle,
          color: palette.mutedForeground,
        );
      case EventRowEtaBadge(
        :final modeIcon,
        :final label,
        :final semanticLabel,
      ):
        return _IconLabel(
          icon: modeIcon.regular,
          label: label,
          semanticLabel: semanticLabel,
          style: AppTextStyles.tabular(captionStyle),
          color: palette.mutedForeground,
        );
      case EventRowGroupBadge(:final label, :final semanticLabel):
        return DecoratedBox(
          decoration: BoxDecoration(
            color: palette.primarySoft,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            child: _IconLabel(
              icon: AppIcons.users.regular,
              label: label,
              semanticLabel: semanticLabel,
              style: captionStyle.copyWith(
                color: palette.primarySoftForeground,
              ),
              color: palette.primarySoftForeground,
            ),
          ),
        );
    }
  }
}

class _IconLabel extends StatelessWidget {
  const _IconLabel({
    required this.icon,
    required this.label,
    required this.style,
    required this.color,
    this.semanticLabel,
  });

  final IconData icon;
  final String label;
  final String? semanticLabel;
  final TextStyle style;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final spoken = semanticLabel;
    final text = Text(label, style: style);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: Icon(icon, size: AppSizes.iconSm, color: color),
        ),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: spoken == null
              ? text
              : Semantics(label: spoken, excludeSemantics: true, child: text),
        ),
      ],
    );
  }
}

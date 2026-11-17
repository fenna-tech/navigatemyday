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
  const EventRowGroupBadge(this.label);

  final String label;
}

/// Travel-mode icon with a preformatted ETA [label] (e.g. "12 min").
final class EventRowEtaBadge extends EventRowBadge {
  const EventRowEtaBadge({required this.modeIcon, required this.label});

  final AppIcon modeIcon;
  final String label;
}

/// v2 `row/event` (Figma 121:236). Events and Home variants; [time] and badge
/// labels arrive preformatted by the caller.
class EventRow extends StatelessWidget {
  const EventRow({
    super.key,
    required this.title,
    required this.time,
    this.location,
    this.badge,
    this.onTap,
    this.variant = EventRowVariant.events,
  });

  final String title;
  final String time;
  final String? location;
  final EventRowBadge? badge;
  final VoidCallback? onTap;
  final EventRowVariant variant;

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
    final titleText = Text(
      title,
      style: AppTextStyles.rowTitle(palette),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
    final timeText = Text(
      time,
      style: variant == EventRowVariant.events ? timeStyle : detailStyle,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    final locationText = location == null
        ? null
        : Text(
            location!,
            style: detailStyle,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          );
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

    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        onTap: onTap,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            splashFactory: NoSplash.splashFactory,
            excludeFromSemantics: true,
            overlayColor: WidgetStateProperty.resolveWith(
              (states) =>
                  states.contains(WidgetState.pressed) ||
                      states.contains(WidgetState.hovered) ||
                      states.contains(WidgetState.focused)
                  ? appPressedOverlay(context)
                  : Colors.transparent,
            ),
            child: content,
          ),
        ),
      ),
    );
  }
}

class _Chevron extends StatelessWidget {
  const _Chevron();

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return ExcludeSemantics(
      child: Transform.flip(
        flipX: isRtl,
        child: Icon(
          AppIcons.chevronForward.regular,
          size: AppSizes.iconMd,
          color: context.palette.mutedForeground,
        ),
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
      case EventRowEtaBadge(:final modeIcon, :final label):
        return _IconLabel(
          icon: modeIcon.regular,
          label: label,
          style: AppTextStyles.tabular(captionStyle),
          color: palette.mutedForeground,
        );
      case EventRowGroupBadge(:final label):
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
  });

  final IconData icon;
  final String label;
  final TextStyle style;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: Icon(icon, size: AppSizes.iconSm, color: color),
        ),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            label,
            style: style,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

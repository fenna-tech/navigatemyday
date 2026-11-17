import 'package:flutter/material.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/sheet_container.dart';

/// Text scale from which the mode / ETA / leave-by strip stacks (A11Y-DIR-6).
const double _stackScale = 1.3;

/// Logical width below which the strip stacks, so three cells fit a 320 dp
/// screen (WCAG 1.4.10).
const double _stackWidth = 360;

/// Shown in the ETA cell while the lookup is in flight (no number yet).
const String _pendingPlaceholder = '…';

/// v2 "Starting directions" sheet (V-DIR-2, 3, 9, 10; A11Y-DIR-1, 2, 3, 6).
/// Presentational only: the caller passes every string-bearing value and
/// handles [onOpen] and [onCancel].
class StartDirectionsSheet extends StatelessWidget {
  const StartDirectionsSheet({
    super.key,
    required this.title,
    required this.address,
    required this.modeLabel,
    required this.modeIcon,
    this.etaMinutes,
    this.etaPending = false,
    this.leaveByTime,
    this.leaveByNow = false,
    this.showAnnounceLine = false,
    this.announceSentence,
    required this.mapsAppName,
    required this.onOpen,
    required this.onCancel,
  });

  /// Destination title (event title or place name).
  final String title;
  final String address;

  /// Localized mode name, e.g. "Driving".
  final String modeLabel;
  final AppIcon modeIcon;

  /// Null: ETA not known.
  final int? etaMinutes;

  /// True: ETA lookup in flight (no minutes yet).
  final bool etaPending;

  /// Formatted time, e.g. "9:27 AM". Null: see [leaveByNow].
  final String? leaveByTime;

  /// True: shows "Now" as the Leave by value.
  final bool leaveByNow;

  /// The Announce destination setting is on.
  final bool showAnnounceLine;

  /// Null while preparing (shows a spinner).
  final String? announceSentence;

  /// e.g. "Apple Maps".
  final String mapsAppName;
  final VoidCallback onOpen;

  /// Also the scrim, back and Escape action (V-DIR-9).
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final stacked =
        MediaQuery.textScalerOf(context).scale(1) >= _stackScale ||
        MediaQuery.sizeOf(context).width < _stackWidth;

    final minutes = etaMinutes;
    final time = leaveByTime;
    final sentence = announceSentence;
    final showEta = minutes != null || etaPending;
    final showLeaveBy = time != null || leaveByNow;

    final valueStyle = TextStyle(
      fontSize: AppFontSize.headline,
      fontWeight: FontWeight.w600,
      color: palette.foreground,
    );

    // Strip cells. The strip is one semantics node, so the visible text below
    // is excluded from it and the joined sentence is used instead.
    final modeCell = _StripCell(
      caption: l10n.directionsModeLabel,
      stacked: stacked,
      value: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            modeIcon.resolve(),
            size: AppSizes.iconSm,
            color: palette.foreground,
          ),
          const SizedBox(width: AppSpacing.xs),
          Flexible(child: Text(modeLabel, style: valueStyle)),
        ],
      ),
    );
    final etaCell = showEta
        ? _StripCell(
            caption: l10n.directionsEtaLabel,
            stacked: stacked,
            value: Text(
              minutes != null
                  ? l10n.directionsEtaMinutes(minutes)
                  : _pendingPlaceholder,
              style: AppTextStyles.tabular(valueStyle),
            ),
          )
        : null;
    final leaveByCell = showLeaveBy
        ? _StripCell(
            caption: l10n.directionsLeaveByLabel,
            stacked: stacked,
            value: Text(
              time ?? l10n.directionsLeaveByNow,
              style: AppTextStyles.tabular(valueStyle),
            ),
          )
        : null;

    final stripCells = <_StripCell>[modeCell, ?etaCell, ?leaveByCell];

    final stripLabel = [
      l10n.directionsModeSemantics(modeLabel),
      if (minutes != null)
        l10n.directionsEtaSemantics(minutes)
      else if (etaPending)
        l10n.directionsEtaUpdating,
      if (showLeaveBy)
        l10n.directionsLeaveBySemantics(time ?? l10n.directionsLeaveByNow),
    ].join(', ');

    final divider = stacked
        ? Divider(
            height: AppSpacing.md,
            thickness: AppStroke.hairline,
            color: palette.border,
          )
        : VerticalDivider(
            width: AppSpacing.lg,
            thickness: AppStroke.hairline,
            color: palette.border,
          );

    final strip = stacked
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: _interleave(stripCells, divider),
          )
        : IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _interleave([
                for (final cell in stripCells) Expanded(child: cell),
              ], divider),
            ),
          );

    return SheetContainer(
      semanticTitle: l10n.directionsSheetTitle,
      onDismiss: onCancel,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.directionsSheetTitle,
              style: AppTextStyles.sheetTitle(palette),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Semantics(
            label: l10n.directionsDestinationSemantics(title, address),
            excludeSemantics: true,
            child: _Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: AppFontSize.headline,
                      fontWeight: FontWeight.w700,
                      color: palette.foreground,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    address,
                    style: TextStyle(
                      fontSize: AppFontSize.subhead,
                      color: palette.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Semantics(
            label: stripLabel,
            excludeSemantics: true,
            child: _Card(child: strip),
          ),
          if (showAnnounceLine) ...[
            const SizedBox(height: AppSpacing.lg),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    AppIcons.speaker.resolve(),
                    size: AppSizes.iconMd,
                    color: palette.mutedForeground,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  // One stable node: only its label changes when the sentence
                  // arrives, so focus and the new sentence are kept (F-7).
                  child: Semantics(
                    container: true,
                    label: sentence != null
                        ? l10n.directionsAnnouncing(sentence)
                        : l10n.directionsPreparingAnnouncement,
                    excludeSemantics: true,
                    child: sentence != null
                        ? Text(
                            l10n.directionsAnnouncing(sentence),
                            style: TextStyle(
                              fontSize: AppFontSize.body,
                              color: palette.foreground,
                            ),
                          )
                        : Row(
                            children: [
                              SizedBox(
                                width: AppSizes.iconSm,
                                height: AppSizes.iconSm,
                                child: CircularProgressIndicator(
                                  strokeWidth: AppStroke.selected,
                                  color: palette.mutedForeground,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Flexible(
                                child: Text(
                                  l10n.directionsPreparingAnnouncement,
                                  style: TextStyle(
                                    fontSize: AppFontSize.body,
                                    color: palette.mutedForeground,
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.xxl),
          AppButton(
            kind: AppButtonKind.primary,
            expand: true,
            leading: AppIcons.navigation,
            label: l10n.directionsOpenIn(mapsAppName),
            onPressed: onOpen,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            kind: AppButtonKind.text,
            expand: true,
            label: l10n.commonCancel,
            onPressed: onCancel,
          ),
        ],
      ),
    );
  }
}

/// Bordered card surface shared by the destination card and the strip.
class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: palette.border, width: AppStroke.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: child,
      ),
    );
  }
}

/// One cell of the strip: a muted caption above its value.
class _StripCell extends StatelessWidget {
  const _StripCell({
    required this.caption,
    required this.value,
    required this.stacked,
  });

  final String caption;
  final Widget value;

  /// When stacked, the cell is a full-width line with vertical padding.
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final cell = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          caption,
          style: TextStyle(
            fontSize: AppFontSize.footnote,
            color: palette.mutedForeground,
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        value,
      ],
    );
    if (!stacked) return cell;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: cell,
    );
  }
}

/// Places [divider] between each pair of [items].
List<Widget> _interleave(List<Widget> items, Widget divider) {
  final out = <Widget>[];
  for (var i = 0; i < items.length; i++) {
    if (i > 0) out.add(divider);
    out.add(items[i]);
  }
  return out;
}

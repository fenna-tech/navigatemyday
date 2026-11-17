import 'package:flutter/material.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/places/models/place_category.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_icons.dart';

/// What the row's overflow menu asks for (P-R23, P-R25).
enum PlaceRowAction { togglePin, delete }

/// Card row for one place (P-R12, P-R13, P-R16): category icon, name, address,
/// optional voice-phrase pill (private places only, P-R41), a "Go" pill
/// (hidden for a blank address, P-R16) and an overflow menu.
///
/// The menu lists only the actions whose callback is non-null: [onTogglePin]
/// (private places) and [onDelete] (private places, and shared places the
/// user's role may edit, P-R36).
class PlaceRowCard extends StatelessWidget {
  const PlaceRowCard({
    super.key,
    required this.entry,
    required this.onGo,
    required this.onTap,
    this.onTogglePin,
    this.onDelete,
  });

  final PlaceEntry entry;
  final VoidCallback onGo;
  final VoidCallback onTap;
  final VoidCallback? onTogglePin;
  final VoidCallback? onDelete;

  static IconData iconForCategory(PlaceCategory category) {
    switch (category) {
      case PlaceCategory.home:
        return AppIcons.placeHouse.regular;
      case PlaceCategory.clinic:
        return AppIcons.placeHeart.regular;
      case PlaceCategory.fitness:
        return AppIcons.flame.regular;
      case PlaceCategory.work:
        return AppIcons.placeBriefcase.regular;
      case PlaceCategory.other:
        return AppIcons.place.regular;
    }
  }

  // Decorative glyph sizes (no icon-size tokens exist).
  static const double _iconSize = 16;
  static const double _badgeIconSize = 12;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final phrase = entry.siriPhrase;
    final hasPhrase = phrase != null && phrase.isNotEmpty;
    final canGo = entry.address.trim().isNotEmpty;
    final hasMenu = onTogglePin != null || onDelete != null;

    return Material(
      color: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: palette.border, width: AppStroke.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(
                            iconForCategory(entry.category),
                            size: _iconSize,
                            color: palette.primary,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              entry.name,
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: palette.foreground,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (entry.isPinned) ...<Widget>[
                            const SizedBox(width: AppSpacing.xs),
                            Icon(
                              AppIcons.pin.fill,
                              size: _badgeIconSize,
                              color: palette.mutedForeground,
                              semanticLabel: l10n.placesPinnedSemantics,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        entry.address,
                        style: textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w400,
                          color: palette.mutedForeground,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (hasPhrase) ...<Widget>[
                        const SizedBox(height: AppSpacing.sm),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: palette.primarySoft,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child: Padding(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xs,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                ExcludeSemantics(
                                  child: Icon(
                                    AppIcons.microphone.regular,
                                    size: _badgeIconSize,
                                    color: palette.primarySoftForeground,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Flexible(
                                  child: Text(
                                    l10n.placesPhraseBadge(phrase),
                                    style: textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w500,
                                      color: palette.primarySoftForeground,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (canGo) ...<Widget>[
                  const SizedBox(width: AppSpacing.md),
                  _GoPill(label: l10n.placesGo, name: entry.name, onTap: onGo),
                ],
                if (hasMenu)
                  _RowMenu(
                    name: entry.name,
                    isPinned: entry.isPinned,
                    onTogglePin: onTogglePin,
                    onDelete: onDelete,
                  )
                else
                  const SizedBox(width: AppSpacing.sm),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GoPill extends StatelessWidget {
  const _GoPill({required this.label, required this.name, required this.onTap});

  final String label;
  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);

    return Semantics(
      container: true,
      button: true,
      label: l10n.placesGoSemantics(name),
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: palette.primarySoft,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppSizes.minTapTarget,
              minHeight: AppSizes.minTapTarget,
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.lg,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: palette.primarySoftForeground,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RowMenu extends StatelessWidget {
  const _RowMenu({
    required this.name,
    required this.isPinned,
    required this.onTogglePin,
    required this.onDelete,
  });

  final String name;
  final bool isPinned;
  final VoidCallback? onTogglePin;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    return PopupMenuButton<PlaceRowAction>(
      tooltip: l10n.placesMoreActions(name),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(
        minWidth: AppSizes.minTapTarget,
        minHeight: AppSizes.minTapTarget,
      ),
      color: palette.surface,
      icon: Icon(AppIcons.more.regular, color: palette.mutedForeground),
      onSelected: (action) {
        switch (action) {
          case PlaceRowAction.togglePin:
            onTogglePin?.call();
          case PlaceRowAction.delete:
            onDelete?.call();
        }
      },
      itemBuilder: (context) => <PopupMenuEntry<PlaceRowAction>>[
        if (onTogglePin != null)
          PopupMenuItem<PlaceRowAction>(
            value: PlaceRowAction.togglePin,
            height: AppSizes.minTapTarget,
            child: Text(
              isPinned ? l10n.placesUnpinAction : l10n.placesPinAction,
              style: textTheme.bodyMedium?.copyWith(color: palette.foreground),
            ),
          ),
        if (onDelete != null)
          PopupMenuItem<PlaceRowAction>(
            value: PlaceRowAction.delete,
            height: AppSizes.minTapTarget,
            child: Text(
              l10n.placeEditorDeleteAction,
              style: textTheme.bodyMedium?.copyWith(color: palette.error),
            ),
          ),
      ],
    );
  }
}

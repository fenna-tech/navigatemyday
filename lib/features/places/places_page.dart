import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/features/places/models/place.dart' as legacy;
import 'package:navigatemyday/features/places/places_selection.dart';
import 'package:navigatemyday/features/places/providers/places_notifier.dart';
import 'package:navigatemyday/features/places/providers/places_providers.dart';
import 'package:navigatemyday/features/places/widgets/place_editor_sheet.dart';
import 'package:navigatemyday/features/places/widgets/place_row_card.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';

/// Places list screen (S6): pinned, private and shared places with live
/// search, filter chips and row actions (P-R1..P-R17).
///
/// Search text and filter are widget state (P-R6, P-R10): the tab shell keeps
/// this page alive, so they survive tab switches but not launches.
class PlacesPage extends ConsumerStatefulWidget {
  const PlacesPage({super.key});

  @override
  ConsumerState<PlacesPage> createState() => _PlacesPageState();
}

class _PlacesPageState extends ConsumerState<PlacesPage> {
  final TextEditingController _search = TextEditingController();
  PlacesFilter _filter = PlacesFilter.all;

  // TODO(M6 slice 3): the editor still edits the legacy controller. Remove
  // this adapter, `_toLegacy` and the legacy import when the editor is rebuilt
  // on `placesActionsProvider`.
  final legacy.PlacesController _legacyEditorController =
      legacy.PlacesController(initialPlaces: const <legacy.SavedPlace>[]);

  @override
  void dispose() {
    _search.dispose();
    _legacyEditorController.dispose();
    super.dispose();
  }

  // TODO(M6 slice 3): temporary adapter to the legacy editor model.
  legacy.SavedPlace _toLegacy(PlaceEntry entry) => legacy.SavedPlace(
    id: entry.id,
    name: entry.name,
    address: entry.address,
    isPinned: entry.isPinned,
    siriPhrase: entry.siriPhrase,
    groupName: entry.groupName,
    category: legacy.PlaceCategory.values.byName(entry.category.name),
  );

  void _openEditor(PlaceEntry? entry) {
    PlaceEditorSheet.show(
      context,
      controller: _legacyEditorController,
      existingPlace: entry == null ? null : _toLegacy(entry),
    );
  }

  void _showSnackBar(String message) {
    final palette = context.palette;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: TextStyle(color: palette.primaryForeground),
          ),
          backgroundColor: palette.foreground,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  String _failureMessage(AppFailure failure, String fallback) {
    if (failure is ForbiddenFailure) {
      return AppLocalizations.of(context).placesForbidden;
    }
    return fallback;
  }

  Future<void> _go(PlaceEntry entry) async {
    final result = await ref.read(placesActionsProvider.notifier).go(entry);
    if (!mounted || !result.isErr) return;
    _showSnackBar(AppLocalizations.of(context).mapsOpenFailed);
  }

  Future<void> _togglePin(PlaceEntry entry) async {
    if (entry is! PrivatePlaceEntry) return;
    final result = await ref
        .read(placesActionsProvider.notifier)
        .togglePin(entry.place);
    if (!mounted) return;
    final failure = result.errorOrNull;
    if (failure != null) {
      _showSnackBar(
        _failureMessage(failure, AppLocalizations.of(context).placesPinFailed),
      );
    }
  }

  Future<void> _confirmDelete(PlaceEntry entry) async {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final body = entry is SharedPlaceEntry
        ? l10n.placeEditorDeleteSharedBody(entry.groupName)
        : l10n.placeEditorDeleteBody;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: palette.surface,
        title: Text(
          l10n.placeEditorDeleteTitle,
          style: textTheme.titleLarge?.copyWith(color: palette.foreground),
        ),
        content: Text(
          body,
          style: textTheme.bodyMedium?.copyWith(color: palette.foreground),
        ),
        actions: <Widget>[
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(0, AppSizes.minTapTarget),
              foregroundColor: palette.mutedForeground,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(0, AppSizes.minTapTarget),
              foregroundColor: palette.error,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final result = await ref.read(placesActionsProvider.notifier).delete(entry);
    if (!mounted) return;
    final failure = result.errorOrNull;
    if (failure != null) {
      _showSnackBar(
        _failureMessage(
          failure,
          AppLocalizations.of(context).placesDeleteFailed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final hasGroups = ref.watch(hasGroupsProvider);
    final entries = ref.watch(placeEntriesProvider);

    // P-R11 / Q3: Groups filter falls back to All when the last group goes.
    ref.listen<bool>(hasGroupsProvider, (_, has) {
      if (!has && _filter == PlacesFilter.groups) {
        setState(() => _filter = PlacesFilter.all);
      }
    });
    final filter = !hasGroups && _filter == PlacesFilter.groups
        ? PlacesFilter.all
        : _filter;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    l10n.placesTitle,
                    style: textTheme.headlineLarge?.copyWith(
                      color: palette.foreground,
                    ),
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: l10n.placesAddTooltip,
                excludeSemantics: true,
                child: SizedBox.square(
                  dimension: AppSizes.minTapTarget,
                  child: Material(
                    color: palette.primaryFill,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => _openEditor(null),
                      child: Icon(CupertinoIcons.add, color: palette.onAccent),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _SearchBar(
            controller: _search,
            onChanged: (_) => setState(() {}),
            onClear: () {
              _search.clear();
              setState(() {});
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          _FilterChipsRow(
            selected: filter,
            showGroups: hasGroups,
            onSelect: (f) => setState(() => _filter = f),
          ),
          entries.when(
            loading: () => const _SkeletonRows(),
            error: (_, _) => _MessageCard(
              icon: CupertinoIcons.exclamationmark_circle,
              title: l10n.placesLoadFailed,
              actionLabel: l10n.placesRetry,
              onAction: () => ref.invalidate(savedPlacesProvider),
            ),
            data: (list) => _buildSections(list, filter),
          ),
        ],
      ),
    );
  }

  Widget _buildSections(List<PlaceEntry> list, PlacesFilter filter) {
    final l10n = AppLocalizations.of(context);
    if (list.isEmpty) {
      return _MessageCard(
        icon: CupertinoIcons.map_pin_ellipse,
        title: l10n.placesNoneTitle,
        body: l10n.placesNoneBody,
      );
    }
    final sections = buildPlacesSections(
      list,
      query: _search.text,
      filter: filter,
    );
    if (sections.isEmpty) {
      return _MessageCard(
        icon: CupertinoIcons.map_pin_slash,
        title: l10n.placesEmptyTitle,
        body: l10n.placesEmptyBody,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (sections.pinned.isNotEmpty) ...<Widget>[
          _SectionHeader(title: l10n.placesSectionPinned),
          for (final e in sections.pinned) _row(e),
        ],
        if (sections.mine.isNotEmpty) ...<Widget>[
          _SectionHeader(title: l10n.placesSectionMine),
          for (final e in sections.mine) _row(e),
        ],
        for (final section in sections.shared) ...<Widget>[
          _SectionHeader(title: l10n.placesSectionShared(section.groupName)),
          for (final e in section.places) _row(e),
        ],
      ],
    );
  }

  Widget _row(PlaceEntry entry) {
    // Private rows: pin + delete. Shared rows: no pin (Q12); delete only when
    // the role can edit (Q11, P-R36).
    final canDelete = switch (entry) {
      PrivatePlaceEntry() => true,
      SharedPlaceEntry(:final role) => role.canEdit,
    };
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.md),
      child: PlaceRowCard(
        key: ValueKey<String>(entry.id),
        entry: entry,
        onGo: () => _go(entry),
        onTap: () => _openEditor(entry),
        onTogglePin: entry is PrivatePlaceEntry
            ? () => _togglePin(entry)
            : null,
        onDelete: canDelete ? () => _confirmDelete(entry) : null,
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          top: AppSpacing.xxl,
          bottom: AppSpacing.sm,
          start: AppSpacing.xs,
        ),
        child: Text(
          title.toUpperCase(),
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: palette.mutedForeground),
        ),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  static const double _iconSize = 18;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final style = textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w400);

    return Container(
      constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: palette.border, width: AppStroke.hairline),
      ),
      padding: const EdgeInsetsDirectional.only(start: AppSpacing.md),
      child: Row(
        children: <Widget>[
          Icon(
            CupertinoIcons.search,
            size: _iconSize,
            color: palette.mutedForeground,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: style?.copyWith(color: palette.foreground),
              decoration: InputDecoration(
                hintText: l10n.placesSearchHint,
                hintStyle: style?.copyWith(color: palette.mutedForeground),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            IconButton(
              tooltip: l10n.placesSearchClear,
              constraints: const BoxConstraints(
                minWidth: AppSizes.minTapTarget,
                minHeight: AppSizes.minTapTarget,
              ),
              onPressed: onClear,
              icon: Icon(
                CupertinoIcons.clear_circled_solid,
                size: _iconSize,
                color: palette.mutedForeground,
              ),
            ),
        ],
      ),
    );
  }
}

class _FilterChipsRow extends StatelessWidget {
  const _FilterChipsRow({
    required this.selected,
    required this.showGroups,
    required this.onSelect,
  });

  final PlacesFilter selected;
  final bool showGroups;
  final ValueChanged<PlacesFilter> onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final filters = <PlacesFilter>[
      for (final f in PlacesFilter.values)
        if (f != PlacesFilter.groups || showGroups) f,
    ];

    String labelOf(PlacesFilter f) => switch (f) {
      PlacesFilter.all => l10n.placesFilterAll,
      PlacesFilter.pinned => l10n.placesFilterPinned,
      PlacesFilter.mine => l10n.placesFilterPrivate,
      PlacesFilter.groups => l10n.placesFilterGroups,
    };

    return SizedBox(
      height: AppSizes.minTapTarget,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final filter = filters[index];
          final isSelected = filter == selected;
          return Semantics(
            button: true,
            selected: isSelected,
            excludeSemantics: true,
            label: labelOf(filter),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () => onSelect(filter),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSizes.minTapTarget,
                  minWidth: AppSizes.minTapTarget,
                ),
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: isSelected ? palette.primaryFill : palette.surface,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(
                        color: isSelected ? palette.primary : palette.border,
                        width: AppStroke.hairline,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.sm,
                      ),
                      child: Text(
                        labelOf(filter),
                        style: isSelected
                            ? textTheme.labelLarge?.copyWith(
                                color: palette.primaryForeground,
                              )
                            : textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w500,
                                color: palette.foreground,
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Two placeholder rows while the first emission is pending (P-R46, Q16).
class _SkeletonRows extends StatelessWidget {
  const _SkeletonRows();

  // Matches a two-line row (padding + name + address).
  static const double _rowHeight = 72;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsetsDirectional.only(top: AppSpacing.xxl),
        child: Column(
          children: <Widget>[
            for (var i = 0; i < 2; i++)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  bottom: AppSpacing.md,
                ),
                child: Container(
                  height: _rowHeight,
                  decoration: BoxDecoration(
                    color: palette.border,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Centered message card: the two empty states and the read-error card.
class _MessageCard extends StatelessWidget {
  const _MessageCard({
    required this.icon,
    required this.title,
    this.body,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? body;
  final String? actionLabel;
  final VoidCallback? onAction;

  static const double _circleSize = AppSizes.minTapTarget + AppSpacing.sm;
  static const double _iconSize = 26;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsetsDirectional.only(top: AppSpacing.xxl),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.xxl,
        vertical: AppSpacing.xxxl,
      ),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: palette.border, width: AppStroke.hairline),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: _circleSize,
            height: _circleSize,
            decoration: BoxDecoration(
              color: palette.primarySoft,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: _iconSize, color: palette.primary),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            title,
            style: textTheme.titleLarge?.copyWith(color: palette.foreground),
            textAlign: TextAlign.center,
          ),
          if (body != null) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Text(
              body!,
              style: textTheme.bodyMedium?.copyWith(
                color: palette.mutedForeground,
              ),
              textAlign: TextAlign.center,
            ),
          ],
          if (actionLabel != null) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(
                  AppSizes.minTapTarget,
                  AppSizes.minTapTarget,
                ),
                foregroundColor: palette.primary,
              ),
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

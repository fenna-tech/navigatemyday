import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/places/places_selection.dart';
import 'package:navigatemyday/features/places/providers/places_notifier.dart';
import 'package:navigatemyday/features/places/providers/places_providers.dart';
import 'package:navigatemyday/features/places/widgets/place_confirm_sheets.dart';
import 'package:navigatemyday/features/places/widgets/place_editor_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_field.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/ui/app_skeleton.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';
import 'package:navigatemyday/ui/app_toast.dart';
import 'package:navigatemyday/ui/large_title_bar.dart';
import 'package:navigatemyday/ui/nav_pill_clearance.dart';
import 'package:navigatemyday/ui/place_row.dart';

/// Places list screen (S6, v2): large title with "+", search, then one flat
/// list of private places, or "My places" plus one section per group
/// (V-PL-1..9).
///
/// The search text is widget state (P-R10): the tab shell keeps this page
/// alive, so it survives tab switches but not launches.
class PlacesPage extends ConsumerStatefulWidget {
  const PlacesPage({super.key});

  @override
  ConsumerState<PlacesPage> createState() => _PlacesPageState();
}

class _PlacesPageState extends ConsumerState<PlacesPage> {
  static const Duration _searchAnnounceDelay = Duration(milliseconds: 500);
  static const int _skeletonRows = 4;

  final TextEditingController _search = TextEditingController();
  Timer? _searchTimer;

  bool _syncRequested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // One Groups sync the first time the tab is shown after launch (Q14,
    // P-R43). The shell builds every tab at launch, so wait until visible.
    if (!_syncRequested && Visibility.of(context)) {
      _syncRequested = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(
          ref.read(groupsNotifierProvider.notifier).restoreIfEmptyThenSync(),
        );
      });
    }
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _openEditor(PlaceEntry? entry) async {
    final result = await PlaceEditorSheet.show(context, entry: entry);
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final toast = ToastController.of(context);
    switch (result) {
      case PlaceEditorResult.saved:
        toast.show(kind: AppStatusKind.success, text: l10n.placesSavedToast);
      case PlaceEditorResult.movedCopyRemains:
        toast.show(kind: AppStatusKind.info, text: l10n.placesMovedCopyRemains);
      case PlaceEditorResult.deleted:
      case PlaceEditorResult.moved:
      case null:
        break;
    }
  }

  /// Runs the Groups sync (Q14); failures show no banner. Pull and the
  /// "Refresh" action both come here, and both announce (A11Y-PL-13).
  Future<void> _refresh() async {
    final l10n = AppLocalizations.of(context);
    A11yAnnouncer.announce(context, l10n.placesRefreshing);
    await ref.read(groupsNotifierProvider.notifier).syncAll();
    if (!mounted) return;
    A11yAnnouncer.announce(context, l10n.placesRefreshed);
  }

  String _failureMessage(AppFailure failure, String fallback) {
    if (failure is ForbiddenFailure) {
      return AppLocalizations.of(context).placesForbidden;
    }
    return fallback;
  }

  Future<void> _onPinChanged(PlaceEntry entry, bool pin) async {
    final l10n = AppLocalizations.of(context);
    final toast = ToastController.of(context);
    final actions = ref.read(placesActionsProvider.notifier);
    if (!pin) {
      final confirmed = await showUnpinPlaceSheet(
        context,
        placeName: entry.name,
      );
      if (!confirmed || !mounted) return;
    }
    final failure = pin
        ? (await actions.pin(entry.id)).errorOrNull
        : (await actions.unpin(entry.id)).errorOrNull;
    if (!mounted) return;
    if (failure != null) {
      toast.show(
        kind: AppStatusKind.error,
        text: _failureMessage(failure, l10n.placesPinFailed),
      );
    } else if (pin) {
      toast.show(kind: AppStatusKind.success, text: l10n.placesPinnedToast);
    }
  }

  void _onSearchChanged(String _) {
    setState(() {});
    _searchTimer?.cancel();
    _searchTimer = Timer(_searchAnnounceDelay, _announceSearchResults);
  }

  void _clearSearch() {
    _search.clear();
    _onSearchChanged('');
  }

  void _announceSearchResults() {
    if (!mounted) return;
    final list = ref.read(placeEntriesProvider).valueOrNull;
    if (list == null) return;
    final sections = buildPlacesSections(list, query: _search.text);
    final count =
        sections.mine.length +
        sections.shared.fold<int>(0, (n, s) => n + s.places.length);
    A11yAnnouncer.announce(
      context,
      AppLocalizations.of(context).placesSearchResults(count),
    );
  }

  @override
  Widget build(BuildContext context) {
    final clearance = NavPillClearance.of(context);
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final entries = ref.watch(placeEntriesProvider);

    return SafeArea(
      child: RefreshIndicator(
        color: palette.primary,
        backgroundColor: palette.surface,
        onRefresh: _refresh,
        child: Semantics(
          container: true,
          customSemanticsActions: <CustomSemanticsAction, VoidCallback>{
            CustomSemanticsAction(label: l10n.placesRefreshAction): () {
              unawaited(_refresh());
            },
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsetsDirectional.only(
              bottom: clearance > 0 ? clearance : AppSpacing.md,
            ),
            children: <Widget>[
              LargeTitleBar(
                title: l10n.placesTitle,
                actions: <Widget>[
                  LargeTitleBarAction(
                    icon: AppIcons.add,
                    semanticLabel: l10n.placesAddTooltip,
                    onPressed: () => _openEditor(null),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.lg,
                ),
                child: _SearchField(
                  controller: _search,
                  onChanged: _onSearchChanged,
                  onClear: _clearSearch,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppLoadingSwitcher(
                loading: entries.isLoading && !entries.hasValue,
                skeleton: const _SkeletonRows(count: _skeletonRows),
                child: entries.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => _MessageCard(
                    icon: AppIcons.error.fill,
                    title: l10n.placesLoadFailed,
                    actionLabel: l10n.placesRetry,
                    actionKind: AppButtonKind.secondary,
                    onAction: () => ref.invalidate(savedPlacesProvider),
                  ),
                  data: _buildSections,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSections(List<PlaceEntry> list) {
    final l10n = AppLocalizations.of(context);
    if (list.isEmpty) {
      return _MessageCard(
        icon: AppIcons.place.regular,
        title: l10n.placesNoneTitle,
        body: l10n.placesNoneBody,
        actionLabel: l10n.placesAddTooltip,
        actionKind: AppButtonKind.primary,
        onAction: () => _openEditor(null),
      );
    }
    final sections = buildPlacesSections(list, query: _search.text);
    if (sections.isEmpty) {
      return _MessageCard(
        icon: AppIcons.placeOff.regular,
        title: l10n.placesNoMatchTitle,
        body: l10n.placesNoMatchBody,
      );
    }
    // V-PL-6: headers only when at least one shared section is visible.
    final showHeaders = sections.shared.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (showHeaders && sections.mine.isNotEmpty)
          _SectionHeader(title: l10n.placesSectionMine),
        for (final e in sections.mine) _row(e),
        for (final section in sections.shared) ...<Widget>[
          _SectionHeader(title: l10n.placesSectionShared(section.groupName)),
          for (final e in section.places) _row(e),
        ],
      ],
    );
  }

  Widget _row(PlaceEntry entry) {
    final l10n = AppLocalizations.of(context);
    final readOnly = switch (entry) {
      SharedPlaceEntry(:final role) => !role.canEdit,
      PrivatePlaceEntry() => false,
    };
    final label = <String>[
      entry.name,
      if (entry.address.trim().isNotEmpty) entry.address,
      if (readOnly) l10n.placesRowReadOnly,
    ].join(', ');
    return PlaceRow(
      key: ValueKey<String>(entry.id),
      icon: AppIcons.placeIcon(entry.icon),
      name: entry.name,
      address: entry.address,
      pinned: entry.isPinned,
      onPinChanged: (pin) => _onPinChanged(entry, pin),
      onTap: () => _openEditor(entry),
      semanticLabel: label,
      limitLines: true,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          top: AppSpacing.xxl,
          bottom: AppSpacing.sm,
          start: AppSpacing.lg,
          end: AppSpacing.lg,
        ),
        child: Text(
          title.toUpperCase(),
          style: AppTextStyles.sectionLabel(context.palette),
        ),
      ),
    );
  }
}

/// [AppField] with a "Clear search" button shown only while there is text
/// (A11Y-PL-2).
class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    return Stack(
      alignment: AlignmentDirectional.centerEnd,
      children: <Widget>[
        AppField(
          controller: controller,
          semanticLabel: l10n.placesSearchHint,
          hint: l10n.placesSearchHint,
          showClear: false,
          onChanged: onChanged,
          textInputAction: TextInputAction.search,
        ),
        if (controller.text.isNotEmpty)
          Semantics(
            button: true,
            label: l10n.placesSearchClear,
            onTap: onClear,
            excludeSemantics: true,
            child: SizedBox(
              width: AppSizes.minTapTarget,
              height: AppSizes.minTapTarget,
              child: AppPressable(
                onPressed: onClear,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: Center(
                  child: Icon(
                    AppIcons.clear.regular,
                    size: AppSizes.iconMd,
                    color: palette.mutedForeground,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Static placeholder rows while the first emission is pending (V-PL-9).
class _SkeletonRows extends StatelessWidget {
  const _SkeletonRows({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpacing.lg),
      child: Column(
        children: <Widget>[
          for (var i = 0; i < count; i++)
            const Padding(
              padding: EdgeInsetsDirectional.only(bottom: AppSpacing.md),
              child: AppSkeleton(kind: AppSkeletonKind.row),
            ),
        ],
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
    this.actionKind = AppButtonKind.primary,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? body;
  final String? actionLabel;
  final AppButtonKind actionKind;
  final VoidCallback? onAction;

  static const double _circleSize = AppSizes.minTapTarget + AppSpacing.sm;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpacing.lg),
      child: Container(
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
            ExcludeSemantics(
              child: Container(
                width: _circleSize,
                height: _circleSize,
                decoration: BoxDecoration(
                  color: palette.primarySoft,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  size: AppSizes.iconLg,
                  color: palette.primary,
                ),
              ),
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
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                kind: actionKind,
                label: actionLabel!,
                onPressed: onAction,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

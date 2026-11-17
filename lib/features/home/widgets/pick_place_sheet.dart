import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:navigatemyday/app/toast_controller_provider.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/features/places/providers/places_add_request.dart';
import 'package:navigatemyday/features/places/providers/places_notifier.dart';
import 'package:navigatemyday/features/places/providers/places_providers.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';
import 'package:navigatemyday/ui/nav_pill.dart';
import 'package:navigatemyday/ui/place_row.dart';
import 'package:navigatemyday/ui/sheet_container.dart';

/// Opens the "Pin a place" sheet (V-HOME-5, V-HOME-16, V-HOME-18): the places
/// that are not pinned yet, A to Z. Tapping one pins it, closes the sheet and
/// shows "Pinned to Home". When nothing is left to pin, the sheet offers
/// "Add a place", which opens the Places tab's add editor.
///
/// Focus returns to [returnFocusTo] (the "+ Pin" pill) when the sheet closes,
/// except after "Add a place", which leaves Home (A11Y-GLB-10).
Future<void> showPickPlaceSheet(
  BuildContext context,
  WidgetRef ref, [
  FocusNode? returnFocusTo,
]) async {
  final shell = StatefulNavigationShell.maybeOf(context);
  final addPlace = await showAppSheet<bool>(
    context,
    builder: (_) => _PickPlaceSheet(shell: shell),
  );
  if (addPlace != true &&
      returnFocusTo != null &&
      returnFocusTo.canRequestFocus) {
    returnFocusTo.requestFocus();
  }
}

class _PickPlaceSheet extends ConsumerWidget {
  const _PickPlaceSheet({required this.shell});

  final StatefulNavigationShellState? shell;

  Future<void> _pin(BuildContext context, WidgetRef ref, PlaceEntry e) async {
    final l10n = AppLocalizations.of(context);
    final toast = ref.read(toastControllerProvider);
    final navigator = Navigator.of(context);
    final result = await ref.read(placesActionsProvider.notifier).pin(e.id);
    if (result.errorOrNull != null) {
      toast.show(kind: AppStatusKind.error, text: l10n.placesPinFailed);
      return;
    }
    if (navigator.mounted) navigator.pop(false);
    toast.show(kind: AppStatusKind.success, text: l10n.placesPinnedToast);
  }

  void _addPlace(BuildContext context, WidgetRef ref) {
    Navigator.of(context).pop(true);
    shell?.goBranch(NavPillDestination.places.index);
    ref.read(placesAddRequestProvider.notifier).request();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final async = ref.watch(unpinnedPlacesProvider);
    // Already sorted by name then id (V-HOME-16).
    final places = async.valueOrNull ?? const <PlaceEntry>[];
    final isEmpty = async.hasValue && places.isEmpty;

    return SheetContainer(
      semanticTitle: l10n.homePinSheetTitle,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              isEmpty ? l10n.homePinEmptyTitle : l10n.homePinSheetTitle,
              style: AppTextStyles.sheetTitle(palette),
            ),
          ),
          if (isEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.homePinEmptyBody,
              style: TextStyle(
                fontSize: AppFontSize.body,
                color: palette.mutedForeground,
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            AppButton(
              kind: AppButtonKind.primary,
              expand: true,
              label: l10n.placesAddAPlace,
              onPressed: () => _addPlace(context, ref),
            ),
          ] else if (!async.hasValue) ...[
            const SizedBox(height: AppSpacing.lg),
            if (async.hasError)
              Text(
                l10n.placesLoadFailed,
                style: TextStyle(
                  fontSize: AppFontSize.body,
                  color: palette.mutedForeground,
                ),
              )
            else
              Center(
                child: Semantics(
                  label: l10n.uiLoading,
                  excludeSemantics: true,
                  child: SizedBox(
                    width: AppSizes.iconMd,
                    height: AppSizes.iconMd,
                    child: CircularProgressIndicator(
                      strokeWidth: AppStroke.selected,
                      color: palette.primary,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
          ] else ...[
            const SizedBox(height: AppSpacing.md),
            for (final entry in places)
              PlaceRow(
                key: ValueKey<String>(entry.id),
                icon: AppIcons.placeIcon(entry.icon),
                name: entry.name,
                address: entry.address,
                pinned: false,
                semanticLabel: l10n.homePinRowSemantics(
                  entry.name,
                  entry.address,
                ),
                limitLines: true,
                onTap: () => unawaited(_pin(context, ref, entry)),
              ),
          ],
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            kind: AppButtonKind.text,
            expand: true,
            label: l10n.commonCancel,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );
  }
}

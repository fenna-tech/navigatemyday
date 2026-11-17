import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/features/directions/directions_destination.dart';
import 'package:navigatemyday/features/directions/start_directions_flow.dart';
import 'package:navigatemyday/features/home/widgets/pick_place_sheet.dart';
import 'package:navigatemyday/features/places/providers/places_providers.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/ui/place_pill.dart';

/// The pinned places row between the header (and banner) and the hero
/// (V-HOME-3..5): one pill per pinned place in pin order, then "+ Pin".
///
/// While loading, on error, or with no pins it shows only "+ Pin" (V-HOME-5).
/// At text scale >= 2.0 the pills wrap onto several lines so all stay visible
/// (A11Y-HOME-4). Owns its 16 dp gap to the hero.
class HomePinnedRowSlot extends ConsumerStatefulWidget {
  const HomePinnedRowSlot({super.key});

  @override
  ConsumerState<HomePinnedRowSlot> createState() => _HomePinnedRowSlotState();
}

class _HomePinnedRowSlotState extends ConsumerState<HomePinnedRowSlot> {
  static const double _wrapTextScale = 2.0;

  final FocusNode _addPinFocus = FocusNode(debugLabel: 'HomeAddPin');

  /// One node per pinned place id, so focus returns to the pill that opened
  /// the directions sheet (D-4).
  final Map<String, FocusNode> _pillFocus = <String, FocusNode>{};

  @override
  void dispose() {
    for (final node in _pillFocus.values) {
      node.dispose();
    }
    _addPinFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final pinned =
        ref.watch(pinnedPlacesProvider).valueOrNull ?? const <PlaceEntry>[];
    final ids = pinned.map((e) => e.id).toSet();
    final removed = _pillFocus.keys.where((id) => !ids.contains(id)).toList();
    for (final id in removed) {
      final node = _pillFocus.remove(id)!;
      // Disposed after the frame: the old pill still holds it this build.
      WidgetsBinding.instance.addPostFrameCallback((_) => node.dispose());
    }
    final maxPillWidth = MediaQuery.sizeOf(context).width - 2 * AppSpacing.lg;

    Widget limited(Widget pill) => ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxPillWidth),
      child: pill,
    );

    final pills = <Widget>[
      for (final entry in pinned)
        limited(
          PlacePill(
            key: ValueKey<String>(entry.id),
            focusNode: _pillFocus.putIfAbsent(
              entry.id,
              () => FocusNode(debugLabel: 'HomePinnedPill'),
            ),
            icon: AppIcons.placeIcon(entry.icon),
            label: entry.name,
            semanticLabel: l10n.homePinnedPillSemantics(entry.name),
            onTap: () => unawaited(
              showStartDirections(
                context,
                ref,
                DirectionsDestination.fromPlace(
                  entry,
                  defaultMode: ref
                      .read(settingsNotifierProvider)
                      .defaultTravelMode,
                ),
                returnFocusTo: _pillFocus[entry.id],
              ),
            ),
          ),
        ),
      limited(
        AddPinPill(
          focusNode: _addPinFocus,
          semanticLabel: l10n.homePinAddSemantics,
          onTap: () =>
              unawaited(showPickPlaceSheet(context, ref, _addPinFocus)),
        ),
      ),
    ];

    final wrap = MediaQuery.textScalerOf(context).scale(1) >= _wrapTextScale;
    final Widget content = wrap
        ? Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.lg,
            ),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: pills,
            ),
          )
        : SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.lg,
            ),
            child: Row(
              children: [
                for (var i = 0; i < pills.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.sm),
                  pills[i],
                ],
              ],
            ),
          );

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.lg),
      child: content,
    );
  }
}

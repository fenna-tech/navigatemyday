import 'dart:async';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/data/geocoding/geo_point.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/location/location_service_provider.dart';
import 'package:navigatemyday/data/location/search_origin.dart';
import 'package:navigatemyday/data/places/address_search.dart';
import 'package:navigatemyday/data/places/models/address_models.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/places/place_validation.dart';
import 'package:navigatemyday/data/places/places_providers.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/places/providers/places_notifier.dart';
import 'package:navigatemyday/features/places/widgets/place_confirm_sheets.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_motion.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_field.dart';
import 'package:navigatemyday/ui/app_pressable.dart';
import 'package:navigatemyday/ui/icon_picker_cell.dart';
import 'package:navigatemyday/ui/setting_row.dart';
import 'package:navigatemyday/ui/settings_toggle_row.dart';
import 'package:navigatemyday/ui/sheet_container.dart';
import 'package:navigatemyday/ui/sheet_with_actions.dart';
import 'package:navigatemyday/ui/suggestion_row.dart';

/// How the editor closed, when it did not just cancel (P-R24, P-R25, P-R38).
enum PlaceEditorResult {
  saved,
  deleted,
  moved,

  /// Moved to the group, but the private copy could not be deleted; the page
  /// tells the user (`placesMovedCopyRemains`).
  movedCopyRemains,

  /// Saved, but the pin change failed; the page tells the user
  /// (`placesPinFailed`).
  savedPinFailed,
}

/// The legacy `category` that keeps Assisted Care and the event editor working
/// for a place with this picker [icon] (V-PL-21).
PlaceCategory _categoryForIcon(String? icon) => switch (icon) {
  'house' => PlaceCategory.home,
  'first-aid' => PlaceCategory.clinic,
  'barbell' => PlaceCategory.fitness,
  'briefcase' => PlaceCategory.work,
  _ => PlaceCategory.other,
};

/// v2 place editor sheet (V-PL-10..20, V-PL-22, V-PL-23, A11Y-PL-6..12,
/// A11Y-PL-14) for adding, editing, moving and deleting a place.
///
/// [entry] is null to add a private place. A shared place whose role cannot
/// edit opens read-only (V-PL-19); only its pin can change, at once.
class PlaceEditorSheet extends ConsumerStatefulWidget {
  const PlaceEditorSheet({super.key, this.entry});

  final PlaceEntry? entry;

  /// Shows the editor. Completes with how it closed, or null when cancelled.
  ///
  /// The built-in drag is disabled: it pops the route without a PopScope
  /// check, so a dirty editor could be lost (V-PL-16). The sheet handles
  /// swipe-down itself, and it, the scrim, back and Escape all go through the
  /// dirty guard.
  static Future<PlaceEditorResult?> show(
    BuildContext context, {
    PlaceEntry? entry,
  }) async {
    final opener = FocusManager.instance.primaryFocus;
    final scrim = context.palette.scrim.withValues(alpha: AppOpacity.scrim);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    try {
      return await showModalBottomSheet<PlaceEditorResult>(
        useRootNavigator: true,
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        enableDrag: false,
        backgroundColor: Colors.transparent,
        barrierColor: scrim,
        elevation: 0,
        sheetAnimationStyle: reduceMotion
            ? AnimationStyle.noAnimation
            : AnimationStyle(
                duration: AppMotion.slow,
                reverseDuration: AppMotion.fast,
                curve: AppMotion.standard,
                reverseCurve: AppMotion.exit,
              ),
        builder: (_) => PlaceEditorSheet(entry: entry),
      );
    } finally {
      if (opener != null && opener.canRequestFocus && opener.context != null) {
        opener.requestFocus();
      }
    }
  }

  @override
  ConsumerState<PlaceEditorSheet> createState() => _PlaceEditorSheetState();
}

class _PlaceEditorSheetState extends ConsumerState<PlaceEditorSheet> {
  /// At this text scale and above Cancel and Save stack, Save first.
  static const double _stackActionsScale = 1.3;

  static const Duration _debounceDelay = Duration(milliseconds: 300);
  static const Duration _blurHideDelay = Duration(milliseconds: 150);

  /// Delay after the suggestions settle before the count is announced
  /// (A11Y-PL-7).
  static const Duration _countAnnounceDelay = Duration(milliseconds: 500);
  static const int _maxSuggestions = 4;

  late final TextEditingController _name;
  late final TextEditingController _address;
  late final TextEditingController _phrase;
  final FocusNode _addressFocus = FocusNode();
  late final AddressSearch _search;

  late bool _isPinned;
  String? _icon;
  String? _error;

  /// A save, move or delete is running.
  bool _busy = false;

  /// The place write succeeded but the follow-up pin change failed.
  bool _pinFailedAfterSave = false;
  bool _saving = false;

  /// A read-only pin change is running.
  bool _pinning = false;
  bool _discardOpen = false;

  // Coordinates of the picked suggestion; dropped when the text is edited.
  double? _lat;
  double? _lng;
  String? _googlePlaceId;

  // Autocomplete (V-PL-11).
  late String _sessionToken;
  Timer? _debounce;
  Timer? _blurTimer;
  Timer? _countTimer;
  CancelToken? _suggestCancel;
  CancelToken? _detailsCancel;
  List<AddressSuggestion> _suggestions = const <AddressSuggestion>[];
  bool _suggestionsFailed = false;
  bool _addressFocused = false;

  /// Bumped by every user edit of the address and every pick; an answer for an
  /// older value is dropped.
  int _epoch = 0;

  PlaceEntry? get _entry => widget.entry;

  bool get _readOnly {
    final entry = _entry;
    return entry is SharedPlaceEntry && !entry.role.canEdit;
  }

  bool get _isPrivate => _entry == null || _entry is PrivatePlaceEntry;

  bool get _hasName => _name.text.trim().isNotEmpty;
  bool get _hasAddress => _address.text.trim().isNotEmpty;

  /// Name, address, phrase, icon or pin differs from the opening values
  /// (V-PL-16). Never for a read-only place: its pin applies at once.
  bool get _dirty {
    if (_readOnly) return false;
    final entry = _entry;
    return _name.text != (entry?.name ?? '') ||
        _address.text != (entry?.address ?? '') ||
        _phrase.text.trim() != (entry?.siriPhrase ?? '').trim() ||
        _icon != entry?.icon ||
        _isPinned != (entry?.isPinned ?? false);
  }

  @override
  void initState() {
    super.initState();
    final entry = _entry;
    _name = TextEditingController(text: entry?.name ?? '')
      ..addListener(_onFormChanged);
    _address = TextEditingController(text: entry?.address ?? '')
      ..addListener(_onFormChanged);
    _phrase = TextEditingController(text: entry?.siriPhrase ?? '')
      ..addListener(_onFormChanged);
    _isPinned = entry?.isPinned ?? false;
    _icon = entry?.icon;
    if (entry is PrivatePlaceEntry) {
      _lat = entry.place.lat;
      _lng = entry.place.lng;
      _googlePlaceId = entry.place.googlePlaceId;
    }
    _search = ref.read(addressSearchProvider);
    unawaited(_loadSearchOrigin());
    _sessionToken = _search.newSessionToken();
    _addressFocus.addListener(_onAddressFocusChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _blurTimer?.cancel();
    _countTimer?.cancel();
    _suggestCancel?.cancel();
    _detailsCancel?.cancel();
    _addressFocus.removeListener(_onAddressFocusChanged);
    _addressFocus.dispose();
    _name.dispose();
    _address.dispose();
    _phrase.dispose();
    super.dispose();
  }

  /// Save and the dirty guard depend on the text, so rebuild on every edit.
  void _onFormChanged() {
    if (mounted) setState(() {});
  }

  // ---------------------------------------------------------------------
  // Closing (V-PL-16)
  // ---------------------------------------------------------------------

  void _onClose() => unawaited(_requestClose());

  /// Cancel, Close, scrim, back and Escape: closes at once when clean, else
  /// asks to discard; "Keep editing" returns focus to where it was.
  Future<void> _requestClose() async {
    if (_busy || _discardOpen) return;
    if (!_dirty) {
      Navigator.of(context).pop();
      return;
    }
    final restore = FocusManager.instance.primaryFocus;
    _discardOpen = true;
    final discard = await showDiscardPlaceChangesSheet(context);
    _discardOpen = false;
    if (!mounted) return;
    if (discard) {
      Navigator.of(context).pop();
    } else if (restore != null &&
        restore.canRequestFocus &&
        restore.context != null) {
      restore.requestFocus();
    }
  }

  // ---------------------------------------------------------------------
  // Autocomplete
  // ---------------------------------------------------------------------

  void _onAddressFocusChanged() {
    _blurTimer?.cancel();
    if (_addressFocus.hasFocus) {
      if (!_addressFocused) setState(() => _addressFocused = true);
    } else {
      // Keep the list a moment so a tap on a suggestion still registers.
      _blurTimer = Timer(_blurHideDelay, () {
        if (mounted) setState(() => _addressFocused = false);
      });
    }
  }

  void _onAddressChanged(String text) {
    _epoch++;
    _debounce?.cancel();
    _countTimer?.cancel();
    _suggestCancel?.cancel();
    _detailsCancel?.cancel();
    final query = text.trim();
    setState(() {
      // The coordinates no longer describe the text (P-R32).
      _lat = null;
      _lng = null;
      _googlePlaceId = null;
      _suggestionsFailed = false;
      if (query.length < kMinAddressQueryLength) {
        _suggestions = const <AddressSuggestion>[];
      }
    });
    if (query.length < kMinAddressQueryLength) return;
    final epoch = _epoch;
    _debounce = Timer(_debounceDelay, () {
      if (mounted) _runSuggest(query, epoch);
    });
  }

  /// The user's position for nearest-first suggestions (P-R59), read once
  /// when the editor opens; null until it arrives or when there is none.
  GeoPoint? _searchOrigin;

  Future<void> _loadSearchOrigin() async {
    final origin = await searchOriginFrom(ref.read(locationServiceProvider));
    if (mounted) _searchOrigin = origin;
  }

  Future<void> _runSuggest(String query, int epoch) async {
    final cancel = _suggestCancel = CancelToken();
    final result = await _search.suggest(
      query,
      sessionToken: _sessionToken,
      languageCode: Localizations.localeOf(context).languageCode,
      near: _searchOrigin,
      cancelToken: cancel,
    );
    // A cancelled request answers with an Err; it is dropped here too.
    if (!mounted || epoch != _epoch || cancel.isCancelled) return;
    switch (result) {
      case Ok<List<AddressSuggestion>, AppFailure>(:final value):
        setState(() {
          _suggestions = value.take(_maxSuggestions).toList();
          _suggestionsFailed = false;
        });
        if (_suggestions.isNotEmpty) _scheduleCountAnnouncement(epoch);
      case Err<List<AddressSuggestion>, AppFailure>():
        setState(() {
          _suggestions = const <AddressSuggestion>[];
          _suggestionsFailed = true;
        });
        A11yAnnouncer.announce(
          context,
          AppLocalizations.of(context).placeEditorSuggestionsFailed,
        );
    }
  }

  /// One polite "n suggestions" once the list has settled, not per
  /// keystroke (A11Y-PL-7).
  void _scheduleCountAnnouncement(int epoch) {
    _countTimer?.cancel();
    _countTimer = Timer(_countAnnounceDelay, () {
      if (!mounted ||
          epoch != _epoch ||
          _suggestions.isEmpty ||
          !_addressFocused) {
        return;
      }
      A11yAnnouncer.announce(
        context,
        AppLocalizations.of(context)
            .placeEditorSuggestionsCount(_suggestions.length),
      );
    });
  }

  Future<void> _pick(AddressSuggestion suggestion) async {
    final token = _sessionToken;
    // The pick ends the session; the next suggestions start a new one (P-R31).
    _sessionToken = _search.newSessionToken();
    _debounce?.cancel();
    _countTimer?.cancel();
    _suggestCancel?.cancel();
    _detailsCancel?.cancel();
    final epoch = ++_epoch;
    final cancel = _detailsCancel = CancelToken();
    final language = Localizations.localeOf(context).languageCode;

    _address.value = TextEditingValue(
      text: suggestion.fullText,
      selection: TextSelection.collapsed(offset: suggestion.fullText.length),
    );
    setState(() {
      _lat = null;
      _lng = null;
      _googlePlaceId = null;
      _suggestions = const <AddressSuggestion>[];
      _suggestionsFailed = false;
    });
    // Focus returns to the field (A11Y-PL-7).
    _addressFocus.requestFocus();

    final result = await _search.details(
      suggestion.placeId,
      sessionToken: token,
      languageCode: language,
      cancelToken: cancel,
    );
    // Edited since the pick: the answer no longer describes the text.
    if (!mounted || epoch != _epoch || cancel.isCancelled) return;
    // A failure keeps the chosen text without coordinates and says nothing.
    if (result case Ok<AddressDetails, AppFailure>(:final value)) {
      final formatted = value.formattedAddress.trim();
      if (formatted.isNotEmpty && formatted.length <= kMaxPlaceAddressLength) {
        _address.value = TextEditingValue(
          text: formatted,
          selection: TextSelection.collapsed(offset: formatted.length),
        );
      }
      setState(() {
        _lat = value.lat;
        _lng = value.lng;
        _googlePlaceId = value.placeId;
      });
    }
  }

  // ---------------------------------------------------------------------
  // Icon and pin
  // ---------------------------------------------------------------------

  void _onIconChanged(String? key) {
    setState(() => _icon = key);
    if (key == null) {
      A11yAnnouncer.announce(
        context,
        AppLocalizations.of(context).placeEditorIconCleared,
      );
    }
  }

  /// Read-only place (V-PL-19): the pin applies at once, no confirmation; a
  /// failure reverts the toggle and shows the inline message.
  Future<void> _setPinNow(bool value) async {
    final entry = _entry;
    if (entry == null || _pinning) return;
    final fallback = AppLocalizations.of(context).placesPinFailed;
    setState(() {
      _isPinned = value;
      _pinning = true;
      _error = null;
    });
    final actions = ref.read(placesActionsProvider.notifier);
    final Result<void, AppFailure> result;
    if (value) {
      result = (await actions.pin(entry.id)).map<void>((_) {});
    } else {
      result = await actions.unpin(entry.id);
    }
    if (!mounted) return;
    switch (result) {
      case Ok<void, AppFailure>():
        setState(() => _pinning = false);
      case Err<void, AppFailure>():
        setState(() {
          _isPinned = !value;
          _pinning = false;
          _error = fallback;
        });
        A11yAnnouncer.announce(context, fallback, assertive: true);
    }
  }

  // ---------------------------------------------------------------------
  // Save, move, delete
  // ---------------------------------------------------------------------

  void _fail(AppFailure failure, String fallback) {
    final message = failure is ForbiddenFailure
        ? AppLocalizations.of(context).placesForbidden
        : fallback;
    setState(() {
      _busy = false;
      _saving = false;
      _error = message;
    });
    A11yAnnouncer.announce(context, message, assertive: true);
  }

  /// Pins or unpins [id] when the toggle differs from [wasPinned] (pins are not
  /// part of `update`).
  Future<Result<void, AppFailure>> _applyPin(
    PlacesActions actions,
    String id, {
    required bool wasPinned,
  }) async {
    if (_isPinned == wasPinned) return const Ok<void, AppFailure>(null);
    return _isPinned
        ? (await actions.pin(id)).map<void>((_) {})
        : actions.unpin(id);
  }

  Future<Result<void, AppFailure>> _updatePrivate(
    PlacesActions actions,
    SavedPlace place,
  ) async {
    final saved = await actions.update(
      place.copyWith(
        name: _name.text,
        address: _address.text,
        lat: _lat,
        lng: _lng,
        googlePlaceId: _googlePlaceId,
        icon: _icon,
        category: _categoryForIcon(_icon),
        siriPhrase: _phrase.text.trim().isEmpty ? null : _phrase.text.trim(),
      ),
    );
    if (saved case Err<SavedPlace, AppFailure>(:final error)) {
      return Err<void, AppFailure>(error);
    }
    return _pinAfterSave(actions, place.id, wasPinned: place.isPinned);
  }

  /// The place is already saved, so a pin failure is not a save failure: it is
  /// remembered in [_pinFailedAfterSave] and reported as `savedPinFailed`.
  Future<Result<void, AppFailure>> _pinAfterSave(
    PlacesActions actions,
    String id, {
    required bool wasPinned,
  }) async {
    final pinned = await _applyPin(actions, id, wasPinned: wasPinned);
    if (pinned case Err<void, AppFailure>()) _pinFailedAfterSave = true;
    return const Ok<void, AppFailure>(null);
  }

  Future<void> _save() async {
    if (_busy || _readOnly || !_hasName || !_hasAddress) return;
    final entry = _entry;
    final l10n = AppLocalizations.of(context);
    final fallback = l10n.placesSaveFailed;
    final phrase = _phrase.text.trim();
    _pinFailedAfterSave = false;
    setState(() {
      _busy = true;
      _saving = true;
      _error = null;
    });
    A11yAnnouncer.announce(context, l10n.placeEditorSaving);

    final actions = ref.read(placesActionsProvider.notifier);
    final Result<void, AppFailure> result = switch (entry) {
      null => (await actions.create(
        name: _name.text,
        address: _address.text,
        lat: _lat,
        lng: _lng,
        googlePlaceId: _googlePlaceId,
        category: _categoryForIcon(_icon),
        icon: _icon,
        pin: _isPinned,
        siriPhrase: phrase.isEmpty ? null : phrase,
      )).map<void>((_) {}),
      PrivatePlaceEntry(:final place) => await _updatePrivate(actions, place),
      final SharedPlaceEntry shared => await _updateShared(actions, shared),
    };
    if (!mounted) return;
    switch (result) {
      case Ok<void, AppFailure>():
        Navigator.of(context).pop(
          _pinFailedAfterSave
              ? PlaceEditorResult.savedPinFailed
              : PlaceEditorResult.saved,
        );
      case Err<void, AppFailure>(:final error):
        _fail(error, fallback);
    }
  }

  Future<Result<void, AppFailure>> _updateShared(
    PlacesActions actions,
    SharedPlaceEntry entry,
  ) async {
    final saved = await actions.updateShared(
      entry,
      name: _name.text,
      address: _address.text,
    );
    if (saved case Err<void, AppFailure>()) return saved;
    return _pinAfterSave(actions, entry.id, wasPinned: entry.isPinned);
  }

  Future<void> _delete() async {
    final entry = _entry;
    if (_busy || _readOnly || entry == null) return;
    final fallback = AppLocalizations.of(context).placesDeleteFailed;
    final confirmed = await showDeletePlaceSheet(
      context,
      groupName: entry is SharedPlaceEntry ? entry.groupName : null,
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await ref.read(placesActionsProvider.notifier).delete(entry);
    if (!mounted) return;
    switch (result) {
      case Ok<void, AppFailure>():
        Navigator.of(context).pop(PlaceEditorResult.deleted);
      case Err<void, AppFailure>(:final error):
        _fail(error, fallback);
    }
  }

  Future<void> _move() async {
    final entry = _entry;
    if (_busy || entry is! PrivatePlaceEntry || !_hasName || !_hasAddress) {
      return;
    }
    final groups = ref
        .read(groupsNotifierProvider)
        .groups
        .where((g) => g.role.canEdit)
        .toList();
    if (groups.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    final fallback = l10n.placesMoveFailed;

    final group = await _chooseGroup(groups);
    if (group == null || !mounted) return;
    final confirmed = await SheetWithActions.show(
      context,
      kind: SheetActionKind.primary,
      title: l10n.placeEditorMoveTitle,
      body: l10n.placeEditorMoveConfirmBody(group.name),
      actionLabel: l10n.commonMove,
    );
    if (!confirmed || !mounted) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    // The form's current values, not the stored ones (P-R40).
    final result = await ref
        .read(placesActionsProvider.notifier)
        .moveToGroup(
          place: entry.place,
          groupId: group.id,
          name: _name.text,
          address: _address.text,
        );
    if (!mounted) return;
    switch (result) {
      case Ok<PlaceMoveOutcome, AppFailure>(:final value):
        // The pin toggle is not part of the move; apply it to the shared copy
        // (same id). The move succeeded, so a pin failure does not block.
        if (_isPinned != entry.isPinned) {
          final actions = ref.read(placesActionsProvider.notifier);
          if (_isPinned) {
            await actions.pin(entry.id);
          } else {
            await actions.unpin(entry.id);
          }
          if (!mounted) return;
        }
        Navigator.of(context).pop(
          value == PlaceMoveOutcome.moved
              ? PlaceEditorResult.moved
              : PlaceEditorResult.movedCopyRemains,
        );
      case Err<PlaceMoveOutcome, AppFailure>(:final error):
        _fail(error, fallback);
    }
  }

  Future<SharedGroup?> _chooseGroup(List<SharedGroup> groups) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    return showAppSheet<SharedGroup>(
      context,
      builder: (sheetContext) => SheetContainer(
        semanticTitle: l10n.placeEditorMoveTitle,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Semantics(
              header: true,
              child: Text(
                l10n.placeEditorMoveTitle,
                style: AppTextStyles.sheetTitle(palette),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final group in groups)
              SettingRow(
                icon: AppIcons.users,
                badgeColor: palette.badgeIndigo,
                title: group.name,
                card: false,
                onTap: () => Navigator.of(sheetContext).pop(group),
              ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              kind: AppButtonKind.text,
              expand: true,
              label: l10n.commonCancel,
              onPressed: () => Navigator.of(sheetContext).pop(),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------

  String? _saveHint(AppLocalizations l10n) {
    if (!_hasName && !_hasAddress) return l10n.placeEditorSaveHintBoth;
    if (!_hasName) return l10n.placeEditorSaveHintName;
    if (!_hasAddress) return l10n.placeEditorSaveHintAddress;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final entry = _entry;
    final readOnly = _readOnly;
    final fieldsLocked = readOnly || _busy;
    final canMove =
        !readOnly &&
        entry is PrivatePlaceEntry &&
        ref.watch(
          groupsNotifierProvider.select(
            (s) => s.groups.any((g) => g.role.canEdit),
          ),
        );
    final showSuggestions =
        !readOnly && _addressFocused && _suggestions.isNotEmpty;
    final stackActions =
        MediaQuery.textScalerOf(context).scale(1) >= _stackActionsScale;
    final valid = _hasName && _hasAddress;

    final title = readOnly
        ? l10n.placeEditorReadOnlyTitle
        : entry == null
        ? l10n.placeEditorTitleAdd
        : l10n.placeEditorTitleEdit;

    final cancel = AppButton(
      kind: readOnly ? AppButtonKind.secondary : AppButtonKind.text,
      expand: true,
      label: readOnly ? l10n.commonClose : l10n.commonCancel,
      onPressed: _busy ? null : _onClose,
    );
    final save = readOnly
        ? null
        : AppButton(
            expand: true,
            label: l10n.commonSave,
            loading: _saving,
            onPressed: valid && !_busy ? _save : null,
            disabledHint: _saveHint(l10n),
          );

    final Widget actions;
    if (save == null) {
      actions = cancel;
    } else if (stackActions) {
      actions = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          save,
          const SizedBox(height: AppSpacing.md),
          cancel,
        ],
      );
    } else {
      actions = Row(
        children: <Widget>[
          Expanded(child: cancel),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: save),
        ],
      );
    }

    return PopScope(
      canPop: !_dirty && !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onClose();
      },
      child: _SwipeDownToClose(
        onSwipe: _onClose,
        child: SheetContainer(
          semanticTitle: title,
          onDismiss: _onClose,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Semantics(
                header: true,
                child: Text(title, style: AppTextStyles.sheetTitle(palette)),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppField(
                label: l10n.placeEditorNameLabel,
                required: !readOnly,
                maxLength: kMaxPlaceNameLength,
                controller: _name,
                readOnly: fieldsLocked,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: AppSpacing.lg),
              AppField(
                label: l10n.placeEditorAddressLabel,
                hint: l10n.placeEditorAddressHint,
                required: !readOnly,
                maxLength: kMaxPlaceAddressLength,
                controller: _address,
                focusNode: _addressFocus,
                readOnly: fieldsLocked,
                onChanged: _onAddressChanged,
              ),
              if (showSuggestions) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                _SuggestionsList(
                  label: l10n.placeEditorSuggestionsLabel,
                  suggestions: _suggestions,
                  onPick: _pick,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.placeEditorGoogleAttribution,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: AppFontSize.caption,
                    color: palette.mutedForeground,
                  ),
                ),
              ],
              if (!readOnly && _suggestionsFailed) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.placeEditorSuggestionsFailed,
                  style: TextStyle(
                    fontSize: AppFontSize.subhead,
                    color: palette.mutedForeground,
                  ),
                ),
              ],
              if (_isPrivate) ...<Widget>[
                const SizedBox(height: AppSpacing.lg),
                Semantics(
                  hint: l10n.placeEditorPhraseSemanticsHint,
                  child: AppField(
                    label: l10n.placeEditorPhraseLabel,
                    hint: l10n.placeEditorPhraseHint,
                    controller: _phrase,
                    readOnly: fieldsLocked,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                ExcludeSemantics(
                  child: Text(
                    l10n.placeEditorIconLabel,
                    style: TextStyle(
                      fontSize: AppFontSize.subhead,
                      fontWeight: FontWeight.w600,
                      color: palette.foreground,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                IconPickerGrid(
                  groupLabel: l10n.placeEditorIconLabel,
                  selectedKey: _icon,
                  clearHint: l10n.placeEditorIconClearHint,
                  onChanged: fieldsLocked ? (_) {} : _onIconChanged,
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              _RowCard(
                child: SettingsToggleRow(
                  icon: AppIcons.pin,
                  badgeColor: palette.badgeBlue,
                  title: l10n.placeEditorPinTitle,
                  subtitle: l10n.placeEditorPinSubtitle,
                  value: _isPinned,
                  onChanged: readOnly
                      ? (_pinning ? null : _setPinNow)
                      : (_busy ? null : (v) => setState(() => _isPinned = v)),
                ),
              ),
              if (canMove) ...<Widget>[
                const SizedBox(height: AppSpacing.lg),
                _RowCard(
                  child: SettingRow(
                    icon: AppIcons.users,
                    badgeColor: palette.badgeIndigo,
                    title: l10n.placeEditorMoveAction,
                    card: false,
                    onTap: _busy || !valid ? null : _move,
                  ),
                ),
              ],
              if (_error != null) ...<Widget>[
                const SizedBox(height: AppSpacing.lg),
                _InlineMessage(message: _error!),
              ],
              const SizedBox(height: AppSpacing.xxl),
              actions,
              if (!readOnly && entry != null) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                _DeleteTextButton(
                  label: l10n.placeEditorDeleteAction,
                  onPressed: _busy ? null : _delete,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Calls [onSwipe] on a downward swipe over the sheet (V-PL-16, A11Y-PL-12):
/// a drag past [_distance] or a downward fling. Works whether or not the
/// sheet content scrolls: a drag the scroll view does not claim is caught by
/// the gesture detector; when it scrolls, an overscroll past the top of a drag
/// that started at the top counts.
class _SwipeDownToClose extends StatefulWidget {
  const _SwipeDownToClose({required this.onSwipe, required this.child});

  final VoidCallback onSwipe;
  final Widget child;

  /// Downward drag distance that closes the sheet. No token covers it; about a
  /// fifth of a phone sheet, like the platform sheet's close threshold.
  static const double _distance = 64;

  /// Downward fling velocity (px/s) that closes the sheet regardless of
  /// distance; matches Flutter's bottom-sheet fling velocity.
  static const double _flingVelocity = 700;

  @override
  State<_SwipeDownToClose> createState() => _SwipeDownToCloseState();
}

class _SwipeDownToCloseState extends State<_SwipeDownToClose> {
  double _dragged = 0;

  /// The current scroll drag started with the content at its top.
  bool _scrollStartedAtTop = false;

  void _end(double velocity, {bool flingAllowed = true}) {
    final close =
        _dragged >= _SwipeDownToClose._distance ||
        (flingAllowed && velocity >= _SwipeDownToClose._flingVelocity);
    _dragged = 0;
    if (close) widget.onSwipe();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0) return false;
    if (n is ScrollStartNotification) {
      _dragged = 0;
      _scrollStartedAtTop =
          n.dragDetails != null &&
          n.metrics.pixels <= n.metrics.minScrollExtent;
    } else if (n is OverscrollNotification) {
      // Clamping physics: pulling down at the top reports overscroll.
      if (_scrollStartedAtTop && n.dragDetails != null && n.overscroll < 0) {
        _dragged -= n.overscroll;
      }
    } else if (n is ScrollUpdateNotification) {
      // Bouncing physics: pulling down at the top scrolls past the minimum.
      if (_scrollStartedAtTop &&
          n.dragDetails != null &&
          n.metrics.pixels < n.metrics.minScrollExtent) {
        _dragged -= n.scrollDelta ?? 0;
      }
    } else if (n is ScrollEndNotification) {
      if (_scrollStartedAtTop) {
        // A fling counts only when the content ended at its top or the drag
        // pulled past it; a flick back up mid-scroll must not close.
        _end(
          n.dragDetails?.primaryVelocity ?? 0,
          flingAllowed:
              n.metrics.pixels <= n.metrics.minScrollExtent || _dragged > 0,
        );
      }
      _scrollStartedAtTop = false;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragStart: (_) => _dragged = 0,
      onVerticalDragUpdate: (d) => _dragged += d.primaryDelta ?? 0,
      onVerticalDragEnd: (d) => _end(d.primaryVelocity ?? 0),
      onVerticalDragCancel: () => _dragged = 0,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: widget.child,
      ),
    );
  }
}

/// Bordered surface around a settings row.
class _RowCard extends StatelessWidget {
  const _RowCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: palette.borderStrong,
          width: AppStroke.hairline,
        ),
      ),
      child: child,
    );
  }
}

/// The address suggestions as a labelled group (A11Y-PL-7).
class _SuggestionsList extends StatelessWidget {
  const _SuggestionsList({
    required this.label,
    required this.suggestions,
    required this.onPick,
  });

  final String label;
  final List<AddressSuggestion> suggestions;
  final ValueChanged<AddressSuggestion> onPick;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: label,
      child: _RowCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (var i = 0; i < suggestions.length; i++) ...<Widget>[
              if (i > 0)
                Divider(
                  height: AppStroke.hairline,
                  thickness: AppStroke.hairline,
                  color: palette.border,
                ),
              SuggestionRow(
                main: suggestions[i].primaryText,
                secondary: _nonEmpty(suggestions[i].secondaryText),
                onTap: () => onPick(suggestions[i]),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String? _nonEmpty(String? text) =>
      text == null || text.isEmpty ? null : text;
}

/// Inline failure message above the actions; announced by the caller.
class _InlineMessage extends StatelessWidget {
  const _InlineMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ExcludeSemantics(
          child: Icon(
            AppIcons.error.fill,
            size: AppSizes.iconSm,
            color: palette.error,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            message,
            style: TextStyle(
              fontSize: AppFontSize.subhead,
              color: palette.error,
            ),
          ),
        ),
      ],
    );
  }
}

/// Red "Delete place" text button (V-PL-17); 48 dp high.
class _DeleteTextButton extends StatelessWidget {
  const _DeleteTextButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      onTap: onPressed,
      child: ExcludeSemantics(
        child: Opacity(
          opacity: enabled ? 1 : AppOpacity.disabled,
          child: AppPressable(
            onPressed: onPressed,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.minTapTarget,
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.buttonLabel.copyWith(
                      color: palette.error,
                    ),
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

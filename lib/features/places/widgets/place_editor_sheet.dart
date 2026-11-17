import 'dart:async';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/places/address_search.dart';
import 'package:navigatemyday/data/places/models/address_models.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/places/place_validation.dart';
import 'package:navigatemyday/data/places/places_providers.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/places/providers/places_notifier.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_icons.dart';

/// How the editor closed, when it did not just cancel (P-R24, P-R25, P-R38).
enum PlaceEditorResult {
  saved,
  deleted,
  moved,

  /// Moved to the group, but the private copy could not be deleted; the page
  /// tells the user (`placesMovedCopyRemains`).
  movedCopyRemains,
}

/// Asks the user to confirm deleting [entry]; true when they chose Delete
/// (P-R25, Q8). Shared by the row menu and the editor.
Future<bool> confirmPlaceDelete(BuildContext context, PlaceEntry entry) async {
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
  return confirmed == true;
}

/// Modal bottom sheet (S7) for adding, editing, moving and deleting a place
/// (P-R18..P-R26, P-R27..P-R34, P-R36..P-R40).
///
/// [entry] is null to add a private place. A shared place whose role cannot
/// edit opens read-only (P-R36, Q11).
class PlaceEditorSheet extends ConsumerStatefulWidget {
  const PlaceEditorSheet({super.key, this.entry});

  final PlaceEntry? entry;

  /// Shows the editor. Completes with how it closed, or null when cancelled.
  static Future<PlaceEditorResult?> show(
    BuildContext context, {
    PlaceEntry? entry,
  }) {
    return showModalBottomSheet<PlaceEditorResult>(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.background,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (_) => PlaceEditorSheet(entry: entry),
    );
  }

  @override
  ConsumerState<PlaceEditorSheet> createState() => _PlaceEditorSheetState();
}

class _PlaceEditorSheetState extends ConsumerState<PlaceEditorSheet> {
  static const double _maxHeightFactor = 0.88;
  static const double _handleWidth = 36;
  static const double _handleHeight = 4;
  static const double _labelWidth = 90;

  /// Above this text scale the field labels stack above their fields.
  static const double _stackLabelsScale = 1.3;
  static const double _smallIconSize = 14;
  static const double _iconSize = 18;

  static const Duration _debounceDelay = Duration(milliseconds: 300);
  static const Duration _blurHideDelay = Duration(milliseconds: 150);
  static const int _maxSuggestions = 4;

  late final TextEditingController _name;
  late final TextEditingController _address;
  late final TextEditingController _phrase;
  final FocusNode _addressFocus = FocusNode();
  late final AddressSearch _search;

  late bool _isPinned;
  bool _nameError = false;
  bool _addressError = false;
  String? _error;

  /// A save, move or delete is running.
  bool _busy = false;
  bool _saving = false;

  // Coordinates of the picked suggestion; dropped when the text is edited.
  double? _lat;
  double? _lng;
  String? _googlePlaceId;

  // Autocomplete (P-R27..P-R33).
  late String _sessionToken;
  Timer? _debounce;
  Timer? _blurTimer;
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

  @override
  void initState() {
    super.initState();
    final entry = _entry;
    _name = TextEditingController(text: entry?.name ?? '');
    _address = TextEditingController(text: entry?.address ?? '');
    _phrase = TextEditingController(text: entry?.siriPhrase ?? '');
    _isPinned = entry?.isPinned ?? false;
    if (entry is PrivatePlaceEntry) {
      _lat = entry.place.lat;
      _lng = entry.place.lng;
      _googlePlaceId = entry.place.googlePlaceId;
    }
    _search = ref.read(addressSearchProvider);
    _sessionToken = _search.newSessionToken();
    _addressFocus.addListener(_onAddressFocusChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _blurTimer?.cancel();
    _suggestCancel?.cancel();
    _detailsCancel?.cancel();
    _addressFocus.removeListener(_onAddressFocusChanged);
    _addressFocus.dispose();
    _name.dispose();
    _address.dispose();
    _phrase.dispose();
    super.dispose();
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
    _suggestCancel?.cancel();
    _detailsCancel?.cancel();
    final query = text.trim();
    setState(() {
      // The coordinates no longer describe the text (P-R32).
      _lat = null;
      _lng = null;
      _googlePlaceId = null;
      if (query.isNotEmpty) _addressError = false;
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

  Future<void> _runSuggest(String query, int epoch) async {
    final cancel = _suggestCancel = CancelToken();
    final result = await _search.suggest(
      query,
      sessionToken: _sessionToken,
      languageCode: Localizations.localeOf(context).languageCode,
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
      case Err<List<AddressSuggestion>, AppFailure>():
        setState(() {
          _suggestions = const <AddressSuggestion>[];
          _suggestionsFailed = true;
        });
    }
  }

  Future<void> _pick(AddressSuggestion suggestion) async {
    final token = _sessionToken;
    // The pick ends the session; the next suggestions start a new one (P-R31).
    _sessionToken = _search.newSessionToken();
    _debounce?.cancel();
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
      _addressError = false;
      _suggestions = const <AddressSuggestion>[];
      _suggestionsFailed = false;
    });
    _addressFocus.unfocus();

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
  // Save, move, delete
  // ---------------------------------------------------------------------

  /// Shows the required-field errors; true when both fields have text.
  bool _validate() {
    final nameBad = _name.text.trim().isEmpty;
    final addressBad = _address.text.trim().isEmpty;
    setState(() {
      _nameError = nameBad;
      _addressError = addressBad;
    });
    return !nameBad && !addressBad;
  }

  void _fail(AppFailure failure, String fallback) {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = false;
      _saving = false;
      if (failure is BadRequestFailure &&
          failure.serverCode == kPlaceNameInvalid) {
        _nameError = true;
      } else if (failure is BadRequestFailure &&
          failure.serverCode == kPlaceAddressInvalid) {
        _addressError = true;
      } else {
        _error = failure is ForbiddenFailure ? l10n.placesForbidden : fallback;
      }
    });
  }

  /// Saves [place], then pins or unpins it when the toggle changed (pins are
  /// not part of `update`).
  Future<Result<void, AppFailure>> _updatePrivate(
    PlacesActions actions,
    SavedPlace place, {
    required bool wasPinned,
  }) async {
    final saved = await actions.update(place);
    if (saved case Err<SavedPlace, AppFailure>(:final error)) {
      return Err<void, AppFailure>(error);
    }
    if (_isPinned == wasPinned) return const Ok<void, AppFailure>(null);
    return _isPinned
        ? (await actions.pin(place.id)).map<void>((_) {})
        : actions.unpin(place.id);
  }

  Future<void> _save() async {
    if (_busy || _readOnly || !_validate()) return;
    final entry = _entry;
    final fallback = AppLocalizations.of(context).placesSaveFailed;
    final name = _name.text;
    final address = _address.text;
    final phrase = _phrase.text.trim();
    setState(() {
      _busy = true;
      _saving = true;
      _error = null;
    });

    final actions = ref.read(placesActionsProvider.notifier);
    final Result<void, AppFailure> result = switch (entry) {
      null => (await actions.create(
        name: name,
        address: address,
        lat: _lat,
        lng: _lng,
        googlePlaceId: _googlePlaceId,
        pin: _isPinned,
        siriPhrase: phrase.isEmpty ? null : phrase,
      )).map<void>((_) {}),
      PrivatePlaceEntry(:final place) => await _updatePrivate(
        actions,
        place.copyWith(
          name: name,
          address: address,
          lat: _lat,
          lng: _lng,
          googlePlaceId: _googlePlaceId,
          siriPhrase: phrase.isEmpty ? null : phrase,
        ),
        wasPinned: place.isPinned,
      ),
      SharedPlaceEntry() => await actions.updateShared(
        entry,
        name: name,
        address: address,
      ),
    };
    if (!mounted) return;
    switch (result) {
      case Ok<void, AppFailure>():
        Navigator.of(context).pop(PlaceEditorResult.saved);
      case Err<void, AppFailure>(:final error):
        _fail(error, fallback);
    }
  }

  Future<void> _delete() async {
    final entry = _entry;
    if (_busy || _readOnly || entry == null) return;
    final fallback = AppLocalizations.of(context).placesDeleteFailed;
    final confirmed = await confirmPlaceDelete(context, entry);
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
    if (_busy || entry is! PrivatePlaceEntry || !_validate()) return;
    final groups = ref
        .read(groupsNotifierProvider)
        .groups
        .where((g) => g.role.canEdit)
        .toList();
    if (groups.isEmpty) return;
    final fallback = AppLocalizations.of(context).placesMoveFailed;

    final group = await _chooseGroup(groups);
    if (group == null || !mounted) return;
    final confirmed = await _confirmMove(group.name);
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
    final textTheme = Theme.of(context).textTheme;
    return showModalBottomSheet<SharedGroup>(
      useRootNavigator: true,
      context: context,
      backgroundColor: palette.surface,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.xxxl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        l10n.placeEditorMoveTitle,
                        style: textTheme.titleLarge?.copyWith(
                          color: palette.foreground,
                        ),
                      ),
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, AppSizes.minTapTarget),
                      foregroundColor: palette.mutedForeground,
                    ),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: Text(l10n.commonCancel),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: <Widget>[
                    for (final group in groups)
                      _GroupRow(
                        name: group.name,
                        onTap: () => Navigator.of(sheetContext).pop(group),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool> _confirmMove(String groupName) async {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: palette.surface,
        title: Text(
          l10n.placeEditorMoveTitle,
          style: textTheme.titleLarge?.copyWith(color: palette.foreground),
        ),
        content: Text(
          l10n.placeEditorMoveConfirmBody(groupName),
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
              foregroundColor: palette.primary,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.commonMove),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  // ---------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final entry = _entry;
    final readOnly = _readOnly;
    final canMove =
        entry is PrivatePlaceEntry &&
        ref.watch(
          groupsNotifierProvider.select(
            (s) => s.groups.any((g) => g.role.canEdit),
          ),
        );
    final showSuggestions =
        !readOnly && _addressFocused && _suggestions.isNotEmpty;

    final title = readOnly
        ? l10n.placeEditorReadOnlyTitle
        : entry == null
        ? l10n.placeEditorTitleAdd
        : l10n.placeEditorTitleEdit;

    return PopScope(
      canPop: !_busy,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * _maxHeightFactor,
        ),
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: _handleWidth,
                  height: _handleHeight,
                  margin: const EdgeInsetsDirectional.only(
                    top: AppSpacing.sm,
                    bottom: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: palette.border,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  child: Row(
                    children: <Widget>[
                      _HeaderButton(
                        label: readOnly ? l10n.commonClose : l10n.commonCancel,
                        color: palette.mutedForeground,
                        onPressed: _busy
                            ? null
                            : () => Navigator.of(context).pop(),
                      ),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            title,
                            textAlign: TextAlign.center,
                            style: textTheme.titleLarge?.copyWith(
                              color: palette.foreground,
                            ),
                          ),
                        ),
                      ),
                      if (readOnly)
                        const SizedBox(width: AppSizes.minTapTarget)
                      else if (_saving)
                        const SizedBox.square(
                          dimension: AppSizes.minTapTarget,
                          child: Center(child: CupertinoActivityIndicator()),
                        )
                      else
                        _HeaderButton(
                          label: l10n.commonSave,
                          color: palette.primary,
                          onPressed: _busy ? null : _save,
                        ),
                    ],
                  ),
                ),
                Divider(
                  height: AppStroke.hairline,
                  thickness: AppStroke.hairline,
                  color: palette.border,
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.xxxl,
                    ),
                    children: <Widget>[
                      _Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            _LabeledField(
                              label: l10n.placeEditorNameLabel,
                              labelWidth: _labelWidth,
                              stackAbove: _stackLabelsScale,
                              field: _textField(
                                controller: _name,
                                hint: l10n.placeEditorNameHint,
                                maxLength: kMaxPlaceNameLength,
                                onChanged: (value) {
                                  if (_nameError && value.trim().isNotEmpty) {
                                    setState(() => _nameError = false);
                                  }
                                },
                              ),
                            ),
                            if (_nameError)
                              _FieldError(
                                message: l10n.placeEditorNameRequired,
                              ),
                            Divider(
                              height: AppStroke.hairline,
                              thickness: AppStroke.hairline,
                              color: palette.border,
                            ),
                            _LabeledField(
                              label: l10n.placeEditorAddressLabel,
                              labelWidth: _labelWidth,
                              stackAbove: _stackLabelsScale,
                              field: _textField(
                                controller: _address,
                                focusNode: _addressFocus,
                                hint: l10n.placeEditorAddressHint,
                                maxLength: kMaxPlaceAddressLength,
                                onChanged: _onAddressChanged,
                              ),
                            ),
                            if (_addressError)
                              _FieldError(
                                message: l10n.placeEditorAddressRequired,
                              ),
                          ],
                        ),
                      ),
                      if (showSuggestions) ...<Widget>[
                        const SizedBox(height: AppSpacing.sm),
                        _SuggestionsCard(
                          suggestions: _suggestions,
                          attribution: l10n.placeEditorGoogleAttribution,
                          onPick: _pick,
                        ),
                      ],
                      if (!readOnly && _suggestionsFailed) ...<Widget>[
                        const SizedBox(height: AppSpacing.sm),
                        Semantics(
                          liveRegion: true,
                          child: Padding(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: AppSpacing.xs,
                            ),
                            child: Text(
                              l10n.placeEditorSuggestionsFailed,
                              style: textTheme.bodySmall?.copyWith(
                                color: palette.mutedForeground,
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (_isPrivate) ...<Widget>[
                        const SizedBox(height: AppSpacing.lg),
                        _Card(
                          child: Padding(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: AppSpacing.lg,
                              vertical: AppSpacing.xs,
                            ),
                            child: MergeSemantics(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: AppSizes.minTapTarget,
                                ),
                                child: Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Text(
                                        l10n.placeEditorPinTitle,
                                        style: textTheme.titleSmall?.copyWith(
                                          color: palette.foreground,
                                        ),
                                      ),
                                    ),
                                    CupertinoSwitch(
                                      value: _isPinned,
                                      activeTrackColor: palette.primaryFill,
                                      onChanged: _busy
                                          ? null
                                          : (value) => setState(
                                              () => _isPinned = value,
                                            ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        _Card(
                          child: Padding(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: AppSpacing.lg,
                              vertical: AppSpacing.xs,
                            ),
                            child: Row(
                              children: <Widget>[
                                ExcludeSemantics(
                                  child: Icon(
                                    AppIcons.microphone.regular,
                                    size: _iconSize,
                                    color: palette.mutedForeground,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: _textField(
                                    controller: _phrase,
                                    hint: l10n.placeEditorPhraseHint,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      if (_error != null) ...<Widget>[
                        const SizedBox(height: AppSpacing.lg),
                        _FieldError(message: _error!),
                      ],
                      if (!readOnly && canMove) ...<Widget>[
                        const SizedBox(height: AppSpacing.xxl),
                        _ActionButton(
                          label: l10n.placeEditorMoveAction,
                          color: palette.primary,
                          onPressed: _busy ? null : _move,
                        ),
                      ],
                      if (!readOnly && entry != null) ...<Widget>[
                        const SizedBox(height: AppSpacing.md),
                        _ActionButton(
                          label: l10n.placeEditorDeleteAction,
                          color: palette.error,
                          onPressed: _busy ? null : _delete,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String hint,
    FocusNode? focusNode,
    int? maxLength,
    ValueChanged<String>? onChanged,
  }) {
    final palette = context.palette;
    final style = Theme.of(context).textTheme.titleSmall
        ?.copyWith(fontWeight: FontWeight.w400);
    return TextField(
      controller: controller,
      focusNode: focusNode,
      readOnly: _readOnly,
      onChanged: onChanged,
      inputFormatters: maxLength == null
          ? null
          : <TextInputFormatter>[LengthLimitingTextInputFormatter(maxLength)],
      style: style?.copyWith(color: palette.foreground),
      cursorColor: palette.primary,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: style?.copyWith(color: palette.mutedForeground),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        isDense: true,
        contentPadding: const EdgeInsetsDirectional.symmetric(
          vertical: AppSpacing.md,
        ),
      ),
    );
  }
}

/// Cancel / Close / Save in the sheet header; at least 48 dp.
class _HeaderButton extends StatelessWidget {
  const _HeaderButton({
    required this.label,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      style: TextButton.styleFrom(
        minimumSize: const Size(AppSizes.minTapTarget, AppSizes.minTapTarget),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacing.md,
        ),
        foregroundColor: color,
      ),
      onPressed: onPressed,
      child: Text(label, style: Theme.of(context).textTheme.labelLarge),
    );
  }
}

/// Bordered surface that groups form rows.
class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: palette.border, width: AppStroke.hairline),
      ),
      child: child,
    );
  }
}

/// A label next to its field; the label moves above the field at large text
/// scales so it is never truncated.
class _LabeledField extends StatelessWidget {
  const _LabeledField({
    required this.label,
    required this.labelWidth,
    required this.stackAbove,
    required this.field,
  });

  final String label;
  final double labelWidth;
  final double stackAbove;
  final Widget field;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final stacked = MediaQuery.textScalerOf(context).scale(1) > stackAbove;
    final labelText = Text(
      label,
      style: Theme.of(context).textTheme.titleSmall
          ?.copyWith(color: palette.foreground),
    );
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xs,
        ),
        child: stacked
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      top: AppSpacing.sm,
                    ),
                    child: labelText,
                  ),
                  field,
                ],
              )
            : Row(
                children: <Widget>[
                  SizedBox(width: labelWidth, child: labelText),
                  Expanded(child: field),
                ],
              ),
      ),
    );
  }
}

/// Error icon and message; announced when it appears.
class _FieldError extends StatelessWidget {
  const _FieldError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.sm,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsetsDirectional.only(top: AppSpacing.xxs),
              child: ExcludeSemantics(
                child: Icon(
                  AppIcons.error.fill,
                  size: _PlaceEditorSheetState._smallIconSize,
                  color: palette.error,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: palette.error,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The address suggestions with Google's attribution under them (P-R27,
/// P-R29).
class _SuggestionsCard extends StatelessWidget {
  const _SuggestionsCard({
    required this.suggestions,
    required this.attribution,
    required this.onPick,
  });

  final List<AddressSuggestion> suggestions;
  final String attribution;
  final ValueChanged<AddressSuggestion> onPick;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    return _Card(
      child: Material(
        type: MaterialType.transparency,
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
              _SuggestionTile(
                suggestion: suggestions[i],
                onTap: () => onPick(suggestions[i]),
              ),
            ],
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.lg,
                AppSpacing.xs,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Text(
                attribution,
                textAlign: TextAlign.end,
                style: textTheme.labelSmall?.copyWith(
                  color: palette.mutedForeground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SuggestionTile extends StatelessWidget {
  const _SuggestionTile({required this.suggestion, required this.onTap});

  final AddressSuggestion suggestion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final secondary = suggestion.secondaryText;
    return Semantics(
      button: true,
      label: suggestion.fullText,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  AppIcons.navigation.regular,
                  size: 16,
                  color: palette.primary,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        suggestion.primaryText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          color: palette.foreground,
                        ),
                      ),
                      if (secondary != null && secondary.isNotEmpty)
                        Text(
                          secondary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: palette.mutedForeground,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A full-width bordered button (Move, Delete); at least 48 dp tall.
class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      excludeSemantics: true,
      label: label,
      onTap: onPressed,
      child: Material(
        color: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: palette.border, width: AppStroke.hairline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
            child: Center(
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: enabled ? color : palette.mutedForeground,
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

/// One group in the move chooser (P-R38): people icon, name, chevron.
class _GroupRow extends StatelessWidget {
  const _GroupRow({required this.name, required this.onTap});

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      label: name,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
          child: Row(
            children: <Widget>[
              Icon(
                AppIcons.users.regular,
                size: _PlaceEditorSheetState._iconSize,
                color: palette.primary,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: palette.foreground),
                ),
              ),
              Icon(
                AppIcons.chevronForward.regular,
                size: _PlaceEditorSheetState._smallIconSize,
                color: palette.mutedForeground,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

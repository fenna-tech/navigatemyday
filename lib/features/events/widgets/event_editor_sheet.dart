import 'dart:async';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/app/toast_controller_provider.dart';
import 'package:navigatemyday/data/geocoding/geo_point.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/location/location_service_provider.dart';
import 'package:navigatemyday/data/location/search_origin.dart';
import 'package:navigatemyday/data/places/address_search.dart';
import 'package:navigatemyday/data/places/models/address_models.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/places/places_providers.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/events/widgets/event_confirm_sheets.dart';
import 'package:navigatemyday/features/events/widgets/event_date_time_pickers.dart';
import 'package:navigatemyday/features/places/providers/places_providers.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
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
import 'package:navigatemyday/ui/app_radio_group.dart';
import 'package:navigatemyday/ui/app_radio_row.dart';
import 'package:navigatemyday/ui/app_segmented.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';
import 'package:navigatemyday/ui/color_dot.dart';
import 'package:navigatemyday/ui/sheet_container.dart';
import 'package:navigatemyday/ui/suggestion_row.dart';

/// Event colors are provider and group data (ARGB ints stored on the event),
/// not theme tokens.
const int _kFallbackEventColor = 0xFF2563EB;
const int _kGroupEventColor = 0xFF0D9488;

/// Opens the event editor (V-EV-11..18): a new event, or [existingEvent]
/// edited.
///
/// The built-in drag is disabled: it pops the route without a PopScope check,
/// so a dirty editor could be lost (V-EV-18). The sheet handles swipe-down
/// itself, and it, the scrim, back and Escape all go through the dirty guard.
Future<void> showEventEditor(
  BuildContext context, {
  CalendarEvent? existingEvent,
}) async {
  final opener = FocusManager.instance.primaryFocus;
  final scrim = context.palette.scrim.withValues(alpha: AppOpacity.scrim);
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  try {
    await showModalBottomSheet<void>(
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
      builder: (_) => EventEditorSheet(existingEvent: existingEvent),
    );
  } finally {
    if (opener != null && opener.canRequestFocus && opener.context != null) {
      opener.requestFocus();
    }
  }
}

/// v2 event editor sheet (V-EV-11..18, V-EV-23, V-EV-24, A11Y-EV-7..11) for
/// creating a calendar event or editing [existingEvent].
///
/// Reads [eventsProvider] and the settings without watching them: the sheet
/// rebuilds only on its own state changes.
class EventEditorSheet extends ConsumerStatefulWidget {
  const EventEditorSheet({super.key, this.existingEvent});

  final CalendarEvent? existingEvent;

  @override
  ConsumerState<EventEditorSheet> createState() => _EventEditorSheetState();
}

typedef _Destination = ({String id, String name, bool isGroup});

class _EventEditorSheetState extends ConsumerState<EventEditorSheet> {
  /// At this text scale and above the title moves under the header buttons
  /// and the date chips stack (V-EV-23, V-EV-14).
  static const double _stackScale = 1.3;

  static const Duration _debounceDelay = Duration(milliseconds: 300);
  static const Duration _blurHideDelay = Duration(milliseconds: 150);

  /// Delay after the suggestions settle before the count is announced
  /// (A11Y-PL-7).
  static const Duration _countAnnounceDelay = Duration(milliseconds: 500);
  static const int _maxSuggestions = 4;

  /// Years offered before and after the shown date by the date pickers.
  static const int _yearSpan = 10;

  /// Default length of a new event, and the R31/R32 fix-up length.
  static const Duration _defaultLength = Duration(minutes: 45);

  Events get _events => ref.read(eventsProvider.notifier);

  AppSettings get _settings => ref.read(settingsNotifierProvider);

  /// The destinations the editor offers. A new event: the list's writable
  /// calendars and the group (R33). An existing event keeps its calendar (or
  /// group): events never move between calendars, so only its own
  /// destination is offered.
  List<_Destination> get _destinations {
    final event = widget.existingEvent;
    if (event == null) return _events.writableDestinations;
    return [
      (
        id: event.calendarId,
        name: event.calendarName,
        isGroup: event.groupName != null,
      ),
    ];
  }

  bool _saving = false;
  bool _discardOpen = false;

  /// Why the last save failed, shown in the sheet (a SnackBar would sit
  /// behind the modal sheet).
  String? _saveError;

  late final TextEditingController _title;
  late final TextEditingController _location;
  late final TextEditingController _calendarName;
  final FocusNode _locationFocus = FocusNode();
  final FocusNode _startDateFocus = FocusNode();
  final FocusNode _startTimeFocus = FocusNode();
  final FocusNode _endDateFocus = FocusNode();
  final FocusNode _endTimeFocus = FocusNode();
  final FocusNode _calendarFocus = FocusNode();

  late DateTime _startsAt;
  late DateTime _endsAt;
  late String _selectedDestinationId;
  TravelMode? _travelModeOverride;

  // Opening values, for the dirty guard (V-EV-18).
  late final DateTime _initialStart;
  late final DateTime _initialEnd;
  late final String _initialDestinationId;
  late final TravelMode? _initialOverride;

  // Location autocomplete (P-R52): same debounce, session token and cancel
  // handling as the Places editor (P-R31).
  late final AddressSearch _search;
  late String _sessionToken;
  Timer? _debounce;
  Timer? _blurTimer;
  Timer? _countTimer;
  CancelToken? _suggestCancel;
  int _epoch = 0;
  List<String> _remoteSuggestions = const <String>[];

  /// The provider suggestions behind [_remoteSuggestions], by lower-cased
  /// full text, so a pick can fetch the place's address (P-R60).
  Map<String, AddressSuggestion> _remoteByText =
      const <String, AddressSuggestion>{};
  CancelToken? _detailsCancel;
  bool _locationFocused = false;

  /// True after a pick, until the user types again: the picked address would
  /// otherwise match itself and keep the list open.
  bool _suggestionsHidden = false;

  @override
  void initState() {
    super.initState();
    final event = widget.existingEvent;
    _title = TextEditingController(text: event?.title ?? '')
      ..addListener(_onFormChanged);
    _location = TextEditingController(text: event?.location ?? '')
      ..addListener(_onFormChanged);
    _locationFocus.addListener(_onLocationFocusChanged);
    _search = ref.read(addressSearchProvider);
    unawaited(_loadSearchOrigin());
    _sessionToken = _search.newSessionToken();

    // Default start is the next whole hour (V-EV-3, R27).
    // Absolute arithmetic (not `DateTime(..., hour + 1)`), so a DST night
    // neither skips the repeated hour nor lands on a missing one.
    final baseTime = _events.now.toLocal();
    final defaultStart = baseTime
        .subtract(
          Duration(
            minutes: baseTime.minute,
            seconds: baseTime.second,
            milliseconds: baseTime.millisecond,
            microseconds: baseTime.microsecond,
          ),
        )
        .add(const Duration(hours: 1));
    final defaultEnd = defaultStart.add(_defaultLength);

    // Edited in local time (the picker works in local time); timed events
    // go back to UTC on save (R42). All-day events stay local calendar dates
    // (R16, D3).
    _startsAt = event?.startsAt.toLocal() ?? defaultStart;
    _endsAt = event?.endsAt.toLocal() ?? defaultEnd;
    _travelModeOverride = event?.travelModeOverride;

    final destinations = _destinations;
    final matching = event == null
        ? const <_Destination>[]
        : destinations.where((d) => d.id == event.calendarId).toList();
    if (matching.isNotEmpty) {
      _selectedDestinationId = matching.first.id;
    } else {
      _selectedDestinationId = destinations.isNotEmpty
          ? destinations.first.id
          : 'google_primary';
    }
    _calendarName = TextEditingController(text: event?.calendarName ?? '');

    _initialStart = _startsAt;
    _initialEnd = _endsAt;
    _initialDestinationId = _selectedDestinationId;
    _initialOverride = _travelModeOverride;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _blurTimer?.cancel();
    _countTimer?.cancel();
    _suggestCancel?.cancel();
    _detailsCancel?.cancel();
    _locationFocus.removeListener(_onLocationFocusChanged);
    _locationFocus.dispose();
    _startDateFocus.dispose();
    _startTimeFocus.dispose();
    _endDateFocus.dispose();
    _endTimeFocus.dispose();
    _calendarFocus.dispose();
    _title.dispose();
    _location.dispose();
    _calendarName.dispose();
    super.dispose();
  }

  bool get _isNew => widget.existingEvent == null;

  /// Whether the edited event is all-day. Only existing events can be:
  /// there is no All-day toggle (V-EV-11, R17).
  bool get _isAllDay => widget.existingEvent?.isAllDay ?? false;

  bool get _hasTitle => _title.text.trim().isNotEmpty;

  /// Any field differs from the opening values (V-EV-18).
  bool get _dirty {
    final event = widget.existingEvent;
    return _title.text != (event?.title ?? '') ||
        _location.text != (event?.location ?? '') ||
        _startsAt != _initialStart ||
        _endsAt != _initialEnd ||
        _selectedDestinationId != _initialDestinationId ||
        _travelModeOverride != _initialOverride;
  }

  /// Save and the dirty guard depend on the text, so rebuild on every edit.
  void _onFormChanged() {
    if (mounted) setState(() {});
  }

  /// Local midnight of [date] moved by [days] calendar days (all-day dates;
  /// calendar arithmetic, so DST changes keep midnight alignment).
  static DateTime _plusDays(DateTime date, int days) =>
      DateTime(date.year, date.month, date.day + days);

  /// The last day an all-day event covers, shown by the end chip and
  /// picker (R17, inclusive): the stored exclusive end minus one day, never
  /// before the start day.
  DateTime get _allDayLastDay {
    final lastDay = _plusDays(_endsAt, -1);
    return lastDay.isBefore(_startsAt) ? _plusDays(_startsAt, 0) : lastDay;
  }

  /// Whole calendar days from [from] to [to] (negative when [to] is
  /// earlier), ignoring time of day and DST.
  static int _daysBetween(DateTime from, DateTime to) => DateTime.utc(
    to.year,
    to.month,
    to.day,
  ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

  // ---------------------------------------------------------------------
  // Closing (V-EV-18)
  // ---------------------------------------------------------------------

  void _onClose() => unawaited(_requestClose());

  /// Cancel, scrim, back, Escape and swipe-down: closes at once when clean,
  /// else asks to discard; "Keep editing" returns focus to where it was.
  Future<void> _requestClose() async {
    if (_saving || _discardOpen) return;
    if (!_dirty) {
      Navigator.of(context).pop();
      return;
    }
    final restore = FocusManager.instance.primaryFocus;
    _discardOpen = true;
    final discard = await showDiscardEventChangesSheet(context);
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
  // Location suggestions (V-EV-16)
  // ---------------------------------------------------------------------

  void _onLocationFocusChanged() {
    _blurTimer?.cancel();
    if (_locationFocus.hasFocus) {
      if (!_locationFocused) setState(() => _locationFocused = true);
    } else {
      // Keep the list a moment so a tap on a suggestion still registers.
      _blurTimer = Timer(_blurHideDelay, () {
        if (mounted) setState(() => _locationFocused = false);
      });
    }
  }

  /// Cancels pending and in-flight suggestions and clears the remote ones.
  void _resetSearch() {
    _epoch++;
    _debounce?.cancel();
    _countTimer?.cancel();
    _suggestCancel?.cancel();
    _detailsCancel?.cancel();
    _remoteSuggestions = const <String>[];
    _remoteByText = const <String, AddressSuggestion>{};
  }

  void _onLocationChanged(String text) {
    _resetSearch();
    setState(() => _suggestionsHidden = false);
    final query = text.trim();
    if (query.length < kMinAddressQueryLength) return;
    final epoch = _epoch;
    _scheduleCountAnnouncement(epoch);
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
    if (!mounted || epoch != _epoch || cancel.isCancelled) return;
    if (result case Ok<List<AddressSuggestion>, AppFailure>(:final value)) {
      setState(() {
        _remoteSuggestions = [for (final s in value) s.fullText];
        _remoteByText = {
          for (final s in value) s.fullText.trim().toLowerCase(): s,
        };
      });
      _scheduleCountAnnouncement(epoch);
    }
  }

  /// One polite "n suggestions" once the list has settled, not per
  /// keystroke (A11Y-PL-7).
  void _scheduleCountAnnouncement(int epoch) {
    _countTimer?.cancel();
    _countTimer = Timer(_countAnnounceDelay, () {
      if (!mounted || epoch != _epoch || !_locationFocused) return;
      final count = _suggestionsFor(_savedPlaces).length;
      if (count == 0 || _suggestionsHidden) return;
      A11yAnnouncer.announce(
        context,
        AppLocalizations.of(context).placeEditorSuggestionsCount(count),
      );
    });
  }

  /// Choosing a suggestion sets the location text at once, ends the
  /// autocomplete session and returns focus to the field. For a provider
  /// suggestion, Place Details then swaps in the full address (with the
  /// place's name in front for a business), unless the user has typed since
  /// (P-R60). Events keep no coordinates; a Details failure keeps the
  /// suggestion text and says nothing. A saved place's address is used as is.
  void _pickAddress(String address) {
    final suggestion = _remoteByText[address.trim().toLowerCase()];
    final token = _sessionToken;
    _resetSearch();
    _sessionToken = _search.newSessionToken();
    _setLocationText(address);
    setState(() => _suggestionsHidden = true);
    _locationFocus.requestFocus();
    if (suggestion != null) unawaited(_resolvePick(suggestion, token));
  }

  Future<void> _resolvePick(AddressSuggestion suggestion, String token) async {
    final epoch = _epoch;
    final cancel = _detailsCancel = CancelToken();
    final result = await _search.details(
      suggestion.placeId,
      sessionToken: token,
      languageCode: Localizations.localeOf(context).languageCode,
      cancelToken: cancel,
    );
    // Typed or picked again since: the answer no longer describes the text.
    if (!mounted || epoch != _epoch || cancel.isCancelled) return;
    if (result case Ok<AddressDetails, AppFailure>(:final value)) {
      final text = resolvedLocationText(suggestion, value);
      if (text.isNotEmpty && text != _location.text) _setLocationText(text);
    }
  }

  void _setLocationText(String text) {
    _location.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  List<PlaceEntry> get _savedPlaces => _savedPlacesForPicker(
    ref.read(placeEntriesProvider).value ?? const <PlaceEntry>[],
  );

  /// Saved places with a non-blank address: pinned first, then A-Z by name,
  /// then id (Q17).
  static List<PlaceEntry> _savedPlacesForPicker(List<PlaceEntry> entries) {
    final list = entries.where((e) => e.address.trim().isNotEmpty).toList();
    list.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      return byName != 0 ? byName : a.id.compareTo(b.id);
    });
    return list;
  }

  /// Saved-place addresses matching the query first, then provider
  /// suggestions, de-duplicated case-insensitively, at most 4 (P-R52, R41).
  List<String> _suggestionsFor(List<PlaceEntry> saved) {
    final query = _location.text.trim().toLowerCase();
    if (query.length < kMinAddressQueryLength) return const <String>[];
    final seen = <String>{};
    final result = <String>[];
    void add(String address) {
      final text = address.trim();
      if (text.isEmpty || !seen.add(text.toLowerCase())) return;
      result.add(text);
    }

    for (final entry in saved) {
      if (entry.address.toLowerCase().contains(query)) add(entry.address);
    }
    _remoteSuggestions.forEach(add);
    return result.take(_maxSuggestions).toList();
  }

  // ---------------------------------------------------------------------
  // Date and time (V-EV-13, V-EV-14)
  // ---------------------------------------------------------------------

  /// The start or end as the chips show it: for an all-day end, the last day
  /// covered (R17, inclusive).
  DateTime _shown({required bool isStart}) =>
      isStart ? _startsAt : (_isAllDay ? _allDayLastDay : _endsAt);

  void _restoreFocus(FocusNode node) {
    if (node.canRequestFocus && node.context != null) node.requestFocus();
  }

  /// Opens the native date picker. Done applies the day to the draft (R32
  /// coupling); Cancel or dismissing keeps the old value. The event itself
  /// changes only on Save (D6).
  Future<void> _pickDate({required bool isStart}) async {
    final shown = _shown(isStart: isStart);
    // An all-day end cannot go before the start day (R17).
    final first = _isAllDay && !isStart
        ? _plusDays(_startsAt, 0)
        : DateTime(shown.year - _yearSpan);
    final last = DateTime(shown.year + _yearSpan, 12, 31);
    final picked = await pickEventDate(
      context,
      initial: shown,
      first: first,
      last: last,
    );
    if (!mounted) return;
    _restoreFocus(isStart ? _startDateFocus : _endDateFocus);
    if (picked == null) return;
    setState(
      () => _applyPick(
        DateTime(
          picked.year,
          picked.month,
          picked.day,
          shown.hour,
          shown.minute,
        ),
        isStart: isStart,
      ),
    );
  }

  Future<void> _pickTime({required bool isStart}) async {
    final shown = _shown(isStart: isStart);
    final picked = await pickEventTime(
      context,
      initial: TimeOfDay.fromDateTime(shown),
      use24h: _settings.use24HourTime,
    );
    if (!mounted) return;
    _restoreFocus(isStart ? _startTimeFocus : _endTimeFocus);
    if (picked == null) return;
    setState(
      () => _applyPick(
        DateTime(
          shown.year,
          shown.month,
          shown.day,
          picked.hour,
          picked.minute,
        ),
        isStart: isStart,
      ),
    );
  }

  /// Applies a picked start or end to the editor draft with R32 coupling:
  /// a start moved past the end moves the end to start + the previous
  /// duration (45 min if it was negative); an end moved before the start
  /// moves the start to end - 45 min. All-day events work in whole days.
  void _applyPick(DateTime picked, {required bool isStart}) {
    if (_isAllDay) {
      _applyAllDayPick(picked, isStart: isStart);
      return;
    }
    if (isStart) {
      final diff = _endsAt.difference(_startsAt);
      _startsAt = picked;
      if (_endsAt.isBefore(_startsAt)) {
        _endsAt = _startsAt.add(diff.isNegative ? _defaultLength : diff);
      }
    } else {
      _endsAt = picked;
      if (_endsAt.isBefore(_startsAt)) {
        _startsAt = _endsAt.subtract(_defaultLength);
      }
    }
  }

  /// R32 coupling for an all-day event, in whole days at local midnight.
  /// The stored end is exclusive (R16), so end == start would be a zero-day
  /// event: a start moved to or past the end moves the end to start +
  /// max(previous span, 1 day); a picked end (the last day covered, R17)
  /// becomes the exclusive end = last day + 1, and if that is not after the
  /// start, the start moves to end - 1 day (the picked last day).
  void _applyAllDayPick(DateTime picked, {required bool isStart}) {
    final date = _plusDays(picked, 0);
    if (isStart) {
      final span = _daysBetween(_startsAt, _endsAt);
      _startsAt = date;
      if (!_endsAt.isAfter(_startsAt)) {
        _endsAt = _plusDays(_startsAt, span < 1 ? 1 : span);
      }
    } else {
      _endsAt = _plusDays(date, 1);
      if (!_endsAt.isAfter(_startsAt)) {
        _startsAt = _plusDays(_endsAt, -1);
      }
    }
  }

  // ---------------------------------------------------------------------
  // Calendar (V-EV-15)
  // ---------------------------------------------------------------------

  _Destination _destinationFor(String id, AppLocalizations l10n) {
    final destinations = _destinations;
    return destinations.firstWhere(
      (d) => d.id == id,
      orElse: () => destinations.isNotEmpty
          ? destinations.first
          : (
              id: 'primary',
              name: l10n.eventEditorPrimaryCalendar,
              isGroup: false,
            ),
    );
  }

  /// The dot color of a destination: the group's color, else its calendar's.
  Color _dotColor(_Destination destination) {
    if (destination.isGroup) return const Color(_kGroupEventColor);
    final match = _events.activeCalendars.where((c) => c.id == destination.id);
    return Color(
      match.isNotEmpty ? match.first.colorValue : _kFallbackEventColor,
    );
  }

  Future<void> _pickCalendar() async {
    final l10n = AppLocalizations.of(context);
    final destinations = _destinations;
    final id = await showAppSheet<String>(
      context,
      returnFocusTo: _calendarFocus,
      builder: (sheetContext) {
        final palette = sheetContext.palette;
        return SheetContainer(
          semanticTitle: l10n.eventEditorCalendarLabel,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Semantics(
                header: true,
                child: Text(
                  l10n.eventEditorCalendarLabel,
                  style: AppTextStyles.sheetTitle(palette),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppRadioGroup(
                label: l10n.eventEditorCalendarLabel,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    for (final destination in destinations)
                      AppRadioRow(
                        title: destination.name,
                        subtitle: destination.isGroup
                            ? l10n.eventRowGroupBadge
                            : null,
                        selected: destination.id == _selectedDestinationId,
                        leading: ColorDot(color: _dotColor(destination)),
                        onTap: () =>
                            Navigator.of(sheetContext).pop(destination.id),
                      ),
                  ],
                ),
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
        );
      },
    );
    if (id == null || !mounted) return;
    setState(() => _selectedDestinationId = id);
  }

  // ---------------------------------------------------------------------
  // Save (V-EV-12, V-EV-13, V-EV-17)
  // ---------------------------------------------------------------------

  Future<void> _save() async {
    if (_saving || !_hasTitle) return;
    final l10n = AppLocalizations.of(context);
    final toasts = ref.read(toastControllerProvider);
    final title = _title.text.trim();
    final destination = _destinationFor(_selectedDestinationId, l10n);
    final location = _location.text.trim().isEmpty
        ? null
        : _location.text.trim();

    // An existing event keeps its own color: it keeps its destination too.
    var colorValue = widget.existingEvent?.colorValue ?? _kFallbackEventColor;
    if (_isNew) {
      if (destination.isGroup) {
        colorValue = _kGroupEventColor;
      } else {
        final match = _events.activeCalendars.where(
          (c) => c.id == destination.id,
        );
        if (match.isNotEmpty) colorValue = match.first.colorValue;
      }
    }

    // End before start (R31): a timed event gets start + 45 min. An all-day
    // end is exclusive (R16), so an end on or before the start gets
    // start + 1 day, keeping midnight alignment. Silent (V-EV-13).
    var endsAt = _endsAt;
    if (_isAllDay) {
      if (!endsAt.isAfter(_startsAt)) endsAt = _plusDays(_startsAt, 1);
    } else if (endsAt.isBefore(_startsAt)) {
      endsAt = _startsAt.add(_defaultLength);
    }

    final isAllDay = _isAllDay;
    final startsAt = isAllDay ? _startsAt : _startsAt.toUtc();
    endsAt = isAllDay ? endsAt : endsAt.toUtc();

    final events = _events;
    final Future<Result<CalendarEvent, AppFailure>> saving;
    final existing = widget.existingEvent;
    if (existing == null) {
      // A temporary id: the provider assigns the real one.
      saving = events.addEvent(
        CalendarEvent(
          id: 'event-${DateTime.now().microsecondsSinceEpoch}',
          title: title,
          location: location,
          startsAt: startsAt,
          endsAt: endsAt,
          calendarId: destination.id,
          calendarName: destination.name,
          colorValue: colorValue,
          isWritable: true,
          groupName: destination.isGroup ? destination.name : null,
          travelModeOverride: _travelModeOverride,
        ),
      );
    } else {
      // Edited address text invalidates the stored coordinates.
      final keepCoordinates =
          (existing.location ?? '').trim() == (location ?? '').trim();
      saving = events.updateEvent(
        existing.copyWith(
          title: title,
          location: location,
          latitude: keepCoordinates ? existing.latitude : null,
          longitude: keepCoordinates ? existing.longitude : null,
          startsAt: startsAt,
          endsAt: endsAt,
          calendarId: destination.id,
          calendarName: destination.name,
          colorValue: colorValue,
          groupName: destination.isGroup ? destination.name : null,
          travelModeOverride: _travelModeOverride,
        ),
      );
    }

    setState(() {
      _saving = true;
      _saveError = null;
    });
    final result = await saving;
    if (!mounted) return;
    switch (result) {
      case Ok():
        if (_isNew) {
          toasts.show(kind: AppStatusKind.success, text: l10n.eventAddedToast);
        }
        Navigator.of(context).pop();
      case Err(:final error):
        final message = error is ForbiddenFailure
            ? l10n.eventReadOnly
            : l10n.eventEditorSaveError;
        setState(() {
          _saving = false;
          _saveError = message;
        });
        A11yAnnouncer.announce(context, message, assertive: true);
    }
  }

  // ---------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------

  Widget _header(AppLocalizations l10n, String title, {required bool stacked}) {
    final palette = context.palette;
    final cancel = AppButton(
      kind: AppButtonKind.text,
      label: l10n.commonCancel,
      onPressed: _saving ? null : _onClose,
    );
    final save = AppButton(
      kind: AppButtonKind.text,
      label: l10n.commonSave,
      loading: _saving,
      onPressed: _hasTitle && !_saving ? _save : null,
      disabledHint: l10n.eventEditorSaveHint,
    );
    final titleText = Semantics(
      header: true,
      child: Text(
        title,
        textAlign: stacked ? TextAlign.start : TextAlign.center,
        style: AppTextStyles.sheetTitle(palette),
      ),
    );
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[cancel, save],
          ),
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.md,
            ),
            child: titleText,
          ),
        ],
      );
    }
    return Row(
      children: <Widget>[
        cancel,
        Expanded(child: titleText),
        save,
      ],
    );
  }

  Widget _dateRow({
    required AppLocalizations l10n,
    required String label,
    required bool isStart,
    required bool stacked,
  }) {
    final palette = context.palette;
    final format = _events.timeFormat;
    final shown = _shown(isStart: isStart);
    final dateText = format.headerDate(shown);
    final timeText = format.time(shown);
    final enabled = !_saving;

    final chips = Wrap(
      alignment: stacked ? WrapAlignment.start : WrapAlignment.end,
      spacing: AppSpacing.sm,
      children: <Widget>[
        _DateTimeChip(
          semanticLabel: isStart
              ? l10n.eventEditorStartDateLabel(dateText)
              : l10n.eventEditorEndDateLabel(dateText),
          text: dateText,
          focusNode: isStart ? _startDateFocus : _endDateFocus,
          onTap: enabled ? () => unawaited(_pickDate(isStart: isStart)) : null,
        ),
        if (!_isAllDay)
          _DateTimeChip(
            semanticLabel: isStart
                ? l10n.eventEditorStartTimeLabel(timeText)
                : l10n.eventEditorEndTimeLabel(timeText),
            text: timeText,
            focusNode: isStart ? _startTimeFocus : _endTimeFocus,
            onTap: enabled
                ? () => unawaited(_pickTime(isStart: isStart))
                : null,
          ),
      ],
    );
    final labelText = ExcludeSemantics(
      child: Text(
        label,
        style: TextStyle(
          fontSize: AppFontSize.body,
          fontWeight: FontWeight.w500,
          color: palette.foreground,
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[labelText, chips],
            )
          : Row(
              children: <Widget>[
                labelText,
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: chips,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _calendarField(AppLocalizations l10n) {
    if (!_isNew) {
      // Read-only on edit: an event never moves between calendars (V-EV-15).
      return AppField(
        label: l10n.eventEditorCalendarLabel,
        controller: _calendarName,
        focusNode: _calendarFocus,
        readOnly: true,
        showClear: false,
      );
    }
    final destination = _destinationFor(_selectedDestinationId, l10n);
    return _PickerField(
      label: l10n.eventEditorCalendarLabel,
      semanticLabel: l10n.eventEditorCalendarSpoken(destination.name),
      value: destination.name,
      dotColor: _dotColor(destination),
      focusNode: _calendarFocus,
      onTap: _saving ? null : () => unawaited(_pickCalendar()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final stacked = MediaQuery.textScalerOf(context).scale(1) >= _stackScale;
    final title = _isNew ? l10n.eventEditorNewTitle : l10n.eventEditorEditTitle;

    // Keeps the saved places loaded while the editor is open and rebuilds
    // the suggestions when they arrive (V-EV-16, R41). State (controllers,
    // focus) survives the rebuild.
    ref.watch(placeEntriesProvider);
    final suggestions = _locationFocused && !_suggestionsHidden
        ? _suggestionsFor(_savedPlaces)
        : const <String>[];
    final showAttribution = suggestions.any(_remoteSuggestions.contains);

    return PopScope(
      canPop: !_dirty && !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onClose();
      },
      child: _SwipeDownToClose(
        onSwipe: _onClose,
        child: SheetContainer(
          semanticTitle: title,
          onDismiss: _onClose,
          header: _header(l10n, title, stacked: stacked),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (_saveError case final saveError?) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                _InlineMessage(message: saveError),
              ],
              const SizedBox(height: AppSpacing.lg),
              AppField(
                label: l10n.eventEditorTitleLabel,
                hint: l10n.eventEditorTitleHint,
                required: true,
                controller: _title,
                readOnly: _saving,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: AppSpacing.lg),
              AppField(
                label: l10n.eventEditorLocationLabel,
                hint: l10n.eventEditorLocationHint,
                controller: _location,
                focusNode: _locationFocus,
                readOnly: _saving,
                onChanged: _onLocationChanged,
              ),
              if (suggestions.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                _SuggestionsList(
                  label: l10n.placeEditorSuggestionsLabel,
                  suggestions: suggestions,
                  onPick: _pickAddress,
                ),
                if (showAttribution) ...<Widget>[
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
              ],
              const SizedBox(height: AppSpacing.lg),
              _RowCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _dateRow(
                      l10n: l10n,
                      label: l10n.eventEditorStartsLabel,
                      isStart: true,
                      stacked: stacked,
                    ),
                    Divider(
                      height: AppStroke.hairline,
                      thickness: AppStroke.hairline,
                      color: palette.border,
                    ),
                    _dateRow(
                      l10n: l10n,
                      label: l10n.eventEditorEndsLabel,
                      isStart: false,
                      stacked: stacked,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              _calendarField(l10n),
              const SizedBox(height: AppSpacing.lg),
              ExcludeSemantics(
                child: Text(
                  l10n.eventEditorTravelModeLabel,
                  style: TextStyle(
                    fontSize: AppFontSize.subhead,
                    fontWeight: FontWeight.w600,
                    color: palette.foreground,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              AppSegmented<TravelMode>(
                groupLabel: l10n.eventEditorTravelModeLabel,
                value: _travelModeOverride ?? _settings.defaultTravelMode,
                onChanged: _saving
                    ? null
                    : (mode) => setState(() => _travelModeOverride = mode),
                segments: <AppSegment<TravelMode>>[
                  AppSegment(
                    value: TravelMode.driving,
                    label: l10n.eventModeDrive,
                  ),
                  AppSegment(
                    value: TravelMode.transit,
                    label: l10n.eventModeTransit,
                  ),
                  AppSegment(
                    value: TravelMode.walking,
                    label: l10n.eventModeWalk,
                  ),
                  AppSegment(
                    value: TravelMode.cycling,
                    label: l10n.eventModeBike,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// `events/dt-chip` (Figma 133:3078): a date or time chip. The visual is
/// shorter than the hit area, which is [AppSizes.minTapTarget] high
/// (A11Y-EV-8). The visible text is contained in [semanticLabel].
class _DateTimeChip extends StatelessWidget {
  const _DateTimeChip({
    required this.semanticLabel,
    required this.text,
    required this.focusNode,
    required this.onTap,
  });

  final String semanticLabel;
  final String text;
  final FocusNode focusNode;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final radius = BorderRadius.circular(AppRadius.md);
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: Opacity(
        opacity: enabled ? 1 : AppOpacity.disabled,
        child: AppPressable(
          focusNode: focusNode,
          onPressed: onTap,
          borderRadius: radius,
          scaleOnPress: false,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSizes.minTapTarget,
              minWidth: AppSizes.minTapTarget,
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.primarySoft,
                  borderRadius: radius,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: Text(
                    text,
                    style: AppTextStyles.tabular(
                      TextStyle(
                        fontSize: AppFontSize.callout,
                        fontWeight: FontWeight.w500,
                        color: palette.primarySoftForeground,
                      ),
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

/// A field-shaped button that opens a picker (the Calendar field on create,
/// A11Y-EV-9). Looks like an [AppField]; the color dot is decorative.
class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.semanticLabel,
    required this.value,
    required this.dotColor,
    required this.focusNode,
    required this.onTap,
  });

  final String label;
  final String semanticLabel;
  final String value;
  final Color dotColor;
  final FocusNode focusNode;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final radius = BorderRadius.circular(AppRadius.lg);
    final enabled = onTap != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ExcludeSemantics(
          child: Text(
            label,
            style: TextStyle(
              fontSize: AppFontSize.subhead,
              fontWeight: FontWeight.w600,
              color: palette.foreground,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Semantics(
          button: true,
          enabled: enabled,
          label: semanticLabel,
          onTap: onTap,
          excludeSemantics: true,
          child: Opacity(
            opacity: enabled ? 1 : AppOpacity.disabled,
            child: AppPressable(
              focusNode: focusNode,
              onPressed: onTap,
              borderRadius: radius,
              scaleOnPress: false,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: radius,
                  border: Border.all(
                    color: palette.borderStrong,
                    width: AppStroke.hairline,
                  ),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppSizes.fieldHeight,
                  ),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    child: Row(
                      children: <Widget>[
                        ColorDot(color: dotColor),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            value,
                            style: TextStyle(
                              fontSize: AppFontSize.body,
                              color: palette.foreground,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Icon(
                          AppIcons.chevronForward.regular,
                          size: AppSizes.iconMd,
                          color: palette.mutedForeground,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Bordered surface around grouped rows.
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

/// The location suggestions as a labelled group (A11Y-EV-10, A11Y-PL-7).
class _SuggestionsList extends StatelessWidget {
  const _SuggestionsList({
    required this.label,
    required this.suggestions,
    required this.onPick,
  });

  final String label;
  final List<String> suggestions;
  final ValueChanged<String> onPick;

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
                main: suggestions[i],
                onTap: () => onPick(suggestions[i]),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Inline save failure above the fields; announced by the caller.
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

/// Calls [onSwipe] on a downward swipe over the sheet (V-EV-18): a drag past
/// [_distance] or a downward fling. Works whether or not the sheet content
/// scrolls: a drag the scroll view does not claim is caught by the gesture
/// detector; when it scrolls, an overscroll past the top of a drag that
/// started at the top counts. Same mechanics as the Places editor.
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

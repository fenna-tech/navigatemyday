import 'dart:async';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/features/events/models/calendar_event.dart';
import 'package:navigatemyday/features/events/providers/events_provider.dart';
import 'package:navigatemyday/features/settings/providers/settings_notifier.dart';
import 'package:navigatemyday/data/travel/travel_mode.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/places/address_search.dart';
import 'package:navigatemyday/data/places/models/address_models.dart';
import 'package:navigatemyday/data/places/models/place_entry.dart';
import 'package:navigatemyday/data/places/models/saved_place.dart';
import 'package:navigatemyday/data/places/places_providers.dart';
import 'package:navigatemyday/data/result.dart';
import 'package:navigatemyday/features/places/providers/places_providers.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';

/// Modal sheet for creating a new calendar event or editing an existing one (S5).
///
/// Reads [eventsProvider] and the settings without watching them: like
/// before, the sheet rebuilds only on its own state changes.
class EventEditorSheet extends ConsumerStatefulWidget {
  const EventEditorSheet({super.key, this.existingEvent});

  final CalendarEvent? existingEvent;

  @override
  ConsumerState<EventEditorSheet> createState() => _EventEditorSheetState();
}

class _EventEditorSheetState extends ConsumerState<EventEditorSheet> {
  Events get _events => ref.read(eventsProvider.notifier);

  AppSettings get _settings => ref.read(settingsNotifierProvider);

  /// The destinations the editor offers. A new event: the list's writable
  /// calendars and the group (R33). An existing event keeps its calendar (or
  /// group): events never move between calendars, so only its own
  /// destination is offered.
  List<({String id, String name, bool isGroup})> get _destinations {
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

  /// Why the last save failed, shown in the sheet (a SnackBar would sit
  /// behind the modal sheet).
  String? _saveError;

  late final TextEditingController _titleController;
  late final TextEditingController _locationController;

  late DateTime _startsAt;
  late DateTime _endsAt;
  late String _selectedDestinationId;
  TravelMode? _travelModeOverride;
  int _locationTabIndex = 0; // 0: Search, 1: Saved places
  bool _hasValidationError = false;

  // Search-tab autocomplete (P-R52): same debounce, session token and
  // cancel handling as the Places editor (P-R31).
  static const Duration _debounceDelay = Duration(milliseconds: 300);
  static const int _maxSuggestions = 4;
  late final AddressSearch _search;
  late String _sessionToken;
  Timer? _debounce;
  CancelToken? _suggestCancel;
  int _epoch = 0;
  List<String> _remoteSuggestions = const <String>[];

  @override
  void initState() {
    super.initState();
    final event = widget.existingEvent;
    _titleController = TextEditingController(text: event?.title ?? '');
    _locationController = TextEditingController(text: event?.location ?? '');
    _search = ref.read(addressSearchProvider);
    _sessionToken = _search.newSessionToken();

    final baseTime = _events.now.toLocal();
    final defaultStart = DateTime(
      baseTime.year,
      baseTime.month,
      baseTime.day,
      baseTime.hour + 1,
      0,
    );
    final defaultEnd = defaultStart.add(const Duration(minutes: 45));

    // Edited in local time (the picker works in local time); timed events
    // go back to UTC on save (R42). All-day events stay local calendar dates
    // (R16, D3).
    _startsAt = event?.startsAt.toLocal() ?? defaultStart;
    _endsAt = event?.endsAt.toLocal() ?? defaultEnd;
    _travelModeOverride = event?.travelModeOverride;

    final destinations = _destinations;
    if (event != null) {
      final matching = destinations.where((d) => d.id == event.calendarId);
      if (matching.isNotEmpty) {
        _selectedDestinationId = matching.first.id;
      } else {
        _selectedDestinationId = destinations.isNotEmpty
            ? destinations.first.id
            : 'google_primary';
      }
    } else {
      _selectedDestinationId = destinations.isNotEmpty
          ? destinations.first.id
          : 'google_primary';
    }
  }

  /// Whether the edited event is all-day. Only existing events can be:
  /// there is no All-day toggle (R17).
  bool get _isAllDay => widget.existingEvent?.isAllDay ?? false;

  /// Local midnight of [date] moved by [days] calendar days (all-day dates;
  /// calendar arithmetic, so DST changes keep midnight alignment).
  static DateTime _plusDays(DateTime date, int days) =>
      DateTime(date.year, date.month, date.day + days);

  /// The last day an all-day event covers, shown by the end label and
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

  @override
  void dispose() {
    _debounce?.cancel();
    _suggestCancel?.cancel();
    _titleController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  /// Cancels pending and in-flight suggestions and clears the remote ones.
  void _resetSearch() {
    _epoch++;
    _debounce?.cancel();
    _suggestCancel?.cancel();
    _remoteSuggestions = const <String>[];
  }

  void _onLocationChanged(String text) {
    _resetSearch();
    setState(() {});
    final query = text.trim();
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
    if (!mounted || epoch != _epoch || cancel.isCancelled) return;
    if (result case Ok<List<AddressSuggestion>, AppFailure>(:final value)) {
      setState(() {
        _remoteSuggestions = [for (final s in value) s.fullText];
      });
    }
  }

  /// Choosing a suggestion only sets the location text (no coordinates on an
  /// event) and ends the autocomplete session.
  void _pickAddress(String address) {
    _resetSearch();
    _sessionToken = _search.newSessionToken();
    setState(() => _locationController.text = address);
  }

  void _clearLocation() {
    _resetSearch();
    setState(() => _locationController.clear());
  }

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
    final query = _locationController.text.trim().toLowerCase();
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

  Future<void> _onSave() async {
    if (_saving) return;
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _hasValidationError = true);
      return;
    }

    final destinations = _destinations;
    final destination = destinations.firstWhere(
      (d) => d.id == _selectedDestinationId,
      orElse: () => destinations.isNotEmpty
          ? destinations.first
          : (id: 'primary', name: 'Primary calendar', isGroup: false),
    );

    final location = _locationController.text.trim().isEmpty
        ? null
        : _locationController.text.trim();

    // Determine color. An existing event keeps its own: it keeps its
    // destination too.
    int colorValue = widget.existingEvent?.colorValue ?? 0xFF2563EB;
    if (widget.existingEvent == null) {
      if (destination.isGroup) {
        colorValue = 0xFF0D9488;
      } else {
        final active = _events.activeCalendars;
        final match = active.where((c) => c.id == destination.id);
        if (match.isNotEmpty) {
          colorValue = match.first.colorValue;
        }
      }
    }

    // End before start (R31): a timed event gets start + 45 min. An all-day
    // end is exclusive (R16), so an end on or before the start gets
    // start + 1 day, keeping midnight alignment.
    var endsAt = _endsAt;
    if (_isAllDay) {
      if (!endsAt.isAfter(_startsAt)) endsAt = _plusDays(_startsAt, 1);
    } else if (endsAt.isBefore(_startsAt)) {
      endsAt = _startsAt.add(const Duration(minutes: 45));
    }

    final isAllDay = _isAllDay;
    final startsAt = isAllDay ? _startsAt : _startsAt.toUtc();
    endsAt = isAllDay ? endsAt : endsAt.toUtc();

    final events = _events;
    final Future<Result<CalendarEvent, AppFailure>> saving;
    if (widget.existingEvent == null) {
      // A temporary id: the provider assigns the real one.
      final newEvent = CalendarEvent(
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
      );
      saving = events.addEvent(newEvent);
    } else {
      final updated = widget.existingEvent!.copyWith(
        title: title,
        location: location,
        startsAt: startsAt,
        endsAt: endsAt,
        calendarId: destination.id,
        calendarName: destination.name,
        colorValue: colorValue,
        groupName: destination.isGroup ? destination.name : null,
        travelModeOverride: _travelModeOverride,
      );
      saving = events.updateEvent(updated);
    }

    setState(() {
      _saving = true;
      _saveError = null;
    });
    final result = await saving;
    if (!mounted) return;
    switch (result) {
      case Ok():
        Navigator.of(context).pop();
      case Err(:final error):
        final l10n = AppLocalizations.of(context);
        setState(() {
          _saving = false;
          _saveError = error is ForbiddenFailure
              ? l10n.eventReadOnly
              : l10n.eventSaveFailed;
        });
    }
  }

  /// Opens the start or end picker on a draft (R32, D6): scrolling changes
  /// only the picker's value, Done applies it to the editor (with R32
  /// coupling), and Cancel or dismissing discards it. The event itself
  /// changes only on Save.
  ///
  /// For an all-day event the end picker shows the last day covered
  /// (inclusive) and cannot go before the start day (R17).
  void _pickDateTime({required bool isStart}) {
    final allDayEnd = _isAllDay && !isStart;
    final initial = allDayEnd
        ? _allDayLastDay
        : (isStart ? _startsAt : _endsAt);
    var picked = initial;
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) {
        return Container(
          height: 280,
          color: CupertinoColors.systemBackground.resolveFrom(ctx),
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    CupertinoButton(
                      minimumSize: const Size.square(AppSizes.minTapTarget),
                      child: const Text('Cancel'),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                    Text(
                      isStart ? 'Select Start Time' : 'Select End Time',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    CupertinoButton(
                      minimumSize: const Size.square(AppSizes.minTapTarget),
                      child: const Text('Done'),
                      onPressed: () {
                        setState(() => _applyPick(picked, isStart: isStart));
                        Navigator.of(ctx).pop();
                      },
                    ),
                  ],
                ),
                Expanded(
                  child: CupertinoDatePicker(
                    // All-day events pick dates only (R17).
                    mode: _isAllDay
                        ? CupertinoDatePickerMode.date
                        : CupertinoDatePickerMode.dateAndTime,
                    initialDateTime: initial,
                    minimumDate: allDayEnd ? _plusDays(_startsAt, 0) : null,
                    use24hFormat: _settings.use24HourTime,
                    onDateTimeChanged: (DateTime value) => picked = value,
                  ),
                ),
              ],
            ),
          ),
        );
      },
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
        _endsAt = _startsAt.add(
          diff.isNegative ? const Duration(minutes: 45) : diff,
        );
      }
    } else {
      _endsAt = picked;
      if (_endsAt.isBefore(_startsAt)) {
        _startsAt = _endsAt.subtract(const Duration(minutes: 45));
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

  void _pickDestination() {
    final destinations = _destinations;
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) {
        return CupertinoActionSheet(
          title: const Text('Select Destination'),
          actions: destinations.map((dest) {
            return CupertinoActionSheetAction(
              onPressed: () {
                setState(() {
                  _selectedDestinationId = dest.id;
                });
                Navigator.of(ctx).pop();
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (dest.isGroup) ...[
                    Icon(AppIcons.users.regular, size: 16),
                    const SizedBox(width: 8),
                  ],
                  Text(dest.name),
                ],
              ),
            );
          }).toList(),
          cancelButton: CupertinoActionSheetAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
        );
      },
    );
  }

  /// Start/end label: date only for all-day events (R17; the end label gets
  /// the last day covered), else date and time (R14).
  String _formatDateTimeLabel(DateTime dt) => _isAllDay
      ? _events.timeFormat.editorDate(dt)
      : _events.timeFormat.editorDateTime(dt);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final destinations = _destinations;
    final currentDest = destinations.firstWhere(
      (d) => d.id == _selectedDestinationId,
      orElse: () => destinations.isNotEmpty
          ? destinations.first
          : (id: 'primary', name: 'Primary calendar', isGroup: false),
    );

    final savedPlaces = _savedPlacesForPicker(
      ref.watch(placeEntriesProvider).valueOrNull ?? const <PlaceEntry>[],
    );
    final suggestions = _suggestionsFor(savedPlaces);

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              margin: const EdgeInsets.symmetric(vertical: 8),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: palette.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Top Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CupertinoButton(
                    minimumSize: const Size.square(AppSizes.minTapTarget),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      'Cancel',
                      style: TextStyle(fontSize: 16, color: palette.foreground),
                    ),
                  ),
                  Text(
                    widget.existingEvent == null ? 'New event' : 'Edit event',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  CupertinoButton(
                    minimumSize: const Size.square(AppSizes.minTapTarget),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    onPressed: _saving ? null : _onSave,
                    child: Text(
                      'Save',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: palette.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            if (_saveError case final saveError?)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  0,
                ),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    saveError,
                    style: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(color: palette.error),
                  ),
                ),
              ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Title box
                    Container(
                      decoration: BoxDecoration(
                        color: palette.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _hasValidationError
                              ? palette.error
                              : palette.border,
                          width: 1,
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      child: TextField(
                        controller: _titleController,
                        onChanged: (_) {
                          if (_hasValidationError) {
                            setState(() => _hasValidationError = false);
                          }
                        },
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: palette.foreground,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Event title',
                          hintStyle: TextStyle(
                            fontSize: 16,
                            color: palette.mutedForeground,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          constraints: const BoxConstraints(
                            minHeight: AppSizes.minTapTarget,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    if (_hasValidationError)
                      Padding(
                        padding: const EdgeInsets.only(top: 4, left: 4),
                        child: Text(
                          'Event title is required',
                          style: TextStyle(
                            fontSize: 12,
                            color: palette.error,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),

                    // Date & Time Box
                    Container(
                      decoration: BoxDecoration(
                        color: palette.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: palette.border, width: 1),
                      ),
                      child: Column(
                        children: [
                          InkWell(
                            onTap: () => _pickDateTime(isStart: true),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(12),
                            ),
                            child: Container(
                              constraints: const BoxConstraints(
                                minHeight: AppSizes.minTapTarget,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              alignment: AlignmentDirectional.centerStart,
                              child: Row(
                                children: [
                                  Text(
                                    'Starts',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w500,
                                      color: palette.foreground,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _formatDateTimeLabel(_startsAt),
                                      textAlign: TextAlign.end,
                                      style: AppTextStyles.tabular(
                                        TextStyle(
                                          fontSize: 14,
                                          color: palette.primary,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Divider(height: 1, color: palette.border),
                          InkWell(
                            onTap: () => _pickDateTime(isStart: false),
                            borderRadius: const BorderRadius.vertical(
                              bottom: Radius.circular(12),
                            ),
                            child: Container(
                              constraints: const BoxConstraints(
                                minHeight: AppSizes.minTapTarget,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              alignment: AlignmentDirectional.centerStart,
                              child: Row(
                                children: [
                                  Text(
                                    'Ends',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w500,
                                      color: palette.foreground,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _formatDateTimeLabel(
                                        _isAllDay ? _allDayLastDay : _endsAt,
                                      ),
                                      textAlign: TextAlign.end,
                                      style: AppTextStyles.tabular(
                                        TextStyle(
                                          fontSize: 14,
                                          color: palette.primary,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Location Grouped Box
                    Container(
                      decoration: BoxDecoration(
                        color: palette.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: palette.border, width: 1),
                      ),
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Location',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: palette.foreground,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          CupertinoSlidingSegmentedControl<int>(
                            groupValue: _locationTabIndex,
                            children: const {
                              0: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                child: Text('Search'),
                              ),
                              1: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                child: Text('Saved places'),
                              ),
                            },
                            onValueChanged: (val) {
                              if (val != null) {
                                setState(() => _locationTabIndex = val);
                              }
                            },
                          ),
                          const SizedBox(height: 12),
                          if (_locationTabIndex == 0) ...[
                            // Search tab
                            Container(
                              decoration: BoxDecoration(
                                color: palette.surface,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: palette.border,
                                  width: 1,
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    AppIcons.search.regular,
                                    size: 16,
                                    color: palette.mutedForeground,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: _locationController,
                                      onChanged: _onLocationChanged,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: palette.foreground,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: '123 Main St, Boston',
                                        hintStyle: TextStyle(
                                          fontSize: 14,
                                          color: palette.mutedForeground,
                                        ),
                                        border: InputBorder.none,
                                        isDense: true,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              vertical: 10,
                                            ),
                                      ),
                                    ),
                                  ),
                                  if (_locationController.text.isNotEmpty)
                                    GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: _clearLocation,
                                      child: SizedBox.square(
                                        dimension: AppSizes.minTapTarget,
                                        child: Icon(
                                          AppIcons.clear.regular,
                                          size: 16,
                                          color: palette.mutedForeground,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (suggestions.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Container(
                                decoration: BoxDecoration(
                                  color: palette.surface,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: palette.border,
                                    width: 1,
                                  ),
                                ),
                                child: Column(
                                  children: suggestions.map((s) {
                                    return InkWell(
                                      onTap: () => _pickAddress(s),
                                      child: Container(
                                        constraints: const BoxConstraints(
                                          minHeight: AppSizes.minTapTarget,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 10,
                                        ),
                                        alignment: Alignment.centerLeft,
                                        child: Row(
                                          children: [
                                            Icon(
                                              AppIcons.place.regular,
                                              size: 16,
                                              color: palette.primary,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                s,
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  color: palette.foreground,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                              if (suggestions.any(_remoteSuggestions.contains))
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Align(
                                    alignment: AlignmentDirectional.centerEnd,
                                    child: Text(
                                      AppLocalizations.of(context)
                                          .placeEditorGoogleAttribution,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: palette.mutedForeground,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ] else ...[
                            // Saved places tab
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: savedPlaces.map((place) {
                                final isSelected =
                                    _locationController.text.trim() ==
                                    place.address.trim();
                                return InkWell(
                                  onTap: () {
                                    setState(() {
                                      _locationController.text = place.address;
                                    });
                                  },
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      minHeight: AppSizes.minTapTarget,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? palette.primarySoft
                                          : palette.surface,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: isSelected
                                            ? palette.primary
                                            : palette.border,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          place.category == PlaceCategory.home
                                              ? AppIcons.home.regular
                                              : AppIcons.place.regular,
                                          size: 16,
                                          color: isSelected
                                              ? palette.primary
                                              : palette.mutedForeground,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          place.name,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: isSelected
                                                ? FontWeight.w600
                                                : FontWeight.w500,
                                            color: isSelected
                                                ? palette.primary
                                                : palette.foreground,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            if (_locationController.text.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  'Address: ${_locationController.text}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: palette.mutedForeground,
                                  ),
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Destination Calendar / Group Picker Box
                    Container(
                      decoration: BoxDecoration(
                        color: palette.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: palette.border, width: 1),
                      ),
                      child: InkWell(
                        onTap: _pickDestination,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          constraints: const BoxConstraints(
                            minHeight: AppSizes.minTapTarget,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          alignment: AlignmentDirectional.centerStart,
                          child: Row(
                            children: [
                              Text(
                                'Destination',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  color: palette.foreground,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    if (currentDest.isGroup) ...[
                                      Container(
                                        margin: const EdgeInsets.only(right: 6),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: palette.primarySoft,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: Text(
                                          'Group',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            color:
                                                palette.primarySoftForeground,
                                          ),
                                        ),
                                      ),
                                    ],
                                    Flexible(
                                      child: Text(
                                        currentDest.name,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          color: palette.primary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(
                                      AppIcons.chevronForward.regular,
                                      size: 14,
                                      color: palette.mutedForeground,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Travel Mode Override Section
                    Container(
                      decoration: BoxDecoration(
                        color: palette.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: palette.border, width: 1),
                      ),
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Travel Mode Override',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: palette.foreground,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _buildModeChip(
                                  label: 'Default',
                                  icon: AppIcons.sparkle.regular,
                                  isSelected: _travelModeOverride == null,
                                  onTap: () => setState(
                                    () => _travelModeOverride = null,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                _buildModeChip(
                                  label: 'Driving',
                                  icon: AppIcons.car.regular,
                                  isSelected:
                                      _travelModeOverride == TravelMode.driving,
                                  onTap: () => setState(
                                    () => _travelModeOverride =
                                        TravelMode.driving,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                _buildModeChip(
                                  label: 'Walking',
                                  icon: AppIcons.walk.regular,
                                  isSelected:
                                      _travelModeOverride == TravelMode.walking,
                                  onTap: () => setState(
                                    () => _travelModeOverride =
                                        TravelMode.walking,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                _buildModeChip(
                                  label: 'Transit',
                                  icon: AppIcons.transit.regular,
                                  isSelected:
                                      _travelModeOverride == TravelMode.transit,
                                  onTap: () => setState(
                                    () => _travelModeOverride =
                                        TravelMode.transit,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                _buildModeChip(
                                  label: 'Cycling',
                                  icon: AppIcons.directions.regular,
                                  isSelected:
                                      _travelModeOverride == TravelMode.cycling,
                                  onTap: () => setState(
                                    () => _travelModeOverride =
                                        TravelMode.cycling,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeChip({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final palette = context.palette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? palette.primaryFill : palette.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? palette.primary : palette.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected
                  ? palette.primaryForeground
                  : palette.mutedForeground,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected
                    ? palette.primaryForeground
                    : palette.foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

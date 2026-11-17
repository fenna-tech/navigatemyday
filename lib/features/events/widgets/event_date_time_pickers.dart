import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_button.dart';

/// Native date and time pickers for the event editor (V-EV-14, VETO-2).
///
/// iOS and macOS show a `CupertinoDatePicker` in a bottom sheet with Cancel
/// and Done; other platforms show the Material dialogs (keyboard entry
/// included). Both resolve to null on Cancel or dismissal and never change
/// anything themselves: the editor applies the value on Done.

bool _isCupertino(BuildContext context) => switch (Theme.of(context).platform) {
  TargetPlatform.iOS || TargetPlatform.macOS => true,
  _ => false,
};

DateTime _clamp(DateTime value, DateTime first, DateTime last) {
  if (value.isBefore(first)) return first;
  if (value.isAfter(last)) return last;
  return value;
}

/// Picks a calendar date between [first] and [last] (inclusive), starting at
/// [initial]. Returns the chosen day (its time of day is not meaningful), or
/// null when cancelled.
Future<DateTime?> pickEventDate(
  BuildContext context, {
  required DateTime initial,
  required DateTime first,
  required DateTime last,
}) {
  final start = _clamp(initial, first, last);
  if (_isCupertino(context)) {
    return _showCupertinoPicker(
      context,
      mode: CupertinoDatePickerMode.date,
      initial: start,
      minimumDate: first,
      maximumDate: last,
    );
  }
  return showDatePicker(
    context: context,
    useRootNavigator: true,
    initialDate: start,
    firstDate: first,
    lastDate: last,
  );
}

/// Picks a time of day, starting at [initial], in the 24-hour or 12-hour
/// form per [use24h] (the app's 24-hour setting). Returns null when
/// cancelled.
Future<TimeOfDay?> pickEventTime(
  BuildContext context, {
  required TimeOfDay initial,
  required bool use24h,
}) async {
  if (_isCupertino(context)) {
    final picked = await _showCupertinoPicker(
      context,
      mode: CupertinoDatePickerMode.time,
      initial: DateTime(2000, 1, 1, initial.hour, initial.minute),
      use24h: use24h,
    );
    return picked == null ? null : TimeOfDay.fromDateTime(picked);
  }
  return showTimePicker(
    context: context,
    useRootNavigator: true,
    initialTime: initial,
    builder: (ctx, child) => MediaQuery(
      data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: use24h),
      child: child!,
    ),
  );
}

Future<DateTime?> _showCupertinoPicker(
  BuildContext context, {
  required CupertinoDatePickerMode mode,
  required DateTime initial,
  DateTime? minimumDate,
  DateTime? maximumDate,
  bool use24h = false,
}) {
  var picked = initial;
  return showCupertinoModalPopup<DateTime>(
    context: context,
    useRootNavigator: true,
    builder: (ctx) {
      final l10n = AppLocalizations.of(ctx);
      return Material(
        color: ctx.palette.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    AppButton(
                      kind: AppButtonKind.text,
                      label: l10n.commonCancel,
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                    AppButton(
                      kind: AppButtonKind.text,
                      label: l10n.eventPickerDone,
                      onPressed: () => Navigator.of(ctx).pop(picked),
                    ),
                  ],
                ),
                SizedBox(
                  // The wheel's native height (CupertinoDatePicker default).
                  height: _wheelHeight,
                  child: CupertinoDatePicker(
                    mode: mode,
                    initialDateTime: initial,
                    minimumDate: minimumDate,
                    maximumDate: maximumDate,
                    use24hFormat: use24h,
                    onDateTimeChanged: (value) => picked = value,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

const double _wheelHeight = 216;

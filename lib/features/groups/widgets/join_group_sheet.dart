import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/data/groups/app_failure.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/data/links/deep_link_providers.dart';
import 'package:navigatemyday/features/groups/group_failure_message.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/groups/widgets/qr_scan_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_field.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';
import 'package:navigatemyday/ui/app_toast.dart';
import 'package:navigatemyday/ui/settings_toggle_row.dart';
import 'package:navigatemyday/ui/sheet_container.dart';

bool _joinSheetOpen = false;

/// True from the moment the Join sheet opens until it closes (V-GR-18: a
/// second link replaces the prefilled code instead of stacking a sheet).
bool get isJoinGroupSheetOpen => _joinSheetOpen;

/// Opens the v2 Join sheet (V-GR-6..9, 18). [initialCode] prefills the field
/// (never auto-joins). On success the sheet turns into the "Joined" step.
Future<void> showJoinGroupSheet(
  BuildContext context, {
  String? initialCode,
  @visibleForTesting QrScannerBuilder? qrScannerOverride,
}) async {
  if (_joinSheetOpen) return;
  // Captured before the sheet opens: the sheet's own context sits above the
  // app's router.
  final router = GoRouter.of(context);
  _joinSheetOpen = true;
  try {
    await showAppSheet<void>(
      context,
      builder: (_) => _JoinGroupSheet(
        initialCode: initialCode,
        router: router,
        qrScannerOverride: qrScannerOverride,
      ),
    );
  } finally {
    _joinSheetOpen = false;
  }
}

const int _maxCodeLength = 12;
const int _minCodeLength = 4;

String _normaliseCode(String raw) {
  final cleaned = raw.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
  return cleaned.length > _maxCodeLength
      ? cleaned.substring(0, _maxCodeLength)
      : cleaned;
}

/// Keeps letters and digits only, uppercased, at most 12 characters. Paste is
/// allowed: a pasted link fragment or spaced code is cleaned up.
final TextInputFormatter _codeFormatter = TextInputFormatter.withFunction((
  oldValue,
  newValue,
) {
  final text = _normaliseCode(newValue.text);
  return TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: text.length),
  );
});

class _JoinGroupSheet extends ConsumerStatefulWidget {
  const _JoinGroupSheet({
    required this.initialCode,
    required this.router,
    required this.qrScannerOverride,
  });

  final String? initialCode;
  final GoRouter router;
  final QrScannerBuilder? qrScannerOverride;

  @override
  ConsumerState<_JoinGroupSheet> createState() => _JoinGroupSheetState();
}

class _JoinGroupSheetState extends ConsumerState<_JoinGroupSheet> {
  final TextEditingController _code = TextEditingController();
  final FocusNode _codeFocus = FocusNode(debugLabel: 'JoinCode');
  final FocusNode _titleFocus = FocusNode(
    debugLabel: 'JoinTitle',
    skipTraversal: true,
  );

  bool _asViewer = false;
  bool _joining = false;
  String? _error;
  SharedGroup? _joined;

  bool get _canJoin => _code.text.length >= _minCodeLength && !_joining;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialCode;
    if (initial != null) {
      final code = _normaliseCode(initial);
      _code.value = TextEditingValue(
        text: code,
        selection: TextSelection.collapsed(offset: code.length),
      );
      if (code.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          A11yAnnouncer.announce(
            context,
            AppLocalizations.of(context).groupsCodePrefilled(code),
          );
        });
      }
    }
    _focusTitleSoon();
  }

  @override
  void dispose() {
    _code.dispose();
    _codeFocus.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  void _focusTitleSoon() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _titleFocus.requestFocus();
    });
  }

  void _focusCodeSoon() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _codeFocus.requestFocus();
    });
  }

  /// Puts [raw] in the field. Returns the normalised code.
  String _setCode(String raw) {
    final code = _normaliseCode(raw);
    setState(() {
      _error = null;
      _code.value = TextEditingValue(
        text: code,
        selection: TextSelection.collapsed(offset: code.length),
      );
    });
    return code;
  }

  Future<void> _scan() async {
    final result = await QrScanSheet.show(
      context,
      scannerOverride: widget.qrScannerOverride,
    );
    if (!mounted) return;
    switch (result) {
      case QrScannedCode(:final code):
        _setCode(code);
        A11yAnnouncer.announce(
          context,
          AppLocalizations.of(context).groupsCodeFound,
          afterRoutePop: true,
        );
      case QrManualEntry() || null:
        _focusCodeSoon();
    }
  }

  Future<void> _join() async {
    if (!_canJoin) return;
    final l10n = AppLocalizations.of(context);
    final code = _code.text.trim().toUpperCase();
    setState(() {
      _joining = true;
      _error = null;
    });
    final toast = ToastController.of(context);
    final result = await ref
        .read(groupsNotifierProvider.notifier)
        .joinGroup(code, asViewer: _asViewer);
    if (!mounted) {
      final joinedGroup = result.group;
      if (joinedGroup != null) {
        toast.show(
          kind: AppStatusKind.success,
          text: l10n.groupsJoinedTitle(joinedGroup.name),
        );
      }
      return;
    }
    final group = result.group;
    if (group == null) {
      final failure = result.failure ?? const AppFailure.unknown();
      setState(() {
        _joining = false;
        _error = failure is NotFoundFailure
            ? l10n.groupsCodeNotFound
            : groupFailureMessage(l10n, failure);
      });
      _focusCodeSoon();
      return;
    }
    setState(() {
      _joining = false;
      _joined = group;
    });
    _focusTitleSoon();
  }

  void _viewGroup(SharedGroup group) {
    Navigator.of(context).pop();
    unawaited(widget.router.push<void>(AppRoutes.groupDetail(group.id)));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String?>(pendingJoinCodeProvider, (previous, next) {
      // Leave the code pending while joining or joined; the hub re-applies it.
      if (next == null || _joining || _joined != null) return;
      final pending = ref.read(pendingJoinCodeProvider.notifier).consume();
      if (pending == null) return;
      final code = _setCode(pending);
      if (code.isNotEmpty) {
        A11yAnnouncer.announce(
          context,
          AppLocalizations.of(context).groupsCodePrefilled(code),
        );
      }
    });

    final l10n = AppLocalizations.of(context);
    final joined = _joined;
    return PopScope(
      canPop: !_joining,
      child: SheetContainer(
        semanticTitle: joined == null
            ? l10n.groupsJoinTitle
            : l10n.groupsJoinedTitle(joined.name),
        child: joined == null
            ? _buildForm(context, l10n)
            : _buildJoined(context, l10n, joined),
      ),
    );
  }

  Widget _heading(BuildContext context, String text) {
    return Focus(
      focusNode: _titleFocus,
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(color: context.palette.foreground),
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context, AppLocalizations l10n) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _heading(context, l10n.groupsJoinTitle),
        const SizedBox(height: AppSpacing.lg),
        AppField(
          label: l10n.groupsInviteCodeLabel,
          required: true,
          controller: _code,
          focusNode: _codeFocus,
          errorText: _error,
          maxLength: _maxCodeLength,
          textCapitalization: TextCapitalization.characters,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: TextInputAction.done,
          inputFormatters: <TextInputFormatter>[_codeFormatter],
          onChanged: (_) => setState(() => _error = null),
          onSubmitted: (_) => _join(),
        ),
        const SizedBox(height: AppSpacing.md),
        SettingsToggleRow(
          title: l10n.groupsJoinAsViewer,
          subtitle: l10n.groupsJoinAsViewerHint,
          value: _asViewer,
          onChanged: _joining ? null : (v) => setState(() => _asViewer = v),
        ),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: l10n.groupsScanQr,
          kind: AppButtonKind.secondary,
          leading: AppIcons.qrScan,
          expand: true,
          onPressed: _joining ? null : _scan,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: l10n.groupsJoinAction,
          expand: true,
          loading: _joining,
          onPressed: _canJoin ? _join : null,
          disabledHint: l10n.groupsJoinDisabledHint,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: l10n.groupsCancel,
          kind: AppButtonKind.text,
          expand: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  Widget _buildJoined(
    BuildContext context,
    AppLocalizations l10n,
    SharedGroup group,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _heading(context, l10n.groupsJoinedTitle(group.name)),
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          label: l10n.groupsViewGroup,
          expand: true,
          onPressed: () => _viewGroup(group),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: l10n.groupsDone,
          kind: AppButtonKind.text,
          expand: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

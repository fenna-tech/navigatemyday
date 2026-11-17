import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:navigatemyday/app/app_routes.dart';
import 'package:navigatemyday/data/groups/models/group_models.dart';
import 'package:navigatemyday/features/groups/group_failure_message.dart';
import 'package:navigatemyday/features/groups/providers/groups_notifier.dart';
import 'package:navigatemyday/features/groups/widgets/group_invite_sheet.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/ui/app_button.dart';
import 'package:navigatemyday/ui/app_field.dart';
import 'package:navigatemyday/ui/app_status_kind.dart';
import 'package:navigatemyday/ui/app_toast.dart';
import 'package:navigatemyday/ui/sheet_container.dart';

/// Shows the Create group sheet (V-GR-4) and, after a successful create, its
/// "Group created" invite step (V-GR-5). Done opens the new group's detail.
Future<void> showCreateGroupSheet(BuildContext context) async {
  final router = GoRouter.of(context);
  final created = await showAppSheet<SharedGroup>(
    context,
    builder: (_) => const _CreateGroupSheet(),
  );
  if (created != null) {
    router.push(AppRoutes.groupDetail(created.id));
  }
}

class _CreateGroupSheet extends ConsumerStatefulWidget {
  const _CreateGroupSheet();

  @override
  ConsumerState<_CreateGroupSheet> createState() => _CreateGroupSheetState();
}

class _CreateGroupSheetState extends ConsumerState<_CreateGroupSheet> {
  final TextEditingController _name = TextEditingController();
  final FocusNode _nameFocus = FocusNode();
  final FocusNode _createdTitleFocus = FocusNode();

  bool _creating = false;
  String? _error;
  SharedGroup? _created;

  @override
  void initState() {
    super.initState();
    _name.addListener(_onNameChanged);
  }

  @override
  void dispose() {
    _name.dispose();
    _nameFocus.dispose();
    _createdTitleFocus.dispose();
    super.dispose();
  }

  void _onNameChanged() {
    if (_error != null && !_creating) _error = null;
    setState(() {});
  }

  bool get _canCreate => _name.text.trim().isNotEmpty && !_creating;

  Future<void> _create() async {
    if (!_canCreate) return;
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(groupsNotifierProvider.notifier);
    setState(() {
      _creating = true;
      _error = null;
    });
    final toast = ToastController.of(context);
    final result = await notifier.createGroup(_name.text.trim());
    if (!mounted) {
      if (result.group != null) {
        toast.show(kind: AppStatusKind.success, text: l10n.groupsCreatedTitle);
      }
      return;
    }
    final group = result.group;
    if (group != null) {
      setState(() {
        _creating = false;
        _created = group;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _createdTitleFocus.requestFocus();
      });
      return;
    }
    final failure = result.failure;
    setState(() {
      _creating = false;
      _error = failure == null ? null : groupFailureMessage(l10n, failure);
    });
    // The field was disabled while creating; put focus back on it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _nameFocus.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final created = _created;

    if (created != null) {
      return PopScope(
        canPop: !_creating,
        child: SheetContainer(
          semanticTitle: l10n.groupsCreatedTitle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Focus(
                focusNode: _createdTitleFocus,
                child: Semantics(
                  header: true,
                  child: Text(
                    l10n.groupsCreatedTitle,
                    style: AppTextStyles.sheetTitle(palette),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.groupsCreatedBody(created.name),
                style: TextStyle(color: palette.mutedForeground),
              ),
              const SizedBox(height: AppSpacing.lg),
              GroupInviteContent(group: created),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: l10n.groupsDone,
                expand: true,
                onPressed: () => Navigator.of(context).pop(created),
              ),
            ],
          ),
        ),
      );
    }

    final canCreate = _canCreate;
    return PopScope(
      canPop: !_creating,
      child: SheetContainer(
        semanticTitle: l10n.groupsCreateTitle,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.groupsCreateTitle,
                style: AppTextStyles.sheetTitle(palette),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppField(
              label: l10n.groupsNameLabel,
              required: true,
              autofocus: true,
              controller: _name,
              focusNode: _nameFocus,
              enabled: !_creating,
              errorText: _error,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _create(),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: l10n.groupsCreateAction,
              expand: true,
              loading: _creating,
              disabledHint: canCreate || _creating
                  ? null
                  : l10n.groupsCreateDisabledHint,
              onPressed: canCreate ? _create : null,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: l10n.groupsCancel,
              kind: AppButtonKind.text,
              expand: true,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

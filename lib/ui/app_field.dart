import 'package:flutter/material.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/app_pressable.dart';

/// v2 `field` (Figma 119:70). Text field with states empty / focused /
/// filled / error, optional label, clear button and loading spinner.
class AppField extends StatefulWidget {
  const AppField({
    super.key,
    this.label,
    this.hint,
    this.errorText,
    this.maxLength,
    this.controller,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
    this.loading = false,
    this.showClear = true,
    this.enabled = true,
    this.autofocus = false,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
  });

  final String? label;
  final String? hint;
  final String? errorText;
  final int? maxLength;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool loading;
  final bool showClear;
  final bool enabled;
  final bool autofocus;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;

  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  TextEditingController? _ownedController;
  FocusNode? _ownedFocus;

  TextEditingController get _controller =>
      widget.controller ?? (_ownedController ??= TextEditingController());
  FocusNode get _focus => widget.focusNode ?? (_ownedFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _controller.addListener(_rebuild);
    _focus.addListener(_rebuild);
  }

  @override
  void didUpdateWidget(AppField old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      (old.controller ?? _ownedController)?.removeListener(_rebuild);
      _controller.addListener(_rebuild);
    }
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _ownedFocus)?.removeListener(_rebuild);
      _focus.addListener(_rebuild);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_rebuild);
    _focus.removeListener(_rebuild);
    _ownedController?.dispose();
    _ownedFocus?.dispose();
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
    _focus.requestFocus();
  }

  OutlineInputBorder _border(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.lg),
    borderSide: BorderSide(color: color, width: width),
  );

  Widget? _trailing(BuildContext context) {
    final palette = context.palette;
    if (widget.loading) {
      return ExcludeSemantics(
        child: Center(
          widthFactor: 1,
          child: SizedBox(
            width: AppSizes.minTapTarget,
            height: AppSizes.minTapTarget,
            child: Center(
              child: SizedBox(
                width: AppSizes.spinner,
                height: AppSizes.spinner,
                child: CircularProgressIndicator(
                  strokeWidth: AppStroke.selected,
                  color: palette.primary,
                ),
              ),
            ),
          ),
        ),
      );
    }
    if (widget.showClear &&
        widget.enabled &&
        _controller.text.isNotEmpty &&
        _focus.hasFocus) {
      final l10n = AppLocalizations.of(context);
      return Semantics(
        button: true,
        label: l10n.uiClearText,
        onTap: _clear,
        excludeSemantics: true,
        child: SizedBox(
          width: AppSizes.minTapTarget,
          height: AppSizes.minTapTarget,
          child: AppPressable(
            onPressed: _clear,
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
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final hasError = widget.errorText != null;
    final label = widget.label;
    final trailing = _trailing(context);

    final field = Semantics(
      label: label ?? widget.hint,
      textField: true,
      excludeSemantics: false,
      child: TextField(
        controller: _controller,
        focusNode: _focus,
        enabled: widget.enabled,
        autofocus: widget.autofocus,
        maxLength: widget.maxLength,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        textCapitalization: widget.textCapitalization,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        cursorColor: palette.primary,
        style: TextStyle(fontSize: AppFontSize.body, color: palette.foreground),
        decoration: InputDecoration(
          isDense: false,
          filled: true,
          fillColor: palette.surface,
          hintText: widget.hint,
          hintStyle: TextStyle(
            fontSize: AppFontSize.body,
            color: palette.mutedForeground,
          ),
          counterText: '',
          contentPadding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          constraints: const BoxConstraints(minHeight: AppSizes.fieldHeight),
          suffixIcon: trailing,
          suffixIconConstraints: const BoxConstraints(
            minWidth: AppSizes.minTapTarget,
            minHeight: AppSizes.minTapTarget,
          ),
          border: _border(
            hasError ? palette.error : palette.border,
            hasError ? AppStroke.selected : AppStroke.hairline,
          ),
          enabledBorder: _border(
            hasError ? palette.error : palette.border,
            hasError ? AppStroke.selected : AppStroke.hairline,
          ),
          disabledBorder: _border(palette.border, AppStroke.hairline),
          focusedBorder: _border(
            hasError ? palette.error : palette.primary,
            AppStroke.selected,
          ),
        ),
      ),
    );

    return Opacity(
      opacity: widget.enabled ? 1 : AppOpacity.disabled,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (label != null) ...[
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
          ],
          field,
          if (hasError) ...[
            const SizedBox(height: AppSpacing.xs),
            Semantics(
              liveRegion: true,
              container: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                      widget.errorText!,
                      style: TextStyle(
                        fontSize: AppFontSize.subhead,
                        color: palette.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

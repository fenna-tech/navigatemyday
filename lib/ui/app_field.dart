import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:navigatemyday/l10n/app_localizations.dart';
import 'package:navigatemyday/theme/app_icons.dart';
import 'package:navigatemyday/theme/app_opacity.dart';
import 'package:navigatemyday/theme/app_radius.dart';
import 'package:navigatemyday/theme/app_sizes.dart';
import 'package:navigatemyday/theme/app_spacing.dart';
import 'package:navigatemyday/theme/app_stroke.dart';
import 'package:navigatemyday/theme/app_theme.dart';
import 'package:navigatemyday/theme/app_type_scale.dart';
import 'package:navigatemyday/ui/a11y_announcer.dart';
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
    this.semanticLabel,
    this.required = false,
    this.readOnly = false,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.inputFormatters,
    this.clearLabel,
    this.clearWhenUnfocused = false,
  }) : assert(
         label != null || semanticLabel != null,
         'AppField needs a label or a semanticLabel (never placeholder-only).',
       );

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

  /// Spoken label when it differs from the visible [label], or when there is
  /// no visible label.
  final String? semanticLabel;

  /// Shows a visible "Required" word in the label line and speaks
  /// ", required" after the label.
  final bool required;

  /// Focusable but not editable.
  final bool readOnly;
  final bool autocorrect;
  final bool enableSuggestions;
  final List<TextInputFormatter>? inputFormatters;

  /// Semantics label and tooltip of the built-in clear button. Defaults to
  /// the generic "Clear text" string when null.
  final String? clearLabel;

  /// When true the clear button shows whenever the field has text, not only
  /// while it is focused.
  final bool clearWhenUnfocused;

  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  TextEditingController? _ownedController;
  FocusNode? _ownedFocus;
  bool _atLimit = false;

  TextEditingController get _controller =>
      widget.controller ?? (_ownedController ??= TextEditingController());
  FocusNode get _focus => widget.focusNode ?? (_ownedFocus ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _controller.addListener(_rebuild);
    _focus.addListener(_rebuild);
    _atLimit = _isAtLimit();
  }

  bool _isAtLimit() {
    final max = widget.maxLength;
    return max != null && _controller.text.characters.length >= max;
  }

  @override
  void didUpdateWidget(AppField old) {
    super.didUpdateWidget(old);
    final error = widget.errorText;
    if (error != null && error != old.errorText) {
      A11yAnnouncer.announce(context, error, assertive: true);
    }
    if (old.controller != widget.controller) {
      (old.controller ?? _ownedController)?.removeListener(_rebuild);
      _controller.addListener(_rebuild);
    }
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _ownedFocus)?.removeListener(_rebuild);
      _focus.addListener(_rebuild);
    }
    // Resync silently; only a change of the text announces the limit.
    if (old.controller != widget.controller ||
        old.maxLength != widget.maxLength) {
      _atLimit = _isAtLimit();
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
    if (!mounted) return;
    final atLimit = _isAtLimit();
    if (atLimit && !_atLimit) {
      A11yAnnouncer.announce(
        context,
        AppLocalizations.of(context).uiCharacterLimitReached,
      );
    }
    _atLimit = atLimit;
    setState(() {});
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
      return Semantics(
        label: AppLocalizations.of(context).uiLoading,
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
        (widget.clearWhenUnfocused || _focus.hasFocus)) {
      final l10n = AppLocalizations.of(context);
      final clearLabel = widget.clearLabel ?? l10n.uiClearText;
      return Tooltip(
        message: clearLabel,
        excludeFromSemantics: true,
        child: Semantics(
          button: true,
          label: clearLabel,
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
        ),
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final hasError = widget.errorText != null;
    final l10n = AppLocalizations.of(context);
    final label = widget.label;
    final trailing = _trailing(context);
    final baseLabel = widget.semanticLabel ?? label!;
    final spokenLabel = widget.required
        ? l10n.uiRequiredLabel(baseLabel)
        : baseLabel;

    // The label and error merge into the TextField's own node (which already
    // appends the decoration hint to its label), so the field exposes exactly
    // one text-field node.
    final field = Semantics(
      label: spokenLabel,
      hint: widget.errorText,
      child: TextField(
        controller: _controller,
        focusNode: _focus,
        enabled: widget.enabled,
        autofocus: widget.autofocus,
        readOnly: widget.readOnly,
        autocorrect: widget.autocorrect,
        enableSuggestions: widget.enableSuggestions,
        inputFormatters: widget.inputFormatters,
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
            hasError ? palette.error : palette.borderStrong,
            hasError ? AppStroke.selected : AppStroke.hairline,
          ),
          enabledBorder: _border(
            hasError ? palette.error : palette.borderStrong,
            hasError ? AppStroke.selected : AppStroke.hairline,
          ),
          disabledBorder: _border(palette.borderStrong, AppStroke.hairline),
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
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: AppFontSize.subhead,
                        fontWeight: FontWeight.w600,
                        color: palette.foreground,
                      ),
                    ),
                  ),
                  if (widget.required) ...[
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      l10n.uiRequired,
                      style: TextStyle(
                        fontSize: AppFontSize.caption,
                        color: palette.mutedForeground,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          field,
          if (hasError) ...[
            const SizedBox(height: AppSpacing.xs),
            ExcludeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    AppIcons.error.fill,
                    size: AppSizes.iconSm,
                    color: palette.error,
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

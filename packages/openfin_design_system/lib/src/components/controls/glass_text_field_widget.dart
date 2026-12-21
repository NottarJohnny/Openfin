import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/openfin_focus_tokens.dart';
import '../../tokens/openfin_motion.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';

/// Reusable, **zero-blur** Glass text input field supporting labels, hints,
/// helper/error diagnostics, optional leading icon, and an accessible password
/// visibility toggle.
///
/// Strictly omits `BackdropFilter` so scrolling forms maintain 60/120fps frame
/// pacing and respect Openfin's `<= 2` active blur-layer budget.
final class GlassTextFieldWidget extends StatefulWidget {
  /// Creates a [GlassTextFieldWidget].
  const GlassTextFieldWidget({
    required this.label,
    this.controller,
    this.hintText,
    this.helperText,
    this.errorText,
    this.prefixIcon,
    this.obscureText = false,
    this.showPasswordTooltip,
    this.hidePasswordTooltip,
    this.keyboardType,
    this.textInputAction,
    this.minLines,
    this.maxLines = 1,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.enabled = true,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
    super.key,
  });

  /// Focused rim border width highlighting active keyboard input.
  static const double _focusedBorderWidth = 1.5;

  /// Localized field label rendered above the text input.
  final String label;

  /// Optional controller managing the text input value.
  final TextEditingController? controller;

  /// Optional localized placeholder hint displayed when the field is empty.
  final String? hintText;

  /// Optional localized helper guidance displayed beneath the input when
  /// [errorText] is `null`.
  final String? helperText;

  /// Optional localized inline validation error message.
  final String? errorText;

  /// Optional leading icon rendered inside the input container.
  final IconData? prefixIcon;

  /// Masks typed characters (for example passwords) and enables the optional
  /// reveal/hide toggle when `true`.
  final bool obscureText;

  /// Localized accessibility tooltip shown when password characters are hidden.
  final String? showPasswordTooltip;

  /// Localized accessibility tooltip shown when password characters are visible.
  final String? hidePasswordTooltip;

  /// Soft keyboard layout hint.
  final TextInputType? keyboardType;

  /// Soft keyboard action button hint.
  final TextInputAction? textInputAction;

  /// Optional minimum visible line count for multiline text fields (ignored
  /// when [obscureText] is `true`).
  final int? minLines;

  /// Maximum visible line count (`1` by default; forced to `1` when
  /// [obscureText] is `true`).
  final int? maxLines;

  /// Enables platform autocorrect when `true`.
  final bool autocorrect;

  /// Enables platform keyboard suggestions when `true`.
  final bool enableSuggestions;

  /// Enables or disables editing.
  final bool enabled;

  /// Optional platform autofill hints (for example username or password).
  final Iterable<String>? autofillHints;

  /// Callback invoked whenever the field text changes.
  final ValueChanged<String>? onChanged;

  /// Callback invoked when the user submits from the keyboard.
  final ValueChanged<String>? onSubmitted;

  @override
  State<GlassTextFieldWidget> createState() => _GlassTextFieldWidgetState();
}

final class _GlassTextFieldWidgetState extends State<GlassTextFieldWidget> {
  bool _isObscureTextVisible = false;

  @override
  void didUpdateWidget(covariant GlassTextFieldWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.obscureText && _isObscureTextVisible) {
      _isObscureTextVisible = false;
    }
  }

  void _toggleObscureVisibility() {
    setState(() {
      _isObscureTextVisible = !_isObscureTextVisible;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
    final bool isReducedTransparencyActive =
        context.isReducedTransparencyActive;

    final Color fillColor = glassTheme.subtleSurface.resolveFillColor(
      isReducedTransparencyActive: isReducedTransparencyActive,
    );
    final Color borderColor = glassTheme.subtleSurface.resolveBorderColor(
      isReducedTransparencyActive: isReducedTransparencyActive,
    );
    final bool hasError =
        widget.errorText != null && widget.errorText!.trim().isNotEmpty;
    final bool effectiveObscureText =
        widget.obscureText && !_isObscureTextVisible;
    final int? effectiveMinLines = widget.obscureText ? null : widget.minLines;
    final int? effectiveMaxLines = widget.obscureText ? 1 : widget.maxLines;

    final double effectiveFocusedBorderWidth = context.isTvFormFactor
        ? OpenfinSpacing.focusRingWidth
        : GlassTextFieldWidget._focusedBorderWidth;

    final OutlineInputBorder defaultBorder = OutlineInputBorder(
      borderRadius: OpenfinRadius.medium,
      borderSide: BorderSide(color: hasError ? colorScheme.error : borderColor),
    );

    final OutlineInputBorder focusedBorder = OutlineInputBorder(
      borderRadius: OpenfinRadius.medium,
      borderSide: BorderSide(
        color: hasError ? colorScheme.error : colorScheme.primary,
        width: effectiveFocusedBorderWidth,
      ),
    );

    final OutlineInputBorder errorBorder = OutlineInputBorder(
      borderRadius: OpenfinRadius.medium,
      borderSide: BorderSide(
        color: colorScheme.error,
        width: effectiveFocusedBorderWidth,
      ),
    );

    final Widget? suffixIconWidget = widget.obscureText
        ? IconButton(
            onPressed: widget.enabled ? _toggleObscureVisibility : null,
            tooltip: _isObscureTextVisible
                ? widget.hidePasswordTooltip
                : widget.showPasswordTooltip,
            icon: Icon(
              _isObscureTextVisible
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: OpenfinSpacing.standardIconSize,
              color: colorScheme.onSurfaceVariant,
            ),
          )
        : null;

    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (bool isFocused) {
        if (!isFocused || !context.isTvFormFactor) {
          return;
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || Scrollable.maybeOf(context) == null) {
            return;
          }
          unawaited(
            Scrollable.ensureVisible(
              context,
              alignment: OpenfinFocusTokens.ensureVisibleAlignment,
              duration: context.isReducedMotionActive
                  ? OpenfinMotion.instant
                  : OpenfinFocusTokens.ensureVisibleDuration,
              curve: OpenfinMotion.standardCurve,
            ),
          );
        });
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            widget.label,
            style: textTheme.labelLarge?.copyWith(color: colorScheme.onSurface),
          ),
          const SizedBox(height: OpenfinSpacing.extraSmall),
          TextField(
            controller: widget.controller,
            obscureText: effectiveObscureText,
            minLines: effectiveMinLines,
            maxLines: effectiveMaxLines,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            autocorrect: widget.autocorrect,
            enableSuggestions: widget.enableSuggestions,
            enabled: widget.enabled,
            autofillHints: widget.autofillHints,
            onChanged: widget.onChanged,
            onSubmitted: widget.onSubmitted,
            style: textTheme.bodyLarge?.copyWith(color: colorScheme.onSurface),
            decoration: InputDecoration(
              filled: true,
              fillColor: fillColor,
              hintText: widget.hintText,
              hintStyle: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              helperText: hasError ? null : widget.helperText,
              helperMaxLines: 3,
              helperStyle: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              errorText: hasError ? widget.errorText : null,
              errorMaxLines: 3,
              errorStyle: textTheme.bodySmall?.copyWith(
                color: colorScheme.error,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: OpenfinSpacing.medium,
                vertical: OpenfinSpacing.small,
              ),
              prefixIcon: widget.prefixIcon != null
                  ? Icon(
                      widget.prefixIcon,
                      size: OpenfinSpacing.standardIconSize,
                      color: colorScheme.onSurfaceVariant,
                    )
                  : null,
              suffixIcon: suffixIconWidget,
              border: defaultBorder,
              enabledBorder: defaultBorder,
              disabledBorder: defaultBorder,
              focusedBorder: focusedBorder,
              errorBorder: errorBorder,
              focusedErrorBorder: errorBorder,
            ),
          ),
        ],
      ),
    );
  }
}

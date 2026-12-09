import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/glass_button_variant.dart';
import '../../tokens/glass_status_tone.dart';
import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_spacing.dart';
import '../controls/glass_action_button_widget.dart';
import '../feedback/glass_status_badge_widget.dart';
import '../surfaces/glass_surface_widget.dart';

/// Isolation boundary wrapping every Level-1 module root and Level-2 UI slot
/// section so a runtime build exception never crashes the Floating Glass Dock,
/// sibling sections, or unrelated modules.
///
/// ### Recovery & GPU Blur Behavior
/// - Executes [builder] synchronously inside a `try / catch` guard. When an
///   exception is thrown, logs it via [onError] (or `FlutterError.reportError`)
///   and renders a compact, zero-blur (`GlassSurfaceLevel.subtle`,
///   `enableBlur: false`) Glass fallback card naming [moduleName] with a
///   localized **Retry** button.
/// - Tapping **Retry** increments the internal attempt counter and rebuilds
///   [builder] cleanly so transient errors recover without restarting the app.
final class ModuleErrorBoundaryWidget extends StatefulWidget {
  /// Creates a [ModuleErrorBoundaryWidget].
  const ModuleErrorBoundaryWidget({
    required this.moduleId,
    required this.moduleName,
    required this.fallbackTitle,
    required this.fallbackMessage,
    required this.retryLabel,
    required this.builder,
    this.onError,
    super.key,
  });

  /// Stable machine-readable identifier of the guarded module or section.
  final String moduleId;

  /// Localized display name of the guarded module or section shown in the
  /// fallback card.
  final String moduleName;

  /// Localized heading displayed when [builder] throws an error.
  final String fallbackTitle;

  /// Localized explanation displayed beneath [fallbackTitle].
  final String fallbackMessage;

  /// Localized label for the Retry action button.
  final String retryLabel;

  /// Builder producing the guarded module or section widget subtree.
  final WidgetBuilder builder;

  /// Optional observer invoked whenever [builder] throws an uncaught error.
  final void Function(String moduleId, Object error, StackTrace stackTrace)?
  onError;

  @override
  State<ModuleErrorBoundaryWidget> createState() =>
      _ModuleErrorBoundaryWidgetState();
}

final class _ModuleErrorBoundaryWidgetState
    extends State<ModuleErrorBoundaryWidget> {
  int _retryAttempt = 0;
  Object? _lastReportedError;

  void _handleRetryPressed() {
    setState(() {
      _retryAttempt++;
      _lastReportedError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    try {
      return KeyedSubtree(
        key: ValueKey<String>('${widget.moduleId}_attempt_$_retryAttempt'),
        child: widget.builder(context),
      );
    } on Object catch (caughtError, stackTrace) {
      // Report each distinct failure once per retry attempt so rebuilds of
      // ancestor widgets do not spam error logs.
      if (!identical(_lastReportedError, caughtError)) {
        _lastReportedError = caughtError;
        final void Function(String, Object, StackTrace)? customHandler =
            widget.onError;
        if (customHandler != null) {
          customHandler(widget.moduleId, caughtError, stackTrace);
        } else {
          FlutterError.reportError(
            FlutterErrorDetails(
              exception: caughtError,
              stack: stackTrace,
              library: 'openfin_design_system',
              context: ErrorDescription(
                'while building Openfin module/section "${widget.moduleId}"',
              ),
            ),
          );
        }
      }

      final ColorScheme colorScheme = Theme.of(context).colorScheme;
      final TextTheme textTheme = Theme.of(context).textTheme;
      final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
      final Color dangerColor = glassTheme.resolveStatusColor(
        tone: GlassStatusTone.danger,
        colorScheme: colorScheme,
      );

      return Semantics(
        container: true,
        label: '${widget.fallbackTitle}: ${widget.moduleName}',
        child: GlassSurfaceWidget(
          key: ValueKey<String>('module_error_fallback_${widget.moduleId}'),
          level: GlassSurfaceLevel.subtle,
          enableBlur: false,
          tintColor: dangerColor,
          borderColorOverride: dangerColor,
          padding: const EdgeInsets.all(OpenfinSpacing.medium),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    Icons.error_outline_rounded,
                    size: OpenfinSpacing.standardIconSize,
                    color: dangerColor,
                  ),
                  const SizedBox(width: OpenfinSpacing.small),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          widget.fallbackTitle,
                          style: textTheme.titleMedium?.copyWith(
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: OpenfinSpacing.extraExtraSmall),
                        GlassStatusBadgeWidget(
                          label: widget.moduleName,
                          tone: GlassStatusTone.danger,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: OpenfinSpacing.small),
              Text(
                widget.fallbackMessage,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: OpenfinSpacing.medium),
              Align(
                alignment: Alignment.centerRight,
                child: GlassActionButtonWidget(
                  key: ValueKey<String>(
                    'module_error_retry_${widget.moduleId}',
                  ),
                  label: widget.retryLabel,
                  icon: Icons.refresh_rounded,
                  variant: GlassButtonVariant.secondary,
                  onPressed: _handleRetryPressed,
                ),
              ),
            ],
          ),
        ),
      );
    }
  }
}

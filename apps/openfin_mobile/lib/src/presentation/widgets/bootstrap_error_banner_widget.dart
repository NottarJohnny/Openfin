import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../l10n/generated/openfin_mobile_localizations.dart';
import '../../l10n/openfin_error_message_resolver.dart';
import '../../theme/openfin_mobile_radius.dart';
import '../../theme/openfin_mobile_spacing.dart';

/// Accessible, non-blocking error banner that displays a localized
/// [OpenfinError] message with an optional dismiss action.
final class BootstrapErrorBannerWidget extends StatelessWidget {
  /// Creates a [BootstrapErrorBannerWidget].
  const BootstrapErrorBannerWidget({
    required this.error,
    this.onDismiss,
    super.key,
  });

  /// Structured core error to present using localized end-user copy.
  final OpenfinError error;

  /// Optional callback invoked when the user dismisses this banner.
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final ThemeData themeData = Theme.of(context);
    final ColorScheme colorScheme = themeData.colorScheme;
    final OpenfinMobileLocalizations localizations =
        OpenfinMobileLocalizations.of(context);
    final String localizedMessage = OpenfinErrorMessageResolver.resolve(
      localizations: localizations,
      error: error,
    );

    return Semantics(
      liveRegion: true,
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colorScheme.errorContainer,
          borderRadius: OpenfinMobileRadius.medium,
          border: Border.all(
            color: colorScheme.error,
            // Explicitly reference the centralized hairline token instead of
            // relying on Border.all's implicit default width.
            // ignore: avoid_redundant_argument_values
            width: OpenfinMobileSpacing.hairlineBorderWidth,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(OpenfinMobileSpacing.regular),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                Icons.error_outline_rounded,
                color: colorScheme.onErrorContainer,
                size: OpenfinMobileSpacing.standardIconSize,
              ),
              const SizedBox(width: OpenfinMobileSpacing.medium),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      localizations.errorBannerTitle,
                      style: themeData.textTheme.titleSmall?.copyWith(
                        color: colorScheme.onErrorContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: OpenfinMobileSpacing.extraSmall),
                    Text(
                      localizedMessage,
                      style: themeData.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onErrorContainer,
                      ),
                    ),
                  ],
                ),
              ),
              if (onDismiss != null) ...<Widget>[
                const SizedBox(width: OpenfinMobileSpacing.small),
                TextButton(
                  onPressed: onDismiss,
                  style: TextButton.styleFrom(
                    foregroundColor: colorScheme.onErrorContainer,
                  ),
                  child: Text(localizations.errorBannerDismissButton),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

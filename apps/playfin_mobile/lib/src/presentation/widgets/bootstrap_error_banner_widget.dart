import 'package:material_ui/material_ui.dart';
import 'package:playfin_core/playfin_core.dart';

import '../../l10n/generated/playfin_mobile_localizations.dart';
import '../../l10n/playfin_error_message_resolver.dart';
import '../../theme/playfin_mobile_radius.dart';
import '../../theme/playfin_mobile_spacing.dart';

/// Accessible, non-blocking error banner that displays a localized
/// [PlayfinError] message with an optional dismiss action.
final class BootstrapErrorBannerWidget extends StatelessWidget {
  /// Creates a [BootstrapErrorBannerWidget].
  const BootstrapErrorBannerWidget({
    required this.error,
    this.onDismiss,
    super.key,
  });

  /// Structured core error to present using localized end-user copy.
  final PlayfinError error;

  /// Optional callback invoked when the user dismisses this banner.
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final ThemeData themeData = Theme.of(context);
    final ColorScheme colorScheme = themeData.colorScheme;
    final PlayfinMobileLocalizations localizations =
        PlayfinMobileLocalizations.of(context);
    final String localizedMessage = PlayfinErrorMessageResolver.resolve(
      localizations: localizations,
      error: error,
    );

    return Semantics(
      liveRegion: true,
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colorScheme.errorContainer,
          borderRadius: PlayfinMobileRadius.medium,
          border: Border.all(
            color: colorScheme.error,
            // Explicitly reference the centralized hairline token instead of
            // relying on Border.all's implicit default width.
            // ignore: avoid_redundant_argument_values
            width: PlayfinMobileSpacing.hairlineBorderWidth,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(PlayfinMobileSpacing.regular),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                Icons.error_outline_rounded,
                color: colorScheme.onErrorContainer,
                size: PlayfinMobileSpacing.standardIconSize,
              ),
              const SizedBox(width: PlayfinMobileSpacing.medium),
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
                    const SizedBox(height: PlayfinMobileSpacing.extraSmall),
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
                const SizedBox(width: PlayfinMobileSpacing.small),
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

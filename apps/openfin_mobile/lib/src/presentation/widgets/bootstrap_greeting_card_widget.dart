import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../l10n/generated/openfin_mobile_localizations.dart';
import '../../theme/openfin_mobile_radius.dart';
import '../../theme/openfin_mobile_spacing.dart';
import 'accent_role_preview_row_widget.dart';

/// Displays Openfin's localized Hello World greeting resolved from
/// `openfin_core`, active locale/fallback indicators, and the live 3-role
/// accent preview row.
final class BootstrapGreetingCardWidget extends StatelessWidget {
  /// Creates a [BootstrapGreetingCardWidget].
  const BootstrapGreetingCardWidget({
    required this.accentPalette,
    this.greeting,
    this.isLoading = false,
    super.key,
  });

  /// Registered Flutter asset path for Openfin's official brand icon displayed
  /// in the greeting header.
  static const String _openfinIconAssetPath = 'assets/icons/openfin_icon.png';

  /// Active 3-role accent palette displayed in the preview row.
  final OpenfinAccentPalette accentPalette;

  /// Resolved greeting payload from `openfin_core`, or `null` while loading
  /// or if greeting retrieval failed.
  final BootstrapGreeting? greeting;

  /// Indicates whether the greeting request is currently loading.
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final ThemeData themeData = Theme.of(context);
    final ColorScheme colorScheme = themeData.colorScheme;
    final OpenfinMobileLocalizations localizations =
        OpenfinMobileLocalizations.of(context);

    final String applicationName =
        greeting?.applicationName ?? localizations.appTitle;
    final String corePackageName =
        greeting?.corePackageName ??
        LocalBootstrapGreetingService.corePackageIdentifier;
    final String resolvedLocaleCode =
        greeting?.resolvedLocaleCode ??
        LocalBootstrapGreetingService.fallbackLocaleCode;
    final bool isFallbackLocale = greeting?.isFallbackLocale ?? false;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(OpenfinMobileSpacing.large),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                ClipRRect(
                  borderRadius: OpenfinMobileRadius.medium,
                  child: Image.asset(
                    _openfinIconAssetPath,
                    width: OpenfinMobileSpacing.brandIconSize,
                    height: OpenfinMobileSpacing.brandIconSize,
                    fit: BoxFit.cover,
                    semanticLabel: localizations.appTitle,
                  ),
                ),
                const SizedBox(width: OpenfinMobileSpacing.medium),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: OpenfinMobileSpacing.small,
                        runSpacing: OpenfinMobileSpacing.small,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer,
                              borderRadius: OpenfinMobileRadius.small,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: OpenfinMobileSpacing.medium,
                                vertical: OpenfinMobileSpacing.extraSmall,
                              ),
                              child: Text(
                                localizations.bootstrapGreetingLocaleBadge(
                                  resolvedLocaleCode.toUpperCase(),
                                ),
                                style: themeData.textTheme.labelMedium
                                    ?.copyWith(
                                      color: colorScheme.onPrimaryContainer,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ),
                          ),
                          if (isLoading)
                            SizedBox(
                              width: OpenfinMobileSpacing.compactIconSize,
                              height: OpenfinMobileSpacing.compactIconSize,
                              child: CircularProgressIndicator(
                                strokeWidth:
                                    OpenfinMobileSpacing.activeBorderWidth,
                                semanticsLabel:
                                    localizations.bootstrapGreetingLoadingLabel,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: OpenfinMobileSpacing.small),
                      Text(
                        localizations.bootstrapGreetingHeadline(
                          applicationName,
                        ),
                        style: themeData.textTheme.headlineMedium?.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: OpenfinMobileSpacing.medium),
            Text(
              localizations.bootstrapGreetingSubtitle(corePackageName),
              style: themeData.textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (isFallbackLocale) ...<Widget>[
              const SizedBox(height: OpenfinMobileSpacing.medium),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colorScheme.tertiaryContainer,
                  borderRadius: OpenfinMobileRadius.small,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(OpenfinMobileSpacing.medium),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(
                        Icons.translate_rounded,
                        size: OpenfinMobileSpacing.compactIconSize,
                        color: colorScheme.onTertiaryContainer,
                      ),
                      const SizedBox(width: OpenfinMobileSpacing.small),
                      Expanded(
                        child: Text(
                          localizations.bootstrapGreetingFallbackNotice,
                          style: themeData.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onTertiaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: OpenfinMobileSpacing.regular),
            AccentRolePreviewRowWidget(accentPalette: accentPalette),
          ],
        ),
      ),
    );
  }
}

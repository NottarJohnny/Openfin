import 'package:material_ui/material_ui.dart';
import 'package:playfin_core/playfin_core.dart';

import '../../l10n/generated/playfin_mobile_localizations.dart';
import '../../theme/playfin_mobile_radius.dart';
import '../../theme/playfin_mobile_spacing.dart';
import 'accent_role_preview_row_widget.dart';

/// Displays Playfin's localized Hello World greeting resolved from
/// `playfin_core`, active locale/fallback indicators, and the live 3-role
/// accent preview row.
final class BootstrapGreetingCardWidget extends StatelessWidget {
  /// Creates a [BootstrapGreetingCardWidget].
  const BootstrapGreetingCardWidget({
    required this.accentPalette,
    this.greeting,
    this.isLoading = false,
    super.key,
  });

  /// Registered Flutter asset path for Playfin's official brand icon displayed
  /// in the greeting header.
  static const String _playfinIconAssetPath = 'assets/icons/playfin_icon.png';

  /// Active 3-role accent palette displayed in the preview row.
  final PlayfinAccentPalette accentPalette;

  /// Resolved greeting payload from `playfin_core`, or `null` while loading
  /// or if greeting retrieval failed.
  final BootstrapGreeting? greeting;

  /// Indicates whether the greeting request is currently loading.
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final ThemeData themeData = Theme.of(context);
    final ColorScheme colorScheme = themeData.colorScheme;
    final PlayfinMobileLocalizations localizations =
        PlayfinMobileLocalizations.of(context);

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
        padding: const EdgeInsets.all(PlayfinMobileSpacing.large),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                ClipRRect(
                  borderRadius: PlayfinMobileRadius.medium,
                  child: Image.asset(
                    _playfinIconAssetPath,
                    width: PlayfinMobileSpacing.brandIconSize,
                    height: PlayfinMobileSpacing.brandIconSize,
                    fit: BoxFit.cover,
                    semanticLabel: localizations.appTitle,
                  ),
                ),
                const SizedBox(width: PlayfinMobileSpacing.medium),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: PlayfinMobileSpacing.small,
                        runSpacing: PlayfinMobileSpacing.small,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer,
                              borderRadius: PlayfinMobileRadius.small,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: PlayfinMobileSpacing.medium,
                                vertical: PlayfinMobileSpacing.extraSmall,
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
                              width: PlayfinMobileSpacing.compactIconSize,
                              height: PlayfinMobileSpacing.compactIconSize,
                              child: CircularProgressIndicator(
                                strokeWidth:
                                    PlayfinMobileSpacing.activeBorderWidth,
                                semanticsLabel:
                                    localizations.bootstrapGreetingLoadingLabel,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: PlayfinMobileSpacing.small),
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
            const SizedBox(height: PlayfinMobileSpacing.medium),
            Text(
              localizations.bootstrapGreetingSubtitle(corePackageName),
              style: themeData.textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (isFallbackLocale) ...<Widget>[
              const SizedBox(height: PlayfinMobileSpacing.medium),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colorScheme.tertiaryContainer,
                  borderRadius: PlayfinMobileRadius.small,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(PlayfinMobileSpacing.medium),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(
                        Icons.translate_rounded,
                        size: PlayfinMobileSpacing.compactIconSize,
                        color: colorScheme.onTertiaryContainer,
                      ),
                      const SizedBox(width: PlayfinMobileSpacing.small),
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
            const SizedBox(height: PlayfinMobileSpacing.regular),
            AccentRolePreviewRowWidget(accentPalette: accentPalette),
          ],
        ),
      ),
    );
  }
}

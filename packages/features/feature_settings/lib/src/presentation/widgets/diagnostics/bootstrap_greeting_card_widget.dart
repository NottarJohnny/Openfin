import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../../l10n/settings_error_message_resolver.dart';
import '../../providers/bootstrap/bootstrap_greeting_provider.dart';

/// Zero-blur Glass summary card displaying the live `openfin_core`
/// [BootstrapGreeting], normalized locale badge, and optional unsupported
/// device locale fallback notice.
final class BootstrapGreetingCardWidget extends ConsumerWidget {
  /// Creates a [BootstrapGreetingCardWidget].
  const BootstrapGreetingCardWidget({
    required this.requestedLocaleTag,
    super.key,
  });

  /// Single-occurrence circular icon medallion diameter in the diagnostics
  /// greeting card.
  static const double _brandMedallionSize = 52.0;

  /// Originally requested OS or overridden locale tag evaluated by
  /// `openfin_core`.
  final String requestedLocaleTag;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final AsyncValue<ObjectResult<BootstrapGreeting>> greetingAsync = ref.watch(
      bootstrapGreetingProvider(requestedLocaleTag),
    );
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return greetingAsync.when(
      loading: () => GlassSurfaceWidget(
        level: GlassSurfaceLevel.subtle,
        enableBlur: false,
        padding: const EdgeInsets.all(OpenfinSpacing.medium),
        child: Semantics(
          label: localizations.bootstrapGreetingLoadingLabel,
          child: const Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (Object errorObject, StackTrace stackTrace) =>
          GlassNoticeBannerWidget(
            title: localizations.errorBannerTitle,
            message: localizations.errorUnexpected,
            tone: GlassStatusTone.danger,
            icon: Icons.error_outline_rounded,
          ),
      data: (ObjectResult<BootstrapGreeting> greetingResult) {
        final BootstrapGreeting? greeting = greetingResult.data;
        if (greetingResult.isFailure || greeting == null) {
          final String localizedError = greetingResult.error != null
              ? SettingsErrorMessageResolver.resolve(
                  localizations: localizations,
                  error: greetingResult.error!,
                )
              : localizations.errorUnexpected;
          return GlassNoticeBannerWidget(
            title: localizations.errorBannerTitle,
            message: localizedError,
            tone: GlassStatusTone.danger,
            icon: Icons.error_outline_rounded,
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            GlassSurfaceWidget(
              level: GlassSurfaceLevel.subtle,
              enableBlur: false,
              padding: const EdgeInsets.all(OpenfinSpacing.medium),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  GlassSurfaceWidget(
                    level: GlassSurfaceLevel.subtle,
                    enableBlur: false,
                    borderRadius: OpenfinRadius.medium,
                    tintColor: colorScheme.primary,
                    child: SizedBox(
                      width: _brandMedallionSize,
                      height: _brandMedallionSize,
                      child: Icon(
                        Icons.movie_filter_rounded,
                        size: OpenfinSpacing.standardIconSize,
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: OpenfinSpacing.small),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          localizations.bootstrapGreetingHeadline(
                            greeting.applicationName,
                          ),
                          style: textTheme.headlineSmall,
                        ),
                        const SizedBox(height: OpenfinSpacing.extraExtraSmall),
                        Text(
                          localizations.bootstrapGreetingSubtitle(
                            greeting.corePackageName,
                          ),
                          style: textTheme.bodyMedium,
                        ),
                        const SizedBox(height: OpenfinSpacing.extraSmall),
                        GlassStatusBadgeWidget(
                          label: localizations.bootstrapGreetingLocaleBadge(
                            greeting.resolvedLocaleCode.toUpperCase(),
                          ),
                          tone: GlassStatusTone.primary,
                          icon: Icons.translate_rounded,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (greeting.isFallbackLocale) ...<Widget>[
              const SizedBox(height: OpenfinSpacing.small),
              GlassNoticeBannerWidget(
                title: localizations.bootstrapGreetingFallbackTitle,
                message: localizations.bootstrapGreetingFallbackNotice,
                tone: GlassStatusTone.warning,
                icon: Icons.language_rounded,
              ),
            ],
          ],
        );
      },
    );
  }
}

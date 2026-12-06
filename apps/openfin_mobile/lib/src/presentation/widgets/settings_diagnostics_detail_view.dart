import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../l10n/generated/openfin_mobile_localizations.dart';
import '../../l10n/openfin_error_message_resolver.dart';
import '../providers/bootstrap_greeting_provider.dart';

/// Settings Detail view displaying Openfin's brand icon, live `openfin_core`
/// greeting, active locale & unsupported-locale fallback notice, current
/// [OpenfinBreakpoint] & transparency status readouts, and a live
/// [GlassEmptyStateWidget] preview.
final class SettingsDiagnosticsDetailView extends ConsumerWidget {
  /// Creates a [SettingsDiagnosticsDetailView].
  const SettingsDiagnosticsDetailView({
    required this.requestedLocaleTag,
    super.key,
  });

  /// Canonical bundled mobile brand icon asset path.
  static const String _brandIconAssetPath = 'assets/icons/openfin_icon.png';

  /// Single-occurrence brand icon display size inside the diagnostics header.
  static const double _brandIconSize = 52.0;

  /// Originally requested OS or overridden locale tag evaluated by
  /// `openfin_core`.
  final String requestedLocaleTag;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final OpenfinMobileLocalizations localizations =
        OpenfinMobileLocalizations.of(context);
    final AsyncValue<ObjectResult<BootstrapGreeting>> greetingAsync = ref.watch(
      bootstrapGreetingProvider(requestedLocaleTag),
    );
    final OpenfinBreakpoint activeBreakpoint = context.openfinBreakpoint;
    final bool isOsHighContrastActive = context.isOsHighContrastActive;
    final bool isUserReducedTransparency =
        context.openfinGlassTheme.isReducedTransparencyEnabled;
    final double bottomDockInset = context.openfinDockBottomInset;

    final String breakpointLabel = switch (activeBreakpoint) {
      OpenfinBreakpoint.compact => localizations.diagnosticsBreakpointCompact,
      OpenfinBreakpoint.medium => localizations.diagnosticsBreakpointMedium,
      OpenfinBreakpoint.expanded => localizations.diagnosticsBreakpointExpanded,
    };
    final String transparencyModeLabel = isOsHighContrastActive
        ? localizations.diagnosticsTransparencyReducedOs
        : isUserReducedTransparency
        ? localizations.diagnosticsTransparencyReducedUser
        : localizations.diagnosticsTransparencyLiquidGlass;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        OpenfinSpacing.medium,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium + bottomDockInset,
      ),
      children: <Widget>[
        _buildGreetingSummaryCard(
          context: context,
          localizations: localizations,
          greetingAsync: greetingAsync,
        ),
        const SizedBox(height: OpenfinSpacing.large),
        GlassSectionHeaderWidget(
          title: localizations.diagnosticsRuntimeSectionTitle,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        Wrap(
          spacing: OpenfinSpacing.extraSmall,
          runSpacing: OpenfinSpacing.extraSmall,
          children: <Widget>[
            GlassStatusBadgeWidget(
              label: localizations.diagnosticsBreakpointLabel(breakpointLabel),
              tone: GlassStatusTone.info,
              icon: Icons.devices_rounded,
            ),
            GlassStatusBadgeWidget(
              label: transparencyModeLabel,
              tone: (isOsHighContrastActive || isUserReducedTransparency)
                  ? GlassStatusTone.warning
                  : GlassStatusTone.positive,
              icon: Icons.blur_on_rounded,
            ),
          ],
        ),
        const SizedBox(height: OpenfinSpacing.extraLarge),
        GlassSectionHeaderWidget(
          title: localizations.emptyStatePreviewSectionTitle,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassEmptyStateWidget(
          icon: Icons.dns_outlined,
          title: localizations.emptyStatePreviewTitle,
          message: localizations.emptyStatePreviewMessage,
        ),
      ],
    );
  }

  Widget _buildGreetingSummaryCard({
    required BuildContext context,
    required OpenfinMobileLocalizations localizations,
    required AsyncValue<ObjectResult<BootstrapGreeting>> greetingAsync,
  }) {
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
              ? OpenfinErrorMessageResolver.resolve(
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
                  ClipRRect(
                    borderRadius: OpenfinRadius.medium,
                    child: Image.asset(
                      _brandIconAssetPath,
                      width: _brandIconSize,
                      height: _brandIconSize,
                      fit: BoxFit.cover,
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

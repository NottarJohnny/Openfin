import 'package:openfin_core/openfin_core.dart';

/// Module manifest registering `feature_player` inside Openfin's
/// `ModuleRegistry`.
///
/// Contributes:
/// - Top-level fullscreen route `/player` (no Floating Glass Dock destination)
///   gated by `capability.player.enabled` and requiring
///   [IntegrationType.jellyfin].
/// - Four dependent permanent capability flags:
///   - `player.feature.skip_segments`
///   - `player.feature.autoplay_next_episode`
///   - `player.feature.cast`
///   - `player.feature.cast_vpn_relay`
abstract final class PlayerModuleManifest {
  /// Semantic version of the Video Player module.
  static const String moduleVersion = '0.1.0';

  /// Builds the canonical [OpenfinModuleDescriptor] for `feature_player`.
  static OpenfinModuleDescriptor buildDescriptor() {
    return OpenfinModuleDescriptor(
      id: ModuleIds.player,
      version: moduleVersion,
      featureFlagId: FeatureFlagIds.capabilityPlayerEnabled,
      routePath: OpenfinRoutePaths.player,
      requiredIntegrations: const <IntegrationType>{IntegrationType.jellyfin},
      featureFlags: <FeatureFlagDefinition>[
        FeatureFlagDefinition(
          id: FeatureFlagIds.capabilityPlayerEnabled,
          scope: FeatureFlagScope.capability,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagCapabilityPlayerEnabledTitle',
          descriptionKey: 'flagCapabilityPlayerEnabledDescription',
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.playerFeatureSkipSegments,
          scope: FeatureFlagScope.capability,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagPlayerFeatureSkipSegmentsTitle',
          descriptionKey: 'flagPlayerFeatureSkipSegmentsDescription',
          dependsOnFlags: const <String>[
            FeatureFlagIds.capabilityPlayerEnabled,
          ],
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.playerFeatureAutoplayNextEpisode,
          scope: FeatureFlagScope.capability,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagPlayerFeatureAutoplayNextEpisodeTitle',
          descriptionKey: 'flagPlayerFeatureAutoplayNextEpisodeDescription',
          dependsOnFlags: const <String>[
            FeatureFlagIds.capabilityPlayerEnabled,
          ],
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.playerFeatureCast,
          scope: FeatureFlagScope.capability,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagPlayerFeatureCastTitle',
          descriptionKey: 'flagPlayerFeatureCastDescription',
          dependsOnFlags: const <String>[
            FeatureFlagIds.capabilityPlayerEnabled,
          ],
          supportedPlatforms: OpenfinAppPlatform.mobileOnly,
        ),
        FeatureFlagDefinition(
          id: FeatureFlagIds.playerFeatureCastVpnRelay,
          scope: FeatureFlagScope.capability,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: true,
          titleKey: 'flagPlayerFeatureCastVpnRelayTitle',
          descriptionKey: 'flagPlayerFeatureCastVpnRelayDescription',
          dependsOnFlags: const <String>[
            FeatureFlagIds.playerFeatureCast,
            FeatureFlagIds.capabilityVpnWireguardEnabled,
          ],
          supportedPlatforms: OpenfinAppPlatform.mobileOnly,
        ),
      ],
    );
  }
}

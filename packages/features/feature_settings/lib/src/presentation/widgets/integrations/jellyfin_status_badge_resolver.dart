import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../state/jellyfin_status_badge_descriptor.dart';

/// Resolves a [JellyfinConnectionStatus] into its localized
/// [JellyfinStatusBadgeDescriptor] (label, semantic tone, and icon).
abstract final class JellyfinStatusBadgeResolver {
  /// Maps [status] to a localized [JellyfinStatusBadgeDescriptor].
  static JellyfinStatusBadgeDescriptor resolve({
    required JellyfinConnectionStatus status,
    required FeatureSettingsLocalizations localizations,
  }) {
    return switch (status) {
      JellyfinConnectionStatus.unconfigured => JellyfinStatusBadgeDescriptor(
        label: localizations.jellyfinStatusUnconfigured,
        tone: GlassStatusTone.neutral,
        icon: Icons.link_off_rounded,
      ),
      JellyfinConnectionStatus.connecting => JellyfinStatusBadgeDescriptor(
        label: localizations.jellyfinStatusConnecting,
        tone: GlassStatusTone.info,
        icon: Icons.sync_rounded,
      ),
      JellyfinConnectionStatus.connected => JellyfinStatusBadgeDescriptor(
        label: localizations.jellyfinStatusConnected,
        tone: GlassStatusTone.positive,
        icon: Icons.check_circle_outline_rounded,
      ),
      JellyfinConnectionStatus.sessionExpired => JellyfinStatusBadgeDescriptor(
        label: localizations.jellyfinStatusSessionExpired,
        tone: GlassStatusTone.warning,
        icon: Icons.lock_clock_outlined,
      ),
      JellyfinConnectionStatus.offline => JellyfinStatusBadgeDescriptor(
        label: localizations.jellyfinStatusOffline,
        tone: GlassStatusTone.warning,
        icon: Icons.cloud_off_rounded,
      ),
      JellyfinConnectionStatus.vaultError => JellyfinStatusBadgeDescriptor(
        label: localizations.jellyfinStatusVaultError,
        tone: GlassStatusTone.danger,
        icon: Icons.key_off_rounded,
      ),
    };
  }
}

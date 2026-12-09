import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../state/seerr_status_badge_descriptor.dart';

/// Resolves a [SeerrConnectionStatus] into its localized
/// [SeerrStatusBadgeDescriptor] (label, semantic tone, and icon).
abstract final class SeerrStatusBadgeResolver {
  /// Maps [status] to a localized [SeerrStatusBadgeDescriptor].
  static SeerrStatusBadgeDescriptor resolve({
    required SeerrConnectionStatus status,
    required FeatureSettingsLocalizations localizations,
  }) {
    return switch (status) {
      SeerrConnectionStatus.unconfigured => SeerrStatusBadgeDescriptor(
        label: localizations.seerrStatusUnconfigured,
        tone: GlassStatusTone.neutral,
        icon: Icons.link_off_rounded,
      ),
      SeerrConnectionStatus.connecting => SeerrStatusBadgeDescriptor(
        label: localizations.seerrStatusConnecting,
        tone: GlassStatusTone.info,
        icon: Icons.sync_rounded,
      ),
      SeerrConnectionStatus.connected => SeerrStatusBadgeDescriptor(
        label: localizations.seerrStatusConnected,
        tone: GlassStatusTone.positive,
        icon: Icons.check_circle_outline_rounded,
      ),
      SeerrConnectionStatus.sessionExpired => SeerrStatusBadgeDescriptor(
        label: localizations.seerrStatusSessionExpired,
        tone: GlassStatusTone.warning,
        icon: Icons.lock_clock_outlined,
      ),
      SeerrConnectionStatus.offline => SeerrStatusBadgeDescriptor(
        label: localizations.seerrStatusOffline,
        tone: GlassStatusTone.warning,
        icon: Icons.cloud_off_rounded,
      ),
      SeerrConnectionStatus.vaultError => SeerrStatusBadgeDescriptor(
        label: localizations.seerrStatusVaultError,
        tone: GlassStatusTone.danger,
        icon: Icons.key_off_rounded,
      ),
    };
  }
}

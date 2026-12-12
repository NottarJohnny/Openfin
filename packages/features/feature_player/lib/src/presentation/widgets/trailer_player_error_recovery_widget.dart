import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../domain/trailer_player_error_kind.dart';
import '../../l10n/generated/feature_player_localizations.dart';

/// Reusable Liquid Glass error recovery card rendered inside
/// `TrailerPlayerPage` when native fullscreen trailer resolution or playback
/// fails.
///
/// Offers **Retry**, conditional **Open Externally** (remote YouTube trailers
/// only), conditional **Open Settings** (Jellyfin auth errors), **Close**, and
/// an inline localized notice if launching an external app fails.
final class TrailerPlayerErrorRecoveryWidget extends StatelessWidget {
  /// Creates a [TrailerPlayerErrorRecoveryWidget].
  const TrailerPlayerErrorRecoveryWidget({
    required this.errorKind,
    required this.canOpenExternally,
    required this.externalLaunchFailed,
    required this.onRetry,
    required this.onClose,
    this.onOpenExternally,
    this.onOpenSettings,
    super.key,
  });

  /// Constrained maximum width keeping the centered Liquid Glass card balanced
  /// on tablets and landscape screens.
  static const double _maxCardWidth = 440.0;

  /// Prominent hero icon size (`40dp`) for the centered fullscreen trailer
  /// error notice.
  static const double _errorIconSize = 40.0;

  /// Categorized trailer playback error kind.
  final TrailerPlayerErrorKind errorKind;

  /// Whether **Open Externally** should be displayed (true for remote YouTube
  /// trailers; false for Jellyfin server-hosted Local Trailers).
  final bool canOpenExternally;

  /// Whether a recent external URL launch attempt failed.
  final bool externalLaunchFailed;

  /// Callback invoked when the user taps **Retry**.
  final VoidCallback onRetry;

  /// Callback invoked when the user taps **Close**.
  final VoidCallback onClose;

  /// Optional callback invoked when the user taps **Open Externally**.
  final VoidCallback? onOpenExternally;

  /// Optional callback navigating to **Settings → Integrations** on Jellyfin
  /// auth failure.
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final FeaturePlayerLocalizations l10n = FeaturePlayerLocalizations.of(
      context,
    );
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;

    final ({IconData icon, String title, String message}) copy =
        switch (errorKind) {
          TrailerPlayerErrorKind.restricted => (
            icon: Icons.lock_outline_rounded,
            title: l10n.trailerErrorRestrictedTitle,
            message: l10n.trailerErrorRestrictedMessage,
          ),
          TrailerPlayerErrorKind.networkUnavailable => (
            icon: Icons.wifi_off_rounded,
            title: l10n.trailerErrorNetworkTitle,
            message: l10n.trailerErrorNetworkMessage,
          ),
          TrailerPlayerErrorKind.unauthorized => (
            icon: Icons.key_off_rounded,
            title: l10n.trailerErrorUnauthorizedTitle,
            message: l10n.trailerErrorUnauthorizedMessage,
          ),
          TrailerPlayerErrorKind.streamUnavailable => (
            icon: Icons.play_disabled_rounded,
            title: l10n.trailerErrorUnavailableTitle,
            message: l10n.trailerErrorUnavailableMessage,
          ),
        };

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxCardWidth),
        child: Padding(
          padding: const EdgeInsets.all(OpenfinSpacing.large),
          child: GlassSurfaceWidget(
            key: const ValueKey<String>('trailer_player_error_recovery_card'),
            level: GlassSurfaceLevel.elevated,
            padding: const EdgeInsets.all(OpenfinSpacing.large),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Icon(
                  copy.icon,
                  size: _errorIconSize,
                  color: colorScheme.primary,
                ),
                const SizedBox(height: OpenfinSpacing.small),
                Text(
                  copy.title,
                  textAlign: TextAlign.center,
                  style: textTheme.titleLarge?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: OpenfinSpacing.extraSmall),
                Text(
                  copy.message,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                if (externalLaunchFailed) ...<Widget>[
                  const SizedBox(height: OpenfinSpacing.medium),
                  GlassNoticeBannerWidget(
                    key: const ValueKey<String>(
                      'trailer_external_launch_failed_notice',
                    ),
                    title: l10n.trailerErrorExternalLaunchFailedTitle,
                    message: l10n.trailerErrorExternalLaunchFailedMessage,
                    tone: GlassStatusTone.warning,
                    icon: Icons.open_in_new_off_rounded,
                  ),
                ],
                const SizedBox(height: OpenfinSpacing.large),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: OpenfinSpacing.small,
                  runSpacing: OpenfinSpacing.small,
                  children: <Widget>[
                    GlassActionButtonWidget(
                      key: const ValueKey<String>('trailer_error_retry_button'),
                      label: l10n.playerActionRetry,
                      icon: Icons.refresh_rounded,
                      onPressed: onRetry,
                    ),
                    if (canOpenExternally && onOpenExternally != null)
                      GlassActionButtonWidget(
                        key: const ValueKey<String>(
                          'trailer_error_open_externally_button',
                        ),
                        label: l10n.trailerActionOpenExternally,
                        icon: Icons.open_in_new_rounded,
                        variant: GlassButtonVariant.secondary,
                        onPressed: onOpenExternally,
                      ),
                    if (errorKind == TrailerPlayerErrorKind.unauthorized &&
                        onOpenSettings != null)
                      GlassActionButtonWidget(
                        key: const ValueKey<String>(
                          'trailer_error_open_settings_button',
                        ),
                        label: l10n.playerActionOpenSettings,
                        icon: Icons.settings_outlined,
                        variant: GlassButtonVariant.secondary,
                        onPressed: onOpenSettings,
                      ),
                    GlassActionButtonWidget(
                      key: const ValueKey<String>('trailer_error_close_button'),
                      label: l10n.playerActionClose,
                      icon: Icons.close_rounded,
                      variant: GlassButtonVariant.secondary,
                      onPressed: onClose,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

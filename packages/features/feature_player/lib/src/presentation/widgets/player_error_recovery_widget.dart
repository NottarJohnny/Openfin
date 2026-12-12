import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../domain/player_session_error_kind.dart';
import '../../l10n/generated/feature_player_localizations.dart';

/// Localized Liquid Glass error recovery overlay rendered inside `PlayerPage`
/// when Jellyfin is unconfigured, the session expired (`401`/`403`), network
/// connectivity failed, or both Direct Play and HLS transcoding failed.
final class PlayerErrorRecoveryWidget extends StatelessWidget {
  /// Creates a [PlayerErrorRecoveryWidget].
  const PlayerErrorRecoveryWidget({
    required this.errorKind,
    required this.onClose,
    this.onRetry,
    this.onOpenSettings,
    super.key,
  });

  /// Maximum width (`460dp`) keeping the centered Glass recovery card balanced
  /// in landscape fullscreen.
  static const double _maxCardWidth = 460.0;

  /// Fullscreen backdrop scrim opacity (`0.78`) isolating the fatal error card
  /// cleanly over the dark video viewport.
  static const double _backdropScrimAlpha = 0.78;

  /// Optical size (`40dp`) for the hero error status icon inside the recovery
  /// card.
  static const double _errorIconSize = 40.0;

  /// Categorized fatal player error kind.
  final PlayerSessionErrorKind errorKind;

  /// Invoked when the user closes the video player.
  final VoidCallback onClose;

  /// Optional callback invoked when the user taps **Retry**.
  final VoidCallback? onRetry;

  /// Optional callback invoked when the user taps **Open Settings**
  /// (for unconfigured server or expired session states).
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final FeaturePlayerLocalizations l10n = FeaturePlayerLocalizations.of(
      context,
    );
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;

    final ({IconData icon, String title, String message, bool showSettings})
    copy = switch (errorKind) {
      PlayerSessionErrorKind.unconfiguredServer => (
        icon: Icons.dns_outlined,
        title: l10n.playerErrorUnconfiguredTitle,
        message: l10n.playerErrorUnconfiguredMessage,
        showSettings: true,
      ),
      PlayerSessionErrorKind.sessionExpired => (
        icon: Icons.lock_clock_outlined,
        title: l10n.playerErrorSessionExpiredTitle,
        message: l10n.playerErrorSessionExpiredMessage,
        showSettings: true,
      ),
      PlayerSessionErrorKind.networkUnavailable => (
        icon: Icons.wifi_off_rounded,
        title: l10n.playerErrorNetworkTitle,
        message: l10n.playerErrorNetworkMessage,
        showSettings: false,
      ),
      PlayerSessionErrorKind.playbackFailed => (
        icon: Icons.error_outline_rounded,
        title: l10n.playerErrorPlaybackFailedTitle,
        message: l10n.playerErrorPlaybackFailedMessage,
        showSettings: false,
      ),
    };

    return ColoredBox(
      color: Colors.black.withValues(alpha: _backdropScrimAlpha),
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(OpenfinSpacing.large),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxCardWidth),
              child: GlassSurfaceWidget(
                level: GlassSurfaceLevel.elevated,
                padding: const EdgeInsets.all(OpenfinSpacing.large),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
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
                      style: textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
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
                    const SizedBox(height: OpenfinSpacing.medium),
                    Wrap(
                      spacing: OpenfinSpacing.small,
                      runSpacing: OpenfinSpacing.extraSmall,
                      alignment: WrapAlignment.center,
                      children: <Widget>[
                        if (copy.showSettings && onOpenSettings != null)
                          GlassActionButtonWidget(
                            label: l10n.playerActionOpenSettings,
                            icon: Icons.settings_rounded,
                            onPressed: onOpenSettings,
                          ),
                        if (!copy.showSettings && onRetry != null)
                          GlassActionButtonWidget(
                            label: l10n.playerActionRetry,
                            icon: Icons.refresh_rounded,
                            onPressed: onRetry,
                          ),
                        GlassActionButtonWidget(
                          label: l10n.playerActionClose,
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
        ),
      ),
    );
  }
}

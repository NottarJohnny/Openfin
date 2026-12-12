import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../l10n/generated/feature_player_localizations.dart';

/// Subtle dark Glass loading overlay displayed during initial `PlaybackInfo`
/// negotiation so the user always sees immediate feedback and retains a
/// one-tap Back/Close escape hatch.
final class PlayerLoadingOverlayWidget extends StatelessWidget {
  /// Creates a [PlayerLoadingOverlayWidget].
  const PlayerLoadingOverlayWidget({
    required this.title,
    required this.onClose,
    super.key,
  });

  /// Translucent backdrop scrim opacity (`0.65`) dimming the video viewport
  /// while initial `PlaybackInfo` negotiation completes.
  static const double _loadingScrimAlpha = 0.65;

  /// Formatted title of the video being loaded.
  final String title;

  /// Invoked when the user taps Back/Close while loading.
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final FeaturePlayerLocalizations l10n = FeaturePlayerLocalizations.of(
      context,
    );
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;

    return ColoredBox(
      color: Colors.black.withValues(alpha: _loadingScrimAlpha),
      child: SafeArea(
        child: Stack(
          children: <Widget>[
            Positioned(
              top: OpenfinSpacing.small,
              left: OpenfinSpacing.medium,
              right: OpenfinSpacing.medium,
              child: Row(
                children: <Widget>[
                  PlayerRoundIconButtonWidget(
                    icon: Icons.arrow_back_rounded,
                    tooltip: l10n.playerTooltipBack,
                    onPressed: onClose,
                  ),
                  const SizedBox(width: OpenfinSpacing.small),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  CircularProgressIndicator(color: colorScheme.primary),
                  const SizedBox(height: OpenfinSpacing.small),
                  Text(
                    l10n.playerBufferingLabel,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

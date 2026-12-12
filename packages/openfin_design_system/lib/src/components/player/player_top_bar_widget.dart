import 'package:material_ui/material_ui.dart';

import '../../tokens/openfin_spacing.dart';
import '../feedback/glass_status_badge_widget.dart';
import 'player_hud_cast_data.dart';
import 'player_round_icon_button_widget.dart';

/// Top bar of the Liquid Glass video player HUD hosting the Back/Close round
/// button, formatted media title (`SxxExx — Episode Title` or movie title),
/// optional Picture-in-Picture button, Control Lock button, and far top-right
/// Cast button.
final class PlayerTopBarWidget extends StatelessWidget {
  /// Creates a [PlayerTopBarWidget].
  const PlayerTopBarWidget({
    required this.title,
    required this.backTooltip,
    required this.lockTooltip,
    required this.pipTooltip,
    required this.isPipSupported,
    required this.onBack,
    required this.onLock,
    this.onEnterPip,
    this.castData,
    this.subtitleBadgeLabel,
    this.isMinimalTrailerMode = false,
    super.key,
  });

  /// Formatted media title displayed across the center of the top bar.
  final String title;

  /// Localized tooltip for the Back/Close button.
  final String backTooltip;

  /// Localized tooltip for the Control Lock button.
  final String lockTooltip;

  /// Localized tooltip for the Picture-in-Picture button.
  final String pipTooltip;

  /// Whether the Picture-in-Picture round button should be rendered.
  final bool isPipSupported;

  /// Invoked when the user taps Back/Close.
  final VoidCallback onBack;

  /// Invoked when the user taps Control Lock.
  final VoidCallback onLock;

  /// Optional callback invoked when the user taps Picture-in-Picture.
  final VoidCallback? onEnterPip;

  /// Optional Cast button state rendered at the far top-right corner.
  final PlayerHudCastData? castData;

  /// Optional compact status badge rendered beside [title] (for example
  /// `Trailer` / `Bande-annonce`).
  final String? subtitleBadgeLabel;

  /// When `true`, hides PiP, Control Lock, and Cast buttons for minimal
  /// fullscreen trailer playback.
  final bool isMinimalTrailerMode;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final PlayerHudCastData? activeCastData = castData;
    final bool isCasting = activeCastData?.isCasting ?? false;
    final bool showCastButton = activeCastData?.isCastEnabled ?? false;

    return Row(
      children: <Widget>[
        PlayerRoundIconButtonWidget(
          icon: Icons.arrow_back_rounded,
          tooltip: backTooltip,
          onPressed: onBack,
        ),
        const SizedBox(width: OpenfinSpacing.small),
        Expanded(
          child: Row(
            children: <Widget>[
              Flexible(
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
              if (subtitleBadgeLabel != null &&
                  subtitleBadgeLabel!.trim().isNotEmpty) ...<Widget>[
                const SizedBox(width: OpenfinSpacing.extraSmall),
                GlassStatusBadgeWidget(label: subtitleBadgeLabel!),
              ],
            ],
          ),
        ),
        if (!isMinimalTrailerMode) ...<Widget>[
          const SizedBox(width: OpenfinSpacing.small),
          if (!isCasting && isPipSupported && onEnterPip != null) ...<Widget>[
            PlayerRoundIconButtonWidget(
              icon: Icons.picture_in_picture_alt_rounded,
              tooltip: pipTooltip,
              onPressed: onEnterPip,
            ),
            const SizedBox(width: OpenfinSpacing.extraSmall),
          ],
          PlayerRoundIconButtonWidget(
            icon: Icons.lock_outline_rounded,
            tooltip: lockTooltip,
            onPressed: onLock,
          ),
          if (showCastButton && activeCastData != null) ...<Widget>[
            const SizedBox(width: OpenfinSpacing.extraSmall),
            PlayerRoundIconButtonWidget(
              icon: activeCastData.isCasting || activeCastData.isConnecting
                  ? Icons.cast_connected_rounded
                  : Icons.cast_rounded,
              tooltip: activeCastData.tooltip,
              isActive: activeCastData.isCasting || activeCastData.isConnecting,
              onPressed: activeCastData.onPressed,
            ),
          ],
        ],
      ],
    );
  }
}

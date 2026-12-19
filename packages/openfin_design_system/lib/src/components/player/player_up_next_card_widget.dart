import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_button_variant.dart';
import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_spacing.dart';
import '../controls/glass_action_button_widget.dart';
import '../surfaces/glass_surface_widget.dart';
import 'player_hud_up_next_data.dart';

/// Floating Liquid Glass Up Next card displayed during an episode's Outro or
/// final 15 seconds / completion when Auto-Play Next Episode is enabled.
///
/// Renders the next episode's thumbnail as card background beneath a darkened
/// reduced-opacity contrast scrim (falling back gracefully to a styled dark
/// Liquid Glass backdrop when no thumbnail is available) with *"Next Episode"*
/// heading, episode title, live countdown, **Play Now**, and **Cancel** actions.
final class PlayerUpNextCardWidget extends StatelessWidget {
  /// Creates a [PlayerUpNextCardWidget].
  const PlayerUpNextCardWidget({required this.data, super.key});

  /// Optical fixed width (`320dp`) ensuring crisp readability in landscape
  /// without obstructing the center video frame.
  static const double cardWidth = 320.0;

  /// Decode width cap (`640px`, 2x card width) keeping episode thumbnail RAM
  /// bounded while remaining crisp on high-DPI mobile screens.
  static const int _thumbnailDecodeWidth = 640;

  /// Darkened scrim alpha (`0.68`) applied over the episode thumbnail to
  /// guarantee WCAG AA text legibility regardless of bright artwork.
  static const double _thumbnailContrastScrimAlpha = 0.68;

  /// Countdown subtitle opacity over the darkened episode thumbnail.
  static const double _countdownTextAlpha = 0.85;

  /// Immutable Up Next card payload.
  final PlayerHudUpNextData data;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final String? thumbnailUrl = data.thumbnailUrl;
    final bool hasThumbnail = thumbnailUrl != null && thumbnailUrl.isNotEmpty;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: cardWidth),
      child: GlassSurfaceWidget(
        level: GlassSurfaceLevel.elevated,
        // WHY: When an episode thumbnail fills the card behind the dark scrim,
        // any `BackdropFilter` underneath is visually occluded and wastes GPU
        // blur passes. Keep blur strictly for the thumbnail-less fallback.
        enableBlur: !hasThumbnail,
        child: Stack(
          children: <Widget>[
            if (hasThumbnail)
              Positioned.fill(
                child: Image.network(
                  thumbnailUrl,
                  fit: BoxFit.cover,
                  cacheWidth: _thumbnailDecodeWidth,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(
                    alpha: _thumbnailContrastScrimAlpha,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(OpenfinSpacing.medium),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    data.headingLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelMedium?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: OpenfinSpacing.extraExtraSmall),
                  Text(
                    data.episodeTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: OpenfinSpacing.extraExtraSmall),
                  Text(
                    data.countdownLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: Colors.white.withValues(
                        alpha: _countdownTextAlpha,
                      ),
                    ),
                  ),
                  const SizedBox(height: OpenfinSpacing.small),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: GlassActionButtonWidget(
                          label: data.playNowLabel,
                          icon: Icons.play_arrow_rounded,
                          onPressed: data.onPlayNow,
                        ),
                      ),
                      const SizedBox(width: OpenfinSpacing.extraSmall),
                      GlassActionButtonWidget(
                        label: data.cancelLabel,
                        variant: GlassButtonVariant.secondary,
                        onPressed: data.onCancel,
                      ),
                    ],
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

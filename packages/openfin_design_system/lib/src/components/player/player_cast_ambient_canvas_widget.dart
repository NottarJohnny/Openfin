import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_status_tone.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../feedback/glass_compact_notice_strip_widget.dart';
import '../feedback/glass_status_badge_widget.dart';
import '../media/media_artwork_surface_widget.dart';
import '../surfaces/glass_readability_scrim_widget.dart';
import '../surfaces/glass_surface_widget.dart';

/// Fullscreen ambient artwork canvas displayed in place of the local video
/// surface while casting to a Chromecast or AirPlay receiver.
///
/// Renders [MediaArtworkSurfaceWidget] beneath a calibrated
/// [GlassReadabilityScrimWidget] and places the `"Casting to {deviceName}"`
/// Liquid Glass status pill in the upper-center region so it never collides
/// with centered Play/Pause or buffering controls.
final class PlayerCastAmbientCanvasWidget extends StatelessWidget {
  /// Creates a [PlayerCastAmbientCanvasWidget].
  const PlayerCastAmbientCanvasWidget({
    required this.castingStatusLabel,
    this.artworkUrl,
    this.vpnRelayBadgeLabel,
    this.infoBannerMessage,
    super.key,
  });

  /// Upper-center alignment keeping the casting status pill comfortably above
  /// the centered transport controls and below the top HUD bar.
  static const Alignment _statusPillAlignment = Alignment(0.0, -0.45);

  /// Maximum width (`420dp`) for the optional non-blocking informational strip
  /// so copy remains readable across wide landscape and tablet viewports.
  static const double _maxInfoBannerWidth = 420.0;

  /// Localized status text (for example `"Casting to Living Room TV"`).
  final String castingStatusLabel;

  /// Optional backdrop or poster artwork URL for the active media item.
  final String? artworkUrl;

  /// Optional localized badge indicating that this Cast session is relaying
  /// through the local WireGuard VPN relay (zero added `BackdropFilter`).
  final String? vpnRelayBadgeLabel;

  /// Optional localized non-blocking informational strip (for example iOS
  /// foreground-stay guidance while relaying over VPN; zero added blur).
  final String? infoBannerMessage;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        MediaArtworkSurfaceWidget(
          imageUrl: artworkUrl,
          fallbackIcon: Icons.cast_connected_rounded,
        ),
        const GlassReadabilityScrimWidget(child: SizedBox.expand()),
        SafeArea(
          child: Align(
            alignment: _statusPillAlignment,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: OpenfinSpacing.large,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  GlassSurfaceWidget(
                    borderRadius: OpenfinRadius.pill,
                    padding: const EdgeInsets.symmetric(
                      horizontal: OpenfinSpacing.medium,
                      vertical: OpenfinSpacing.small,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.cast_connected_rounded,
                          size: OpenfinSpacing.compactIconSize,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: OpenfinSpacing.small),
                        Flexible(
                          child: Text(
                            castingStatusLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelLarge?.copyWith(
                              color: colorScheme.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (vpnRelayBadgeLabel != null) ...<Widget>[
                    const SizedBox(height: OpenfinSpacing.extraSmall),
                    GlassStatusBadgeWidget(
                      label: vpnRelayBadgeLabel!,
                      tone: GlassStatusTone.info,
                      icon: Icons.vpn_lock_rounded,
                    ),
                  ],
                  if (infoBannerMessage != null) ...<Widget>[
                    const SizedBox(height: OpenfinSpacing.small),
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: _maxInfoBannerWidth,
                      ),
                      child: GlassCompactNoticeStripWidget(
                        message: infoBannerMessage!,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

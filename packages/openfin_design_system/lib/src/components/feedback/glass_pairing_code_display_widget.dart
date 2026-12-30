import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/glass_status_tone.dart';
import '../../tokens/openfin_spacing.dart';
import '../surfaces/glass_surface_widget.dart';
import 'glass_status_badge_widget.dart';

/// Zero-blur 10-foot legible pairing code display card designed for device
/// authorization codes (such as Jellyfin Quick Connect's 6-digit code).
///
/// Renders tabular figures with generous optical letter spacing inside a
/// `FittedBox` so codes remain crisp across both living-room TVs and compact
/// phone viewports without wrapping or truncating.
final class GlassPairingCodeDisplayWidget extends StatelessWidget {
  /// Creates a [GlassPairingCodeDisplayWidget].
  const GlassPairingCodeDisplayWidget({
    required this.formattedCode,
    this.headerLabel,
    this.countdownLabel,
    this.countdownTone = GlassStatusTone.info,
    this.statusMessage,
    this.semanticsLabel,
    super.key,
  });

  /// Optical letter spacing (`6.0dp`) calibrated specifically for large tabular
  /// pairing digits read from 10-foot television viewing distances.
  static const double _pairingCodeLetterSpacing = 6.0;

  /// Pre-formatted pairing code string (for example `482 915`).
  final String formattedCode;

  /// Optional compact label displayed above the pairing code (for example the
  /// target server name).
  final String? headerLabel;

  /// Optional formatted countdown pill label (for example `Expires in 04:32`).
  final String? countdownLabel;

  /// Semantic tone applied to the countdown badge.
  final GlassStatusTone countdownTone;

  /// Optional live status caption displayed beneath the pairing code.
  final String? statusMessage;

  /// Optional explicit accessibility label for screen readers.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextStyle codeStyle =
        (textTheme.displayMedium ??
                textTheme.headlineLarge ??
                const TextStyle())
            .copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w700,
              letterSpacing: _pairingCodeLetterSpacing,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            );

    return Semantics(
      liveRegion: true,
      label: semanticsLabel ?? formattedCode,
      child: GlassSurfaceWidget(
        enableBlur: false,
        padding: const EdgeInsets.symmetric(
          horizontal: OpenfinSpacing.large,
          vertical: OpenfinSpacing.large,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (headerLabel != null &&
                headerLabel!.trim().isNotEmpty) ...<Widget>[
              Text(
                headerLabel!,
                textAlign: TextAlign.center,
                style: textTheme.labelLarge?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: OpenfinSpacing.small),
            ],
            FittedBox(
              fit: BoxFit.scaleDown,
              child: context.isTvFormFactor
                  // WHY: `SelectableText` creates an internal focusable
                  // editable node that absorbs 10-foot TV D-Pad navigation;
                  // plain `Text` keeps D-Pad focus strictly on modal actions.
                  ? Text(
                      formattedCode,
                      textAlign: TextAlign.center,
                      style: codeStyle,
                    )
                  : SelectableText(
                      formattedCode,
                      textAlign: TextAlign.center,
                      style: codeStyle,
                    ),
            ),
            if (countdownLabel != null &&
                countdownLabel!.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: OpenfinSpacing.medium),
              GlassStatusBadgeWidget(
                label: countdownLabel!,
                tone: countdownTone,
                icon: Icons.timer_outlined,
              ),
            ],
            if (statusMessage != null &&
                statusMessage!.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: OpenfinSpacing.small),
              Text(
                statusMessage!,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

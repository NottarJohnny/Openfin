import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../l10n/generated/feature_player_localizations.dart';

/// Subtle dark Glass loading overlay displayed during initial `PlaybackInfo`
/// negotiation and initial video buffering so the user always sees immediate
/// feedback and retains a one-tap Back/Close escape hatch.
///
/// When [showBackdropLayer] is `true`, renders an edge-to-edge horizontal
/// backdrop image via [MediaBackdropImageWidget] beneath a calibrated 3-stop
/// dark gradient readability scrim (with zero additional `BackdropFilter`
/// layers) while keeping interactive chrome strictly inside [SafeArea].
final class PlayerLoadingOverlayWidget extends StatelessWidget {
  /// Creates a [PlayerLoadingOverlayWidget].
  const PlayerLoadingOverlayWidget({
    required this.title,
    required this.onClose,
    this.backdropUrls = const <String>[],
    this.showBackdropLayer = false,
    this.imageProviderBuilder,
    super.key,
  });

  /// Translucent backdrop scrim opacity (`0.65`) dimming the video viewport
  /// when [showBackdropLayer] is `false` (for example in `TrailerPlayerPage`).
  static const double _loadingScrimAlpha = 0.65;

  /// Top gradient scrim opacity (`0.72`) ensuring WCAG AA contrast behind the
  /// Back button and media title over bright artwork.
  static const double _backdropScrimTopAlpha = 0.72;

  /// Center gradient scrim opacity (`0.58`) allowing the horizontal backdrop
  /// artwork to breathe while keeping the centered buffering indicator legible.
  static const double _backdropScrimCenterAlpha = 0.58;

  /// Bottom gradient scrim opacity (`0.76`) grounding the lower viewport edge.
  static const double _backdropScrimBottomAlpha = 0.76;

  /// Formatted title of the video being loaded.
  final String title;

  /// Invoked when the user taps Back/Close while loading.
  final VoidCallback onClose;

  /// Ordered priority list of horizontal backdrop image URLs rendered when
  /// [showBackdropLayer] is `true`.
  final List<String> backdropUrls;

  /// Whether to render the edge-to-edge horizontal backdrop image and 3-stop
  /// dark readability scrim behind the loading chrome.
  ///
  /// Defaults to `false` so lightweight callers such as `TrailerPlayerPage`
  /// retain their dark scrim behavior unchanged.
  final bool showBackdropLayer;

  /// Optional [ImageProvider] factory forwarded to [MediaBackdropImageWidget]
  /// for deterministic widget testing without live network requests.
  final ImageProvider<Object> Function(String url)? imageProviderBuilder;

  @override
  Widget build(BuildContext context) {
    final FeaturePlayerLocalizations l10n = FeaturePlayerLocalizations.of(
      context,
    );
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;

    final Widget loadingChrome = SafeArea(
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
                const PlayerBufferingIndicatorWidget(),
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
    );

    if (!showBackdropLayer) {
      return ColoredBox(
        color: Colors.black.withValues(alpha: _loadingScrimAlpha),
        child: loadingChrome,
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        // Edge-to-edge horizontal backdrop sits outside SafeArea so there are
        // never black bars around display cutouts or system insets.
        MediaBackdropImageWidget(
          imageUrls: backdropUrls,
          imageProviderBuilder: imageProviderBuilder,
        ),
        // Calibrated 3-stop dark gradient readability scrim (0 BackdropFilter
        // layers) guaranteeing WCAG AA legibility over bright and dark artwork.
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const <double>[0.0, 0.5, 1.0],
              colors: <Color>[
                Colors.black.withValues(alpha: _backdropScrimTopAlpha),
                Colors.black.withValues(alpha: _backdropScrimCenterAlpha),
                Colors.black.withValues(alpha: _backdropScrimBottomAlpha),
              ],
            ),
          ),
        ),
        loadingChrome,
      ],
    );
  }
}

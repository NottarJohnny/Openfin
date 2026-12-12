import 'package:material_ui/material_ui.dart';

import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../media/media_artwork_surface_widget.dart';
import 'media_detail_metadata_pills_row_widget.dart';
import 'media_detail_pill_data.dart';

/// Horizontal Media Detail header aligning a crisp `2:3` poster beside the
/// media title, optional tagline, and primary metadata pills without
/// horizontal overflow across compact and expanded viewports.
final class MediaDetailPosterHeaderWidget extends StatelessWidget {
  /// Creates a [MediaDetailPosterHeaderWidget].
  const MediaDetailPosterHeaderWidget({
    required this.title,
    required this.primaryPills,
    this.posterUrl,
    this.fallbackIcon = Icons.movie_outlined,
    this.tagline,
    this.onDarkScrim = false,
    super.key,
  });

  /// WCAG 2.1 AA high-contrast foreground color used for titles overlaid on
  /// dark cinema readability scrims in both Dark and Light themes.
  static const Color _onDarkScrimTitleColor = Color(0xFFF5F6FA);

  /// WCAG 2.1 AA high-contrast foreground color used for taglines overlaid on
  /// dark cinema readability scrims in both Dark and Light themes.
  static const Color _onDarkScrimTaglineColor = Color(0xFFDCE0EC);

  /// Subtle cinema drop shadow improving title legibility over bright frames.
  static const List<Shadow> _onDarkScrimTitleShadows = <Shadow>[
    Shadow(color: Color(0x99000000), blurRadius: 8.0, offset: Offset(0.0, 1.0)),
  ];

  /// Dark-calibrated surface color for metadata pills overlaid on dark cinema
  /// scrims when the host app is running in Light theme.
  static const Color _onDarkScrimPillSurfaceColor = Color(0xB8141724);

  /// Canonical `2:3` poster aspect ratio (`width / height`).
  static const double _posterAspectRatio = 2 / 3;

  /// Compact poster width (`104dp`) on narrow viewports (`< 420dp`).
  static const double _compactPosterWidth = 104.0;

  /// Standard poster width (`128dp`) on regular/expanded detail panes.
  static const double _standardPosterWidth = 128.0;

  /// Narrow pane threshold switching between compact and standard poster size.
  static const double _narrowPaneBreakpoint = 420.0;

  /// Localized display title of the movie or series.
  final String title;

  /// Primary metadata pills (release year/range, runtime/seasons, rating,
  /// content rating, contextual status).
  final List<MediaDetailPillData> primaryPills;

  /// Optional `2:3` poster image URL.
  final String? posterUrl;

  /// Fallback artwork icon when [posterUrl] is absent or fails to load.
  final IconData fallbackIcon;

  /// Optional tagline displayed beneath [title] when provided.
  final String? tagline;

  /// When `true`, calibrates title, tagline, and primary pill colors for
  /// guaranteed WCAG 2.1 AA contrast over a dark cinema readability scrim
  /// regardless of whether the host app is in Dark or Light theme.
  final bool onDarkScrim;

  @override
  Widget build(BuildContext context) {
    final ThemeData baseTheme = Theme.of(context);
    final ColorScheme colorScheme = baseTheme.colorScheme;
    final TextTheme textTheme = baseTheme.textTheme;
    final String? normalizedTagline = tagline?.trim();

    final Color titleColor = onDarkScrim
        ? _onDarkScrimTitleColor
        : colorScheme.onSurface;
    final Color taglineColor = onDarkScrim
        ? _onDarkScrimTaglineColor
        : colorScheme.onSurfaceVariant;
    final ThemeData pillsTheme =
        onDarkScrim && baseTheme.brightness == Brightness.light
        ? baseTheme.copyWith(
            brightness: Brightness.dark,
            colorScheme: colorScheme.copyWith(
              brightness: Brightness.dark,
              surface: _onDarkScrimPillSurfaceColor,
              surfaceContainerHighest: _onDarkScrimPillSurfaceColor,
              onSurface: _onDarkScrimTitleColor,
              onSurfaceVariant: _onDarkScrimTaglineColor,
            ),
          )
        : baseTheme;

    return LayoutBuilder(
      builder: (BuildContext layoutContext, BoxConstraints constraints) {
        final double posterWidth = constraints.maxWidth < _narrowPaneBreakpoint
            ? _compactPosterWidth
            : _standardPosterWidth;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            SizedBox(
              width: posterWidth,
              child: AspectRatio(
                aspectRatio: _posterAspectRatio,
                child: MediaArtworkSurfaceWidget(
                  imageUrl: posterUrl,
                  fallbackIcon: fallbackIcon,
                  borderRadius: OpenfinRadius.medium,
                ),
              ),
            ),
            const SizedBox(width: OpenfinSpacing.medium),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    title,
                    style: textTheme.headlineSmall?.copyWith(
                      color: titleColor,
                      fontWeight: FontWeight.w700,
                      shadows: onDarkScrim ? _onDarkScrimTitleShadows : null,
                    ),
                  ),
                  if (normalizedTagline != null &&
                      normalizedTagline.isNotEmpty) ...<Widget>[
                    const SizedBox(height: OpenfinSpacing.extraExtraSmall),
                    Text(
                      normalizedTagline,
                      style: textTheme.bodyMedium?.copyWith(
                        color: taglineColor,
                        fontStyle: FontStyle.italic,
                        shadows: onDarkScrim ? _onDarkScrimTitleShadows : null,
                      ),
                    ),
                  ],
                  if (primaryPills.isNotEmpty) ...<Widget>[
                    const SizedBox(height: OpenfinSpacing.small),
                    Theme(
                      data: pillsTheme,
                      child: MediaDetailMetadataPillsRowWidget(
                        pills: primaryPills,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

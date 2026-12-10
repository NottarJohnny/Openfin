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
    super.key,
  });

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

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String? normalizedTagline = tagline?.trim();

    return LayoutBuilder(
      builder: (BuildContext layoutContext, BoxConstraints constraints) {
        final double posterWidth = constraints.maxWidth < _narrowPaneBreakpoint
            ? _compactPosterWidth
            : _standardPosterWidth;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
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
                children: <Widget>[
                  Text(
                    title,
                    style: textTheme.headlineSmall?.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (normalizedTagline != null &&
                      normalizedTagline.isNotEmpty) ...<Widget>[
                    const SizedBox(height: OpenfinSpacing.extraExtraSmall),
                    Text(
                      normalizedTagline,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                  if (primaryPills.isNotEmpty) ...<Widget>[
                    const SizedBox(height: OpenfinSpacing.small),
                    MediaDetailMetadataPillsRowWidget(pills: primaryPills),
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

import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_library_localizations.dart';
import '../../../l10n/library_movie_runtime_formatter.dart';
import 'library_detail_scaffold_widget.dart';

/// Movie-specific detail view composed on top of [LibraryDetailScaffoldWidget]
/// for `UiSlotIds.libraryDetail`.
///
/// Supplies movie-specific header badges (release year, formatted runtime,
/// community rating, watched/in-progress status), optional resume
/// [GlassProgressBarWidget], and the temporary Movie preview notice until
/// Issue #13 delivers the full Movie Detail experience.
final class LibraryMovieDetailSectionWidget extends StatelessWidget {
  /// Creates a [LibraryMovieDetailSectionWidget].
  const LibraryMovieDetailSectionWidget({required this.movie, super.key});

  /// Selected Jellyfin movie being inspected.
  final JellyfinMovieItem movie;

  @override
  Widget build(BuildContext context) {
    final FeatureLibraryLocalizations l10n = FeatureLibraryLocalizations.of(
      context,
    );
    final String? runtimeLabel = LibraryMovieRuntimeFormatter.format(
      runtimeMinutes: movie.runtimeMinutes,
      localizations: l10n,
    );
    final bool hasRating =
        movie.communityRating != null && movie.communityRating! > 0;
    final String ratingLabel = hasRating
        ? movie.communityRating!.toStringAsFixed(1)
        : l10n.libraryDetailUnrated;
    final int? resumePercent = movie.hasResumeProgress
        ? (movie.playbackProgressFraction! * 100).round()
        : null;

    final List<Widget> headerBadges = <Widget>[
      if (movie.releaseYear != null)
        GlassStatusBadgeWidget(label: '${movie.releaseYear}'),
      if (runtimeLabel != null)
        GlassStatusBadgeWidget(
          label: runtimeLabel,
          icon: Icons.schedule_rounded,
        ),
      GlassStatusBadgeWidget(
        label: ratingLabel,
        icon: Icons.star_rounded,
        tone: hasRating ? GlassStatusTone.warning : GlassStatusTone.neutral,
      ),
      if (movie.isPlayed)
        GlassStatusBadgeWidget(
          label: l10n.libraryDetailStatusWatched,
          icon: Icons.check_circle_outline_rounded,
          tone: GlassStatusTone.positive,
        )
      else if (resumePercent != null)
        GlassStatusBadgeWidget(
          label: l10n.libraryDetailStatusInProgress(resumePercent),
          icon: Icons.play_circle_outline_rounded,
          tone: GlassStatusTone.info,
        ),
    ];

    return LibraryDetailScaffoldWidget(
      itemId: movie.id,
      title: movie.title,
      posterUrl: movie.posterUrl,
      headerBadges: headerBadges,
      genres: movie.genres,
      overview: movie.overview,
      typeSpecificSection: Column(
        key: ValueKey<String>('library_movie_detail_section_${movie.id}'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (movie.hasResumeProgress && resumePercent != null) ...<Widget>[
            GlassProgressBarWidget(
              progress: movie.playbackProgressFraction!,
              semanticsLabel: l10n.libraryPosterResumeSemanticLabel(
                resumePercent,
              ),
            ),
            const SizedBox(height: OpenfinSpacing.large),
          ],
          GlassNoticeBannerWidget(
            title: l10n.libraryDetailMoviePreviewTitle,
            icon: Icons.movie_outlined,
            message: l10n.libraryDetailMoviePreviewNotice,
          ),
        ],
      ),
    );
  }
}

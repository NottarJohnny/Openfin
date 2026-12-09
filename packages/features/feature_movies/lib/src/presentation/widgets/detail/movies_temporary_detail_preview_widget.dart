import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_movies_localizations.dart';
import '../../../l10n/movies_runtime_formatter.dart';

/// Temporary Jellyfin movie Detail preview rendered inside the official
/// `UiSlotIds.moviesDetail` slot until Issue #13 delivers the full Movie
/// Detail view with backdrop ambiance, cast, technical specs, and playback.
final class MoviesTemporaryDetailPreviewWidget extends StatelessWidget {
  /// Creates a [MoviesTemporaryDetailPreviewWidget].
  const MoviesTemporaryDetailPreviewWidget({required this.movie, super.key});

  /// Fixed width of the preview poster thumbnail (`116dp`).
  static const double _previewPosterWidth = 116.0;

  /// Selected Jellyfin movie to preview.
  final JellyfinMovieItem movie;

  @override
  Widget build(BuildContext context) {
    final FeatureMoviesLocalizations l10n = FeatureMoviesLocalizations.of(
      context,
    );
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
    final double dockInset = context.openfinDockBottomInset;

    final String? runtimeLabel = MoviesRuntimeFormatter.format(
      runtimeMinutes: movie.runtimeMinutes,
      localizations: l10n,
    );
    final bool hasRating =
        movie.communityRating != null && movie.communityRating! > 0;
    final String ratingLabel = hasRating
        ? movie.communityRating!.toStringAsFixed(1)
        : l10n.moviesDetailUnrated;
    final String overviewText =
        (movie.overview != null && movie.overview!.trim().isNotEmpty)
        ? movie.overview!.trim()
        : l10n.moviesDetailNoOverview;
    final int? resumePercent = movie.hasResumeProgress
        ? (movie.playbackProgressFraction! * 100).round()
        : null;

    return SingleChildScrollView(
      key: ValueKey<String>('movies_detail_preview_${movie.id}'),
      padding: EdgeInsets.fromLTRB(
        OpenfinSpacing.large,
        OpenfinSpacing.small,
        OpenfinSpacing.large,
        dockInset,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                width: _previewPosterWidth,
                child: AspectRatio(
                  aspectRatio: FullBleedMediaPosterCardWidget.posterAspectRatio,
                  child: MediaArtworkSurfaceWidget(
                    imageUrl: movie.posterUrl,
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
                      movie.title,
                      style: textTheme.headlineSmall?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: OpenfinSpacing.extraSmall),
                    Wrap(
                      spacing: OpenfinSpacing.extraSmall,
                      runSpacing: OpenfinSpacing.extraSmall,
                      children: <Widget>[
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
                          tone: hasRating
                              ? GlassStatusTone.warning
                              : GlassStatusTone.neutral,
                        ),
                        if (movie.isPlayed)
                          GlassStatusBadgeWidget(
                            label: l10n.moviesDetailStatusWatched,
                            icon: Icons.check_circle_outline_rounded,
                            tone: GlassStatusTone.positive,
                          )
                        else if (resumePercent != null)
                          GlassStatusBadgeWidget(
                            label: l10n.moviesDetailStatusInProgress(
                              resumePercent,
                            ),
                            icon: Icons.play_circle_outline_rounded,
                            tone: GlassStatusTone.info,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (movie.hasResumeProgress) ...<Widget>[
            const SizedBox(height: OpenfinSpacing.medium),
            GlassProgressBarWidget(
              progress: movie.playbackProgressFraction!,
              semanticsLabel: l10n.moviesPosterResumeSemanticLabel(
                resumePercent!,
              ),
            ),
          ],
          if (movie.genres.isNotEmpty) ...<Widget>[
            const SizedBox(height: OpenfinSpacing.medium),
            Wrap(
              spacing: OpenfinSpacing.extraSmall,
              runSpacing: OpenfinSpacing.extraSmall,
              children: <Widget>[
                for (final String genreName in movie.genres)
                  GlassStatusBadgeWidget(label: genreName),
              ],
            ),
          ],
          const SizedBox(height: OpenfinSpacing.large),
          Text(
            overviewText,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: OpenfinSpacing.large),
          GlassNoticeBannerWidget(
            title: movie.title,
            icon: Icons.auto_awesome_outlined,
            message: l10n.moviesDetailPreviewNotice,
          ),
          const SizedBox(height: OpenfinSpacing.extraSmall),
          Divider(
            color: glassTheme.subtleSurface.resolveBorderColor(
              isReducedTransparencyActive: context.isReducedTransparencyActive,
            ),
          ),
        ],
      ),
    );
  }
}

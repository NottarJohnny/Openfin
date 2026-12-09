/// Supported sort dimensions for Seerr / TMDB catalogue discovery queries.
enum SeerrCatalogueSortField {
  /// Sort by TMDB popularity score (`popularity.desc` / `popularity.asc`).
  popularity,

  /// Sort by release or first-air date (`primary_release_date.*` for movies,
  /// `first_air_date.*` for TV series).
  releaseDate,

  /// Sort by average TMDB user rating (`vote_average.desc` / `.asc`).
  rating,

  /// Sort alphabetically by title (`title.asc` / `title.desc`).
  title,
}

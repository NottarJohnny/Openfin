import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

/// Sealed union representing the currently selected media item hosted inside
/// the unified `UiSlotIds.libraryDetail` detail slot.
@immutable
sealed class LibrarySelectedItem {
  /// Base constructor for [LibrarySelectedItem] variants.
  const LibrarySelectedItem();

  /// Unique Jellyfin item identifier of the selected media.
  String get id;

  /// Localized/display title of the selected media.
  String get title;
}

/// Selected Jellyfin movie variant for [LibrarySelectedItem].
@immutable
final class LibrarySelectedMovie extends LibrarySelectedItem {
  /// Creates a [LibrarySelectedMovie] wrapping [movie].
  const LibrarySelectedMovie(this.movie);

  /// Selected Jellyfin movie domain item.
  final JellyfinMovieItem movie;

  @override
  String get id => movie.id;

  @override
  String get title => movie.title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LibrarySelectedMovie && other.movie == movie);

  @override
  int get hashCode => movie.hashCode;
}

/// Selected Jellyfin TV series variant for [LibrarySelectedItem].
@immutable
final class LibrarySelectedSeries extends LibrarySelectedItem {
  /// Creates a [LibrarySelectedSeries] wrapping [series].
  const LibrarySelectedSeries(this.series);

  /// Selected Jellyfin series domain item.
  final JellyfinSeriesItem series;

  @override
  String get id => series.id;

  @override
  String get title => series.title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LibrarySelectedSeries && other.series == series);

  @override
  int get hashCode => series.hashCode;
}

import 'package:meta/meta.dart';

/// Immutable return payload emitted by `LibraryFilterDialogWidget` when the
/// user confirms **Apply** or **Reset**.
///
/// Bundles both the active tab's optional sub-library scope ([selectedLibraryId])
/// and its typed filter criteria ([criteria]) so applying or resetting filters
/// triggers a single atomic reload.
@immutable
final class LibraryFilterDialogResult<T> {
  /// Creates an immutable [LibraryFilterDialogResult].
  const LibraryFilterDialogResult({
    required this.selectedLibraryId,
    required this.criteria,
  });

  /// Selected Jellyfin sub-library identifier, or `null` for *All Libraries*.
  final String? selectedLibraryId;

  /// Validated filter criteria for the active tab
  /// (`JellyfinMovieFilterCriteria` or `JellyfinSeriesFilterCriteria`).
  final T criteria;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is LibraryFilterDialogResult<T> &&
        other.selectedLibraryId == selectedLibraryId &&
        other.criteria == criteria;
  }

  @override
  int get hashCode => Object.hash(selectedLibraryId, criteria);
}

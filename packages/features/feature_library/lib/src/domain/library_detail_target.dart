import 'package:meta/meta.dart';

/// Immutable family key identifying a Jellyfin Movie or Series detail target
/// for `libraryMediaDetailProvider`.
@immutable
final class LibraryDetailTarget {
  /// Creates an immutable [LibraryDetailTarget].
  const LibraryDetailTarget({required this.itemId, required this.isSeries});

  /// Unique Jellyfin item identifier (`movie.id` or `series.id`).
  final String itemId;

  /// Whether the target item is a TV series (`true`) or a movie (`false`).
  final bool isSeries;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is LibraryDetailTarget &&
        other.itemId == itemId &&
        other.isSeries == isSeries;
  }

  @override
  int get hashCode => Object.hash(itemId, isSeries);

  @override
  String toString() =>
      'LibraryDetailTarget(itemId: $itemId, isSeries: $isSeries)';
}

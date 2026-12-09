import 'package:meta/meta.dart';

/// Immutable domain entity representing a Jellyfin movie library view returned
/// by `GET /Users/{userId}/Views` (`CollectionType == 'movies'`).
@immutable
final class JellyfinMovieLibrary {
  /// Creates an immutable [JellyfinMovieLibrary].
  const JellyfinMovieLibrary({required this.id, required this.name});

  /// Unique Jellyfin library identifier used as `ParentId` when scoping movie
  /// and genre queries.
  final String id;

  /// Human-readable library display name configured on the Jellyfin server.
  final String name;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinMovieLibrary &&
        other.id == id &&
        other.name == name;
  }

  @override
  int get hashCode => Object.hash(id, name);

  @override
  String toString() => 'JellyfinMovieLibrary(id: $id, name: $name)';
}

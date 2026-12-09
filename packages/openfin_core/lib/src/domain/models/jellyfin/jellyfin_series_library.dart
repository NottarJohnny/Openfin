import 'package:meta/meta.dart';

/// Immutable domain entity representing a Jellyfin TV series library view
/// returned by `GET /Users/{userId}/Views` (`CollectionType == 'tvshows'`).
@immutable
final class JellyfinSeriesLibrary {
  /// Creates an immutable [JellyfinSeriesLibrary].
  const JellyfinSeriesLibrary({required this.id, required this.name});

  /// Unique Jellyfin library identifier used as `ParentId` when scoping series
  /// and genre queries.
  final String id;

  /// Human-readable library display name configured on the Jellyfin server.
  final String name;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinSeriesLibrary &&
        other.id == id &&
        other.name == name;
  }

  @override
  int get hashCode => Object.hash(id, name);

  @override
  String toString() => 'JellyfinSeriesLibrary(id: $id, name: $name)';
}

import 'package:meta/meta.dart';

/// Immutable domain entity representing a Jellyfin movie genre returned by
/// `GET /Genres`.
@immutable
final class JellyfinMovieGenre {
  /// Creates an immutable [JellyfinMovieGenre].
  const JellyfinMovieGenre({required this.id, required this.name});

  /// Unique Jellyfin genre identifier passed to the `GenreIds` query parameter.
  final String id;

  /// Localized or server-configured genre display name.
  final String name;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinMovieGenre && other.id == id && other.name == name;
  }

  @override
  int get hashCode => Object.hash(id, name);

  @override
  String toString() => 'JellyfinMovieGenre(id: $id, name: $name)';
}

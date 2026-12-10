import 'package:meta/meta.dart';

/// Immutable domain entity representing a Jellyfin TV series genre returned by
/// `GET /Genres` (`IncludeItemTypes=Series`).
@immutable
final class JellyfinSeriesGenre {
  /// Creates an immutable [JellyfinSeriesGenre].
  const JellyfinSeriesGenre({required this.id, required this.name});

  /// Unique Jellyfin genre identifier passed to the `GenreIds` query parameter.
  final String id;

  /// Localized or server-configured genre display name.
  final String name;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinSeriesGenre && other.id == id && other.name == name;
  }

  @override
  int get hashCode => Object.hash(id, name);

  @override
  String toString() => 'JellyfinSeriesGenre(id: $id, name: $name)';
}

import 'package:meta/meta.dart';

/// Immutable representation of a localized Seerr / TMDB media genre.
@immutable
final class SeerrGenre {
  /// Creates an immutable [SeerrGenre] with its TMDB numeric [id] and localized
  /// display [name].
  const SeerrGenre({required this.id, required this.name});

  /// Stable numeric TMDB genre identifier.
  final int id;

  /// Localized human-readable genre label returned by Seerr.
  final String name;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SeerrGenre && other.id == id && other.name == name;
  }

  @override
  int get hashCode => Object.hash(id, name);

  @override
  String toString() => 'SeerrGenre(id: $id, name: $name)';
}

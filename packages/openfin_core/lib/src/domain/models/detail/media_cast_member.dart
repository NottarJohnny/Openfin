import 'package:meta/meta.dart';

/// Immutable domain entity representing a single cast credit entry displayed in
/// the Media Detail horizontal Cast rail.
///
/// Produced source-agnostically by both Jellyfin (`People[]` where
/// `Type == "Actor"`) and Seerr (`credits.cast[]`) mappers.
@immutable
final class MediaCastMember {
  /// Creates an immutable [MediaCastMember].
  const MediaCastMember({
    required this.name,
    this.id,
    this.role,
    this.profileImageUrl,
  });

  /// Optional provider-scoped person identifier used for stable deduplication
  /// and widget keys.
  final String? id;

  /// Actor's full display name.
  final String name;

  /// Optional character name or role played by the actor.
  final String? role;

  /// Optional absolute portrait URL (`Jellyfin` person primary image or
  /// `TMDB w185` / self-hosted image-proxy URL).
  final String? profileImageUrl;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is MediaCastMember &&
        other.id == id &&
        other.name == name &&
        other.role == role &&
        other.profileImageUrl == profileImageUrl;
  }

  @override
  int get hashCode => Object.hash(id, name, role, profileImageUrl);

  @override
  String toString() {
    return 'MediaCastMember('
        'id: $id, '
        'name: $name, '
        'role: $role, '
        'hasProfileImage: ${profileImageUrl != null}'
        ')';
  }
}

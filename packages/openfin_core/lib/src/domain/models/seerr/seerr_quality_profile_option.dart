import 'package:meta/meta.dart';

/// Immutable quality profile option reported by a Seerr-connected Radarr or
/// Sonarr server.
@immutable
final class SeerrQualityProfileOption {
  /// Creates an immutable [SeerrQualityProfileOption].
  const SeerrQualityProfileOption({required this.id, required this.name});

  /// Numeric Radarr/Sonarr quality profile identifier.
  final int id;

  /// Human-readable profile name (for example `HD-1080p`, `Ultra-HD`).
  final String name;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SeerrQualityProfileOption &&
        other.id == id &&
        other.name == name;
  }

  @override
  int get hashCode => Object.hash(id, name);

  @override
  String toString() {
    return 'SeerrQualityProfileOption(id: $id, name: $name)';
  }
}

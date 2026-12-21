import 'package:meta/meta.dart';

/// Raw JSON DTO representing a single person entry inside Jellyfin's
/// `People[]` detail array (`Director`, `Creator`, `Writer`, `Actor`, etc.).
@immutable
final class JellyfinPersonDto {
  /// Creates a [JellyfinPersonDto].
  const JellyfinPersonDto({
    required this.name,
    this.id,
    this.role,
    this.type,
    this.primaryImageTag,
  });

  /// Defensively parses a single Jellyfin `People[]` JSON entry, returning
  /// `null` when [rawJson] is not an object or lacks a non-empty `Name`.
  static JellyfinPersonDto? tryFromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      return null;
    }

    final String? name = _readOptionalString(rawJson['Name']);
    if (name == null) {
      return null;
    }

    return JellyfinPersonDto(
      id: _readOptionalString(rawJson['Id']),
      name: name,
      role: _readOptionalString(rawJson['Role']),
      type: _readOptionalString(rawJson['Type']),
      primaryImageTag: _readOptionalString(rawJson['PrimaryImageTag']),
    );
  }

  /// Optional Jellyfin person identifier (`Id`).
  final String? id;

  /// Person display name (`Name`).
  final String name;

  /// Optional character name or credited role (`Role`).
  final String? role;

  /// Optional Jellyfin person type (`Type`, e.g. `Actor`, `Director`,
  /// `Writer`, `Creator`).
  final String? type;

  /// Optional primary portrait cache tag (`PrimaryImageTag`).
  final String? primaryImageTag;

  static String? _readOptionalString(Object? rawValue) {
    if (rawValue is String && rawValue.trim().isNotEmpty) {
      return rawValue.trim();
    }
    return null;
  }
}

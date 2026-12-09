import 'package:meta/meta.dart';

/// Raw JSON DTO representing a Jellyfin `GET /System/Info/Public` payload.
@immutable
final class JellyfinPublicSystemInfoDto {
  /// Creates a [JellyfinPublicSystemInfoDto].
  const JellyfinPublicSystemInfoDto({
    required this.serverId,
    required this.serverName,
    required this.version,
    required this.productName,
    required this.isStartupWizardCompleted,
  });

  /// Parses and validates a decoded JSON object from `GET /System/Info/Public`.
  ///
  /// Throws a [FormatException] when the payload is not a valid Jellyfin public
  /// system info JSON object (missing `Id`, `ServerName`, or `Version`).
  factory JellyfinPublicSystemInfoDto.fromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      throw const FormatException(
        'Jellyfin public system info response was not a JSON object.',
      );
    }

    final Object? rawId = rawJson['Id'];
    final Object? rawServerName = rawJson['ServerName'];
    final Object? rawVersion = rawJson['Version'];
    final Object? rawProductName = rawJson['ProductName'];
    final Object? rawStartupWizardCompleted = rawJson['StartupWizardCompleted'];

    if (rawId is! String || rawId.trim().isEmpty) {
      throw const FormatException(
        'Jellyfin public system info payload is missing a non-empty "Id".',
      );
    }
    if (rawServerName is! String || rawServerName.trim().isEmpty) {
      throw const FormatException(
        'Jellyfin public system info payload is missing a non-empty '
        '"ServerName".',
      );
    }
    if (rawVersion is! String || rawVersion.trim().isEmpty) {
      throw const FormatException(
        'Jellyfin public system info payload is missing a non-empty '
        '"Version".',
      );
    }
    if (rawStartupWizardCompleted != null &&
        rawStartupWizardCompleted is! bool) {
      throw const FormatException(
        'Jellyfin public system info payload contained a non-boolean '
        '"StartupWizardCompleted" field.',
      );
    }

    final String resolvedProductName =
        (rawProductName is String && rawProductName.trim().isNotEmpty)
        ? rawProductName.trim()
        : 'Jellyfin Server';

    return JellyfinPublicSystemInfoDto(
      serverId: rawId.trim(),
      serverName: rawServerName.trim(),
      version: rawVersion.trim(),
      productName: resolvedProductName,
      isStartupWizardCompleted: rawStartupWizardCompleted as bool? ?? true,
    );
  }

  /// Jellyfin server identifier (`Id`).
  final String serverId;

  /// Human-readable server name (`ServerName`).
  final String serverName;

  /// Jellyfin server semantic version (`Version`).
  final String version;

  /// Reported product name (`ProductName`).
  final String productName;

  /// Whether Jellyfin has completed its startup wizard
  /// (`StartupWizardCompleted`).
  final bool isStartupWizardCompleted;
}

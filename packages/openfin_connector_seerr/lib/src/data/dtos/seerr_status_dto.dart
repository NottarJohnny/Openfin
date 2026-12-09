import 'package:meta/meta.dart';

/// Raw JSON Data Transfer Object for Seerr's `GET api/v1/status` response.
@immutable
final class SeerrStatusDto {
  /// Creates a [SeerrStatusDto].
  const SeerrStatusDto({
    required this.version,
    required this.updateAvailable,
    this.commitTag,
  });

  /// Parses [rawPayload] into a validated [SeerrStatusDto].
  ///
  /// Throws a [FormatException] when [rawPayload] is not a JSON object or
  /// omits a non-empty string `version` field.
  factory SeerrStatusDto.fromJson(Object? rawPayload) {
    if (rawPayload is! Map<Object?, Object?>) {
      throw const FormatException(
        'Expected a JSON object for Seerr /api/v1/status response.',
      );
    }

    final Object? rawVersion = rawPayload['version'];
    if (rawVersion is! String || rawVersion.trim().isEmpty) {
      throw const FormatException(
        'Seerr /api/v1/status response is missing a valid string "version".',
      );
    }

    final Object? rawCommitTag = rawPayload['commitTag'];
    final String? parsedCommitTag =
        rawCommitTag is String && rawCommitTag.trim().isNotEmpty
        ? rawCommitTag.trim()
        : null;

    final Object? rawUpdateAvailable = rawPayload['updateAvailable'];
    final bool parsedUpdateAvailable = rawUpdateAvailable is bool
        ? rawUpdateAvailable
        : false;

    return SeerrStatusDto(
      version: rawVersion.trim(),
      commitTag: parsedCommitTag,
      updateAvailable: parsedUpdateAvailable,
    );
  }

  /// Reported Seerr version string.
  final String version;

  /// Optional commit tag or build revision.
  final String? commitTag;

  /// Whether Seerr reports an upstream update is available.
  final bool updateAvailable;
}

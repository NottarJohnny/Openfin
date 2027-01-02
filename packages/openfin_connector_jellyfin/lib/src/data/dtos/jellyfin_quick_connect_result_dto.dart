import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

/// Raw JSON DTO representing Jellyfin's `QuickConnectResult` payload returned by
/// `POST QuickConnect/Initiate` and `GET QuickConnect/Connect`.
///
/// ### Security Invariant
/// [toString] replaces [secret] with
/// [JellyfinSessionCredentials.redactedSecretPlaceholder] (`<redacted>`) so
/// Quick Connect secrets are never leaked in logs or diagnostics.
@immutable
final class JellyfinQuickConnectResultDto {
  /// Creates a [JellyfinQuickConnectResultDto].
  const JellyfinQuickConnectResultDto({
    required this.code,
    required this.secret,
    required this.isAuthenticated,
    this.dateAddedUtc,
  });

  /// Parses and validates a decoded JSON object from Jellyfin's Quick Connect
  /// endpoints.
  ///
  /// Throws a [FormatException] when required `Code` or `Secret` fields are
  /// missing/blank or when `Authenticated` is not a boolean.
  factory JellyfinQuickConnectResultDto.fromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      throw const FormatException(
        'Jellyfin Quick Connect response was not a JSON object.',
      );
    }

    final Object? rawCode = rawJson['Code'];
    final Object? rawSecret = rawJson['Secret'];
    final Object? rawAuthenticated = rawJson['Authenticated'];
    final Object? rawDateAdded = rawJson['DateAdded'];

    if (rawCode is! String || rawCode.trim().isEmpty) {
      throw const FormatException(
        'Jellyfin Quick Connect response omitted a valid Code.',
      );
    }
    if (rawSecret is! String || rawSecret.trim().isEmpty) {
      throw const FormatException(
        'Jellyfin Quick Connect response omitted a valid Secret.',
      );
    }

    final bool isAuthenticated;
    if (rawAuthenticated == null) {
      isAuthenticated = false;
    } else if (rawAuthenticated is bool) {
      isAuthenticated = rawAuthenticated;
    } else {
      throw const FormatException(
        'Jellyfin Quick Connect Authenticated field was not a boolean.',
      );
    }

    DateTime? parsedDateAddedUtc;
    if (rawDateAdded is String && rawDateAdded.trim().isNotEmpty) {
      parsedDateAddedUtc = DateTime.tryParse(rawDateAdded.trim())?.toUtc();
    }

    return JellyfinQuickConnectResultDto(
      code: rawCode.trim(),
      secret: rawSecret.trim(),
      isAuthenticated: isAuthenticated,
      dateAddedUtc: parsedDateAddedUtc,
    );
  }

  /// Short numeric pairing code displayed to the user.
  final String code;

  /// Ephemeral Quick Connect secret kept strictly in memory.
  final String secret;

  /// Whether the session has been approved by an authenticated Jellyfin client.
  final bool isAuthenticated;

  /// Optional UTC creation timestamp reported by Jellyfin.
  final DateTime? dateAddedUtc;

  @override
  String toString() {
    return 'JellyfinQuickConnectResultDto('
        'code: $code, '
        'secret: ${JellyfinSessionCredentials.redactedSecretPlaceholder}, '
        'isAuthenticated: $isAuthenticated, '
        'dateAddedUtc: $dateAddedUtc'
        ')';
  }
}

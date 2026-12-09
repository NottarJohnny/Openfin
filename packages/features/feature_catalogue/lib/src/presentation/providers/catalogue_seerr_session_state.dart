import 'package:meta/meta.dart';

/// Immutable snapshot of the active Seerr session and app locale bridged into
/// `feature_catalogue` from the host application shell.
@immutable
final class CatalogueSeerrSessionState {
  /// Creates a [CatalogueSeerrSessionState].
  const CatalogueSeerrSessionState({
    required this.isConfigured,
    required this.languageCode,
    this.serverUrl,
    this.sessionCredential,
    this.isRestoring = false,
  });

  /// Default unconfigured session snapshot used before bootstrap overrides.
  static const CatalogueSeerrSessionState unconfigured =
      CatalogueSeerrSessionState(isConfigured: false, languageCode: 'en');

  /// Whether a valid Seerr server URL and session credential are currently
  /// available.
  final bool isConfigured;

  /// Active BCP-47 / ISO 639-1 app language code forwarded to Seerr (`en`, `fr`).
  final String languageCode;

  /// Canonical HTTPS Seerr server base URL when configured.
  final String? serverUrl;

  /// Persisted Seerr `connect.sid=<value>` cookie header value when configured.
  final String? sessionCredential;

  /// `true` while the app shell is still restoring encrypted credentials on
  /// startup.
  final bool isRestoring;

  /// Returns `true` when [isConfigured] is `true` and both [serverUrl] and
  /// [sessionCredential] are non-empty.
  bool get hasUsableCredentials =>
      isConfigured &&
      serverUrl != null &&
      serverUrl!.trim().isNotEmpty &&
      sessionCredential != null &&
      sessionCredential!.trim().isNotEmpty;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is CatalogueSeerrSessionState &&
        other.isConfigured == isConfigured &&
        other.languageCode == languageCode &&
        other.serverUrl == serverUrl &&
        other.sessionCredential == sessionCredential &&
        other.isRestoring == isRestoring;
  }

  @override
  int get hashCode => Object.hash(
    isConfigured,
    languageCode,
    serverUrl,
    sessionCredential,
    isRestoring,
  );
}

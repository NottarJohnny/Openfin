/// Authentication mechanism used to establish a persisted Seerr server session.
enum SeerrAuthMode {
  /// Authenticated into Seerr using linked Jellyfin account credentials.
  jellyfin('jellyfin'),

  /// Authenticated into Seerr using a local Seerr account.
  local('local');

  const SeerrAuthMode(this.storageValue);

  /// Stable serialized identifier persisted inside encrypted credential JSON.
  final String storageValue;

  /// Parses a serialized [rawValue] into a [SeerrAuthMode], returning `null`
  /// when [rawValue] is `null`, blank, or unrecognized.
  static SeerrAuthMode? tryFromStorageValue(String? rawValue) {
    if (rawValue == null) {
      return null;
    }
    final String normalizedValue = rawValue.trim().toLowerCase();
    for (final SeerrAuthMode candidate in SeerrAuthMode.values) {
      if (candidate.storageValue == normalizedValue) {
        return candidate;
      }
    }
    return null;
  }
}

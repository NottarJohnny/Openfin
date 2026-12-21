/// Identifies the localized label family for the production studio or
/// broadcast network row in Media Detail Key Credits.
///
/// Movies and Jellyfin items display [studio], while Seerr TV series prioritize
/// [network] and fall back to [studio] when `networks` is empty and
/// `productionCompanies` is populated.
enum MediaStudioRole {
  /// Localized `Studio` / `Studios` (`Studio` / `Studios`) label.
  studio,

  /// Localized `Network` / `Networks` (`Chaîne` / `Chaînes`) label.
  network,
}

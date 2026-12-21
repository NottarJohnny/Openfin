/// Identifies the localized label family for the primary creative lead row in
/// Media Detail Key Credits.
///
/// Movies always display [director], whereas TV series prefer [creator] and
/// fall back to [director] when no creator or showrunner metadata is reported.
enum MediaPrimaryCrewRole {
  /// Localized `Director` / `Directors` (`Réalisateur` / `Réalisateurs`) label.
  director,

  /// Localized `Creator` / `Creators` (`Créateur` / `Créateurs`) label.
  creator,
}

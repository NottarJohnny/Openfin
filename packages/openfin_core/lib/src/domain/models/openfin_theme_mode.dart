/// Pure-Dart representation of Openfin's supported theme brightness modes.
///
/// Kept independent of Flutter's `ThemeMode` so `openfin_core` remains 100%
/// pure Dart. UI shells map each enum value to Flutter's `ThemeMode`.
enum OpenfinThemeMode {
  /// Follows the operating system's current light or dark appearance setting.
  system,

  /// Always renders the light appearance theme.
  light,

  /// Always renders the dark appearance theme.
  dark,
}

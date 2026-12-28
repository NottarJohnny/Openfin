/// Supported onboarding input methods for importing a WireGuard tunnel profile
/// into Openfin's encrypted secure vault.
///
/// Exposed as a pure-Dart capability seam on `WireguardProfileImportService`
/// so `feature_settings` renders only the onboarding methods physically
/// available on the active platform (for example, hiding `.conf` file picker
/// and camera QR scanning on Android TV / Fire TV while keeping all four
/// methods on mobile) and allows future phone-assisted TV onboarding (such as
/// a LAN QR Companion Portal) to plug in without refactoring Lot 1 UI.
enum WireguardImportMethod {
  /// Import a `.conf` text file through the host OS document picker.
  configFile,

  /// Paste raw WireGuard `.conf` text directly into a multi-line input field.
  pasteConfig,

  /// Scan a WireGuard QR code using a built-in device camera.
  qrCode,

  /// Enter WireGuard interface and peer fields through the structured form.
  manualEntry,
}

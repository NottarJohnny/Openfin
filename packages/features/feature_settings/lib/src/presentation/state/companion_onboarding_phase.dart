/// Lifecycle phases for the Phone Companion LAN QR onboarding flow on TV and
/// opt-in native devices.
enum CompanionOnboardingPhase {
  /// No pairing session is active.
  idle,

  /// Resolving active RFC 1918 LAN IPv4 and binding ephemeral HTTP listener.
  starting,

  /// Displaying the scannable QR code, fallback LAN URL, and 5-min countdown.
  waitingForPhone,

  /// Executing the automated WireGuard → Jellyfin → Seerr Apply & Connect
  /// pipeline after receiving a validated single-use submission.
  applying,

  /// Automated Apply & Connect finished (full or partial success) and server
  /// shutdown has been triggered.
  completed,

  /// Hard 5-minute TTL elapsed or invalid-attempt lockout revoked the token.
  expired,

  /// Host LAN connectivity changed mid-pairing and tore down the stale socket.
  networkChanged,

  /// Starting the LAN server failed (for example, no RFC 1918 Wi-Fi/Ethernet).
  error,
}

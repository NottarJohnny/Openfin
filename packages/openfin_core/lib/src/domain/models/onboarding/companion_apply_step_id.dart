/// Ordered automated steps executed during Phone Companion Apply & Connect.
enum CompanionApplyStepId {
  /// Step 1: Save/connect WireGuard tunnel and verify `Noise_IKpsk2` handshake.
  wireguard('wireguard'),

  /// Step 2: Save/stage Jellyfin endpoints and optionally authenticate.
  jellyfin('jellyfin'),

  /// Step 3: Save/stage Seerr endpoints and optionally authenticate.
  seerr('seerr');

  const CompanionApplyStepId(this.wireValue);

  /// Stable JSON key serialized into `GET /pair/<TOKEN>/status`.
  final String wireValue;
}

/// Named upstream origin slots exposed by Openfin's `127.0.0.1` loopback
/// capability bridge (`/t/<256-bit-token>/<slot>/...`).
///
/// Restricting bridge forwarding to explicit slots prevents arbitrary local
/// callers or crafted playlists from using the userspace WireGuard tunnel as an
/// open proxy to scan non-configured LAN hosts or ports (anti-SSRF).
enum VpnOriginSlot {
  /// Active Jellyfin media server origin (`scheme://host:port`).
  jellyfin('jellyfin'),

  /// Active Seerr catalog and request server origin (`scheme://host:port`).
  seerr('seerr');

  const VpnOriginSlot(this.pathSegment);

  /// Canonical URL path segment following `/t/<token>/` on the loopback bridge.
  final String pathSegment;

  /// Resolves a URL [segment] into its matching [VpnOriginSlot], or `null` when
  /// [segment] is unrecognized.
  static VpnOriginSlot? tryFromPathSegment(String segment) {
    final String normalizedSegment = segment.trim().toLowerCase();
    for (final VpnOriginSlot slot in VpnOriginSlot.values) {
      if (slot.pathSegment == normalizedSegment) {
        return slot;
      }
    }
    return null;
  }
}

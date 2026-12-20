import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Overridable Riverpod provider supplying the active [VpnCastRelayService]
/// implementation (overridden in `apps/openfin_mobile` with
/// `UserspaceVpnCastRelayService`).
///
/// Defaults to fail-closed [UnsupportedVpnCastRelayService] on platforms
/// without an embedded WireGuard LAN Cast relay and in headless tests.
final vpnCastRelayServiceProvider = Provider<VpnCastRelayService>((Ref ref) {
  return const UnsupportedVpnCastRelayService();
});

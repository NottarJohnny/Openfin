import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Riverpod provider supplying [WireguardTunnelService].
///
/// Defaults to [UnsupportedWireguardTunnelService] in isolated feature harnesses
/// and Web builds; native composition roots (such as `OpenfinMobileBootstrap`)
/// override this provider with `UserspaceWireguardTunnelService`.
final Provider<WireguardTunnelService> wireguardTunnelServiceProvider =
    Provider<WireguardTunnelService>((Ref ref) {
      return const UnsupportedWireguardTunnelService();
    });

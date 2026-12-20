/// Public barrel exporting Openfin's isolated userspace WireGuard tunnel
/// service (`wireguard-go` + `gVisor netstack` via Dart FFI), `.conf` / UAPI
/// builders, and hardened `127.0.0.1` loopback capability bridge.
///
/// Only composition roots (`apps/*`) may import
/// `package:openfin_tunnel_wireguard/openfin_tunnel_wireguard.dart`.
library;

export 'src/data/bridge/constant_time_token_comparator.dart';
export 'src/data/bridge/hls_playlist_loopback_rewriter.dart';
export 'src/data/bridge/loopback_capability_bridge_server.dart';
export 'src/data/config/platform_lan_ipv4_address_resolver.dart';
export 'src/data/config/wireguard_endpoint_resolver.dart';
export 'src/data/config/wireguard_quick_config_parser.dart';
export 'src/data/config/wireguard_uapi_config_builder.dart';
export 'src/data/ffi/ffi_wireguard_native_engine.dart';
export 'src/data/services/userspace_vpn_cast_relay_service.dart';
export 'src/data/services/userspace_wireguard_tunnel_service.dart';
export 'src/domain/lan_ipv4_address_resolver.dart';
export 'src/domain/loopback_origin_target.dart';
export 'src/domain/wireguard_cast_relay_start_snapshot.dart';
export 'src/domain/wireguard_engine_stats_snapshot.dart';
export 'src/domain/wireguard_http_proxy_request.dart';
export 'src/domain/wireguard_http_proxy_response.dart';
export 'src/domain/wireguard_native_engine.dart';

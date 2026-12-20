import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Overridable Riverpod provider supplying the active
/// [VpnCastForegroundKeeperService] implementation (overridden in
/// `apps/openfin_mobile` with `MethodChannelVpnCastForegroundKeeperService`).
///
/// Defaults to zero-overhead [NoopVpnCastForegroundKeeperService] on iOS,
/// Desktop, Web, and unit/widget test scopes.
final vpnCastForegroundKeeperServiceProvider =
    Provider<VpnCastForegroundKeeperService>((Ref ref) {
      return const NoopVpnCastForegroundKeeperService();
    });

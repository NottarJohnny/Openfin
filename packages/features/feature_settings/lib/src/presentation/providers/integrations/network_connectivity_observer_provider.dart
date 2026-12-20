import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Riverpod provider supplying [NetworkConnectivityObserver].
///
/// Defaults to [UnsupportedNetworkConnectivityObserver] in isolated feature
/// test harnesses and Web builds; native mobile composition roots (such as
/// `OpenfinMobileBootstrap`) override this provider with
/// `MethodChannelNetworkConnectivityObserver` so Wi-Fi <-> 5G/LTE handoffs
/// trigger debounced, non-destructive WireGuard UDP socket rebinding.
final Provider<NetworkConnectivityObserver>
networkConnectivityObserverProvider = Provider<NetworkConnectivityObserver>((
  Ref ref,
) {
  return const UnsupportedNetworkConnectivityObserver();
});

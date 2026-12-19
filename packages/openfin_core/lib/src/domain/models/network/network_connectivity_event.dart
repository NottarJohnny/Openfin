/// High-level OS network transport event published by
/// `NetworkConnectivityObserver` when the host device roams between Wi-Fi and
/// cellular interfaces or loses/regains connectivity.
enum NetworkConnectivityEvent {
  /// The active default network interface, route, or IP family changed (for
  /// example Wi-Fi <-> 5G/LTE handoff or DHCP renewal).
  networkChanged,

  /// All usable OS network paths were lost (airplane mode or out-of-coverage).
  connectivityLost,

  /// A usable OS network path became available again after being offline.
  connectivityRestored,
}

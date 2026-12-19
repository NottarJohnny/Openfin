import Flutter
import Foundation
import Network

/// Zero-dependency native iOS OS network-path observer bridging Apple's
/// `Network.NWPathMonitor` to Flutter's
/// `EventChannel("com.openfin.openfin_mobile/network_events")`.
///
/// Dispatches `'networkChanged'`, `'connectivityLost'`, or
/// `'connectivityRestored'` on the main queue so Openfin's
/// `NetworkTransportNotifier` can perform non-destructive WireGuard UDP socket
/// rebinding (`BindUpdate`) across Wi-Fi <-> 5G/LTE transitions.
final class OpenfinNetworkMonitorBridge: NSObject, FlutterStreamHandler {
  static let eventChannelName = "com.openfin.openfin_mobile/network_events"

  private static let eventNetworkChanged = "networkChanged"
  private static let eventConnectivityLost = "connectivityLost"
  private static let eventConnectivityRestored = "connectivityRestored"

  private let eventChannel: FlutterEventChannel
  private let monitorQueue = DispatchQueue(
    label: "com.openfin.openfin_mobile.network_monitor"
  )

  private var eventSink: FlutterEventSink?
  private var pathMonitor: NWPathMonitor?
  private var hasObservedInitialPath = false
  private var lastStatus: NWPath.Status?
  private var lastInterfaceTypes: Set<NWInterface.InterfaceType> = []

  init(binaryMessenger: FlutterBinaryMessenger) {
    self.eventChannel = FlutterEventChannel(
      name: OpenfinNetworkMonitorBridge.eventChannelName,
      binaryMessenger: binaryMessenger
    )
    super.init()
    eventChannel.setStreamHandler(self)
  }

  deinit {
    dispose()
  }

  func onListen(
    withArguments arguments: Any?,
    eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    self.eventSink = events
    startMonitoring()
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    self.eventSink = nil
    stopMonitoring()
    return nil
  }

  func dispose() {
    self.eventSink = nil
    stopMonitoring()
    eventChannel.setStreamHandler(nil)
  }

  private func startMonitoring() {
    stopMonitoring()
    hasObservedInitialPath = false
    lastStatus = nil
    lastInterfaceTypes = []

    let monitor = NWPathMonitor()
    monitor.pathUpdateHandler = { [weak self] path in
      self?.handlePathUpdate(path)
    }
    self.pathMonitor = monitor
    monitor.start(queue: monitorQueue)
  }

  private func stopMonitoring() {
    pathMonitor?.pathUpdateHandler = nil
    pathMonitor?.cancel()
    pathMonitor = nil
  }

  private func handlePathUpdate(_ path: NWPath) {
    let activeInterfaces = extractActiveInterfaceTypes(from: path)

    if !hasObservedInitialPath {
      hasObservedInitialPath = true
      lastStatus = path.status
      lastInterfaceTypes = activeInterfaces
      return
    }

    let previousStatus = lastStatus
    let previousInterfaces = lastInterfaceTypes
    lastStatus = path.status
    lastInterfaceTypes = activeInterfaces

    let eventName: String?
    if path.status != .satisfied && previousStatus == .satisfied {
      eventName = OpenfinNetworkMonitorBridge.eventConnectivityLost
    } else if path.status == .satisfied && previousStatus != .satisfied {
      eventName = OpenfinNetworkMonitorBridge.eventConnectivityRestored
    } else if path.status == .satisfied && activeInterfaces != previousInterfaces {
      eventName = OpenfinNetworkMonitorBridge.eventNetworkChanged
    } else {
      eventName = nil
    }

    guard let resolvedEventName = eventName else {
      return
    }

    DispatchQueue.main.async { [weak self] in
      self?.eventSink?(resolvedEventName)
    }
  }

  private func extractActiveInterfaceTypes(
    from path: NWPath
  ) -> Set<NWInterface.InterfaceType> {
    var activeTypes: Set<NWInterface.InterfaceType> = []
    let candidates: [NWInterface.InterfaceType] = [
      .wifi,
      .cellular,
      .wiredEthernet,
      .other,
    ]
    for candidate in candidates where path.usesInterfaceType(candidate) {
      activeTypes.insert(candidate)
    }
    return activeTypes
  }
}

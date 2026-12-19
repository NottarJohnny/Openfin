import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var castBridge: OpenfinCastBridge?
  private var networkMonitorBridge: OpenfinNetworkMonitorBridge?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let messenger = engineBridge.applicationRegistrar.messenger()
    castBridge?.dispose()
    castBridge = OpenfinCastBridge(binaryMessenger: messenger)
    networkMonitorBridge?.dispose()
    networkMonitorBridge = OpenfinNetworkMonitorBridge(binaryMessenger: messenger)
  }

  deinit {
    networkMonitorBridge?.dispose()
    castBridge?.dispose()
  }
}

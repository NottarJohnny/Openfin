import AVFoundation
import AVKit
import Flutter
import UIKit
#if canImport(GoogleCast)
import GoogleCast
#endif

/// Native iOS casting bridge connecting Flutter's `MethodChannelPlayerCastService`
/// to Apple AirPlay (`AVRoutePickerView`, `AVAudioSession`, `AVPlayer` external
/// playback) and, when linked via CocoaPods/SPM, the Google Cast iOS SDK
/// (`GCKCastContext`, `GCKDiscoveryManager`, `GCKSessionManager`,
/// `GCKRemoteMediaClient`).
final class OpenfinCastBridge: NSObject, FlutterStreamHandler {
  static let methodChannelName = "com.openfin.openfin_mobile/cast"
  static let eventChannelName = "com.openfin.openfin_mobile/cast_events"

  private let methodChannel: FlutterMethodChannel
  private let eventChannel: FlutterEventChannel
  private var eventSink: FlutterEventSink?

  // AirPlay state
  private var airPlayPlayer: AVPlayer?
  private var airPlayTimeObserver: Any?
  private var airPlayConnectedDeviceName: String?
  private var airPlayRoutePickerView: AVRoutePickerView?

  #if canImport(GoogleCast)
  private var castContextInitialized = false
  #endif

  init(binaryMessenger: FlutterBinaryMessenger) {
    self.methodChannel = FlutterMethodChannel(
      name: OpenfinCastBridge.methodChannelName,
      binaryMessenger: binaryMessenger
    )
    self.eventChannel = FlutterEventChannel(
      name: OpenfinCastBridge.eventChannelName,
      binaryMessenger: binaryMessenger
    )
    super.init()

    methodChannel.setMethodCallHandler { [weak self] call, result in
      self?.handleMethodCall(call, result: result)
    }
    eventChannel.setStreamHandler(self)

    NotificationCenter.default.addObserver(
      self,
      selector: #selector(handleAudioRouteChange(_:)),
      name: AVAudioSession.routeChangeNotification,
      object: nil
    )

    #if canImport(GoogleCast)
    initializeGoogleCastIfNeeded()
    #endif
  }

  deinit {
    dispose()
  }

  func onListen(
    withArguments arguments: Any?,
    eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    self.eventSink = events
    emitDiscoveredDevices()
    emitCurrentSessionState()
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    self.eventSink = nil
    return nil
  }

  private func handleMethodCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "isCastSupported":
      result(true)
    case "startDiscovery":
      #if canImport(GoogleCast)
      GCKCastContext.sharedInstance().discoveryManager.startDiscovery()
      #endif
      emitDiscoveredDevices()
      result(true)
    case "stopDiscovery":
      #if canImport(GoogleCast)
      GCKCastContext.sharedInstance().discoveryManager.stopDiscovery()
      #endif
      result(true)
    case "openAirPlayRoutePicker":
      presentAirPlayRoutePicker()
      result(true)
    case "connectDevice":
      guard let args = call.arguments as? [String: Any],
            let deviceId = args["deviceId"] as? String,
            !deviceId.isEmpty else {
        result(
          FlutterError(
            code: "DEVICE_UNREACHABLE",
            message: "Invalid Cast deviceId.",
            details: nil
          )
        )
        return
      }
      #if canImport(GoogleCast)
      let discovery = GCKCastContext.sharedInstance().discoveryManager
      for index in 0..<discovery.deviceCount {
        let device = discovery.device(at: index)
        if device.deviceID == deviceId {
          GCKCastContext.sharedInstance().sessionManager.startSession(with: device)
          result(true)
          return
        }
      }
      #endif
      result(
        FlutterError(
          code: "DEVICE_UNREACHABLE",
          message: "Cast device not found.",
          details: nil
        )
      )
    case "disconnect":
      let args = call.arguments as? [String: Any]
      let stopRemote = (args?["stopRemotePlayback"] as? Bool) ?? true
      stopAirPlayPlayer()
      #if canImport(GoogleCast)
      GCKCastContext.sharedInstance().sessionManager.endSessionAndStopCasting(stopRemote)
      #endif
      airPlayConnectedDeviceName = nil
      emitSessionState(connectionState: "disconnected", playbackStatus: "idle")
      result(true)
    case "loadMedia":
      handleLoadMedia(call, result: result)
    case "play":
      if let player = airPlayPlayer {
        player.play()
        emitAirPlaySessionState()
        result(true)
        return
      }
      #if canImport(GoogleCast)
      if let client = GCKCastContext.sharedInstance().sessionManager.currentCastSession?.remoteMediaClient {
        client.play()
        result(true)
        return
      }
      #endif
      result(FlutterError(code: "SESSION_LOST", message: "No active Cast session.", details: nil))
    case "pause":
      if let player = airPlayPlayer {
        player.pause()
        emitAirPlaySessionState()
        result(true)
        return
      }
      #if canImport(GoogleCast)
      if let client = GCKCastContext.sharedInstance().sessionManager.currentCastSession?.remoteMediaClient {
        client.pause()
        result(true)
        return
      }
      #endif
      result(FlutterError(code: "SESSION_LOST", message: "No active Cast session.", details: nil))
    case "seek":
      guard let args = call.arguments as? [String: Any],
            let positionMs = args["positionMs"] as? NSNumber else {
        result(FlutterError(code: "SESSION_LOST", message: "Missing positionMs.", details: nil))
        return
      }
      let targetSeconds = max(0.0, positionMs.doubleValue / 1000.0)
      if let player = airPlayPlayer {
        let cmTime = CMTime(seconds: targetSeconds, preferredTimescale: 1000)
        player.seek(to: cmTime)
        emitAirPlaySessionState()
        result(true)
        return
      }
      #if canImport(GoogleCast)
      if let client = GCKCastContext.sharedInstance().sessionManager.currentCastSession?.remoteMediaClient {
        let options = GCKMediaSeekOptions()
        options.interval = targetSeconds
        client.seek(with: options)
        result(true)
        return
      }
      #endif
      result(FlutterError(code: "SESSION_LOST", message: "No active Cast session.", details: nil))
    case "setVolume":
      guard let args = call.arguments as? [String: Any],
            let volume = args["volume"] as? NSNumber else {
        result(FlutterError(code: "SESSION_LOST", message: "Missing volume.", details: nil))
        return
      }
      let clamped = min(max(volume.floatValue, 0.0), 1.0)
      if let player = airPlayPlayer {
        player.volume = clamped
        emitAirPlaySessionState()
        result(true)
        return
      }
      #if canImport(GoogleCast)
      if let session = GCKCastContext.sharedInstance().sessionManager.currentCastSession {
        session.setDeviceVolume(clamped)
        result(true)
        return
      }
      #endif
      result(FlutterError(code: "SESSION_LOST", message: "No active Cast session.", details: nil))
    case "selectTracks":
      handleSelectTracks(call, result: result)
    case "disposeService":
      dispose()
      result(true)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func handleLoadMedia(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard let args = call.arguments as? [String: Any],
          let urlString = args["mediaUrl"] as? String,
          let mediaUrl = URL(string: urlString) else {
      result(FlutterError(code: "MEDIA_LOAD_FAILED", message: "Invalid mediaUrl.", details: nil))
      return
    }
    let startPositionMs = (args["startPositionMs"] as? NSNumber)?.doubleValue ?? 0.0
    let autoPlay = (args["autoPlay"] as? Bool) ?? true

    if airPlayConnectedDeviceName != nil {
      loadMediaOnAirPlay(url: mediaUrl, startSeconds: max(0.0, startPositionMs / 1000.0), autoPlay: autoPlay)
      result(true)
      return
    }

    #if canImport(GoogleCast)
    if let client = GCKCastContext.sharedInstance().sessionManager.currentCastSession?.remoteMediaClient {
      let contentType = (args["contentType"] as? String) ?? "video/mp4"
      let title = (args["title"] as? String) ?? ""
      let metadata = GCKMediaMetadata(metadataType: .movie)
      metadata.setString(title, forKey: kGCKMetadataKeyTitle)
      if let artworkString = args["artworkUrl"] as? String,
         let artworkUrl = URL(string: artworkString) {
        metadata.addImage(GCKImage(url: artworkUrl, width: 1280, height: 720))
      }
      let infoBuilder = GCKMediaInformationBuilder(contentURL: mediaUrl)
      infoBuilder.streamType = .buffered
      infoBuilder.contentType = contentType
      infoBuilder.metadata = metadata
      let loadOptions = GCKMediaLoadOptions()
      loadOptions.autoplay = autoPlay
      loadOptions.playPosition = max(0.0, startPositionMs / 1000.0)
      client.loadMedia(infoBuilder.build(), with: loadOptions)
      result(true)
      return
    }
    #endif

    result(FlutterError(code: "SESSION_LOST", message: "No connected receiver.", details: nil))
  }

  private func handleSelectTracks(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any]
    let disableSubtitles = (args?["disableSubtitles"] as? Bool) ?? false
    let subtitleTrackId = (args?["subtitleTrackId"] as? NSNumber)?.intValue

    if let item = airPlayPlayer?.currentItem,
       let legibleGroup = item.asset.mediaSelectionGroup(forMediaCharacteristic: .legible) {
      if disableSubtitles {
        item.select(nil, in: legibleGroup)
      } else if let trackIndex = subtitleTrackId, trackIndex > 0, trackIndex <= legibleGroup.options.count {
        item.select(legibleGroup.options[trackIndex - 1], in: legibleGroup)
      }
      result(true)
      return
    }

    #if canImport(GoogleCast)
    if let client = GCKCastContext.sharedInstance().sessionManager.currentCastSession?.remoteMediaClient {
      if disableSubtitles {
        client.setActiveTrackIDs([])
      } else if let trackId = subtitleTrackId {
        client.setActiveTrackIDs([NSNumber(value: trackId)])
      }
      result(true)
      return
    }
    #endif

    result(true)
  }

  private func presentAirPlayRoutePicker() {
    DispatchQueue.main.async { [weak self] in
      guard let self = self else { return }
      let picker = self.airPlayRoutePickerView ?? AVRoutePickerView(frame: .zero)
      picker.prioritizesVideoDevices = true
      self.airPlayRoutePickerView = picker
      for subview in picker.subviews {
        if let button = subview as? UIButton {
          button.sendActions(for: .touchUpInside)
          break
        }
      }
    }
  }

  private func loadMediaOnAirPlay(url: URL, startSeconds: Double, autoPlay: Bool) {
    stopAirPlayPlayer()
    let playerItem = AVPlayerItem(url: url)
    let player = AVPlayer(playerItem: playerItem)
    player.allowsExternalPlayback = true
    player.usesExternalPlaybackWhileExternalScreenIsActive = true
    if startSeconds > 0 {
      player.seek(to: CMTime(seconds: startSeconds, preferredTimescale: 1000))
    }
    if autoPlay {
      player.play()
    }
    airPlayPlayer = player

    let interval = CMTime(seconds: 1.0, preferredTimescale: 1)
    airPlayTimeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] _ in
      self?.emitAirPlaySessionState()
    }
    emitAirPlaySessionState()
  }

  private func stopAirPlayPlayer() {
    if let observer = airPlayTimeObserver {
      airPlayPlayer?.removeTimeObserver(observer)
      airPlayTimeObserver = nil
    }
    airPlayPlayer?.pause()
    airPlayPlayer = nil
  }

  @objc private func handleAudioRouteChange(_ notification: Notification) {
    let outputs = AVAudioSession.sharedInstance().currentRoute.outputs
    if let airPlayOutput = outputs.first(where: { $0.portType == .airPlay }) {
      airPlayConnectedDeviceName = airPlayOutput.portName
      emitAirPlaySessionState()
    } else if airPlayConnectedDeviceName != nil {
      airPlayConnectedDeviceName = nil
      stopAirPlayPlayer()
      emitSessionState(connectionState: "disconnected", playbackStatus: "idle")
    }
  }

  private func emitAirPlaySessionState() {
    guard let deviceName = airPlayConnectedDeviceName else {
      emitSessionState(connectionState: "disconnected", playbackStatus: "idle")
      return
    }
    let player = airPlayPlayer
    let positionMs: Int
    let durationMs: Int
    let playbackStatus: String
    if let player = player {
      let currentSec = CMTimeGetSeconds(player.currentTime())
      positionMs = currentSec.isFinite && currentSec > 0 ? Int(currentSec * 1000.0) : 0
      if let duration = player.currentItem?.duration {
        let durSec = CMTimeGetSeconds(duration)
        durationMs = durSec.isFinite && durSec > 0 ? Int(durSec * 1000.0) : 0
      } else {
        durationMs = 0
      }
      switch player.timeControlStatus {
      case .playing:
        playbackStatus = "playing"
      case .waitingToPlayAtSpecifiedRate:
        playbackStatus = "buffering"
      case .paused:
        playbackStatus = "paused"
      @unknown default:
        playbackStatus = "idle"
      }
    } else {
      positionMs = 0
      durationMs = 0
      playbackStatus = "idle"
    }

    let devicePayload: [String: Any] = [
      "id": "airplay_\(deviceName)",
      "name": deviceName,
      "protocol": "airPlay",
    ]
    emitSessionState(
      connectionState: "connected",
      playbackStatus: playbackStatus,
      connectedDevice: devicePayload,
      positionMs: positionMs,
      durationMs: durationMs,
      volume: Double(player?.volume ?? 1.0)
    )
  }

  private func emitCurrentSessionState() {
    if airPlayConnectedDeviceName != nil {
      emitAirPlaySessionState()
      return
    }
    #if canImport(GoogleCast)
    if let session = GCKCastContext.sharedInstance().sessionManager.currentCastSession {
      emitSessionState(
        connectionState: "connected",
        playbackStatus: "idle",
        connectedDevice: buildGoogleCastDevicePayload(session.device),
        volume: Double(session.currentDeviceVolume),
        isMuted: session.currentDeviceMuted
      )
      return
    }
    #endif
    emitSessionState(connectionState: "disconnected", playbackStatus: "idle")
  }

  private func emitDiscoveredDevices() {
    var devices: [[String: Any]] = []
    #if canImport(GoogleCast)
    let discovery = GCKCastContext.sharedInstance().discoveryManager
    for index in 0..<discovery.deviceCount {
      let device = discovery.device(at: index)
      devices.append(buildGoogleCastDevicePayload(device))
    }
    #endif
    DispatchQueue.main.async { [weak self] in
      self?.eventSink?([
        "type": "devices",
        "devices": devices,
      ])
    }
  }

  #if canImport(GoogleCast)
  private func buildGoogleCastDevicePayload(_ device: GCKDevice) -> [String: Any] {
    var payload: [String: Any] = [
      "id": device.deviceID,
      "name": device.friendlyName ?? "Chromecast",
      "protocol": "googleCast",
      "modelName": device.modelName ?? "",
    ]
    if device.networkAddress.addressType == .IPv4,
       !device.networkAddress.ipAddress.isEmpty {
      payload["ipAddress"] = device.networkAddress.ipAddress
    }
    return payload
  }
  #endif

  private func emitSessionState(
    connectionState: String,
    playbackStatus: String,
    connectedDevice: [String: Any]? = nil,
    positionMs: Int = 0,
    durationMs: Int = 0,
    volume: Double = 1.0,
    isMuted: Bool = false
  ) {
    var payload: [String: Any] = [
      "type": "sessionState",
      "connectionState": connectionState,
      "playbackStatus": playbackStatus,
      "positionMs": positionMs,
      "durationMs": durationMs,
      "volume": volume,
      "isMuted": isMuted,
    ]
    if let device = connectedDevice {
      payload["connectedDevice"] = device
    }
    DispatchQueue.main.async { [weak self] in
      self?.eventSink?(payload)
    }
  }

  #if canImport(GoogleCast)
  private func initializeGoogleCastIfNeeded() {
    guard !castContextInitialized else { return }
    let criteria = GCKDiscoveryCriteria(applicationID: kGCKDefaultMediaReceiverApplicationID)
    let options = GCKCastOptions(discoveryCriteria: criteria)
    GCKCastContext.setSharedInstanceWith(options)
    castContextInitialized = true
  }
  #endif

  func dispose() {
    NotificationCenter.default.removeObserver(self)
    stopAirPlayPlayer()
    methodChannel.setMethodCallHandler(nil)
    eventChannel.setStreamHandler(nil)
    eventSink = nil
  }
}

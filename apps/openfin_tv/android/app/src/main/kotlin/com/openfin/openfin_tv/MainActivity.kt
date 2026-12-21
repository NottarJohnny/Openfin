package com.openfin.openfin_tv

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/**
 * Minimal Android TV / Fire TV [FlutterActivity] registering only the
 * zero-dependency [OpenfinNetworkMonitorBridge] for non-destructive WireGuard
 * UDP rebind notifications.
 *
 * Intentionally excludes Google Play Services Cast, MediaRouter, Camera, and
 * mobile PiP/brightness hooks so 32-bit Fire TV sticks and GMS-free Android TV
 * devices launch cleanly with zero missing-library crashes.
 */
class MainActivity : FlutterActivity() {
    private var networkMonitorBridge: OpenfinNetworkMonitorBridge? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        networkMonitorBridge?.dispose()
        networkMonitorBridge = OpenfinNetworkMonitorBridge(
            context = applicationContext,
            binaryMessenger = flutterEngine.dartExecutor.binaryMessenger,
        )
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        networkMonitorBridge?.dispose()
        networkMonitorBridge = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}

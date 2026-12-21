package com.openfin.openfin_mobile

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Native Android MethodChannel/EventChannel bridge managing
 * [OpenfinVpnCastRelayService] strictly while WireGuard VPN Cast relaying is
 * active (`ADR-0015`).
 *
 * - `MethodChannel("com.openfin.openfin_mobile/vpn_cast_foreground")`:
 *   starts and stops [OpenfinVpnCastRelayService], checks/requests Android 13+
 *   `POST_NOTIFICATIONS` non-destructively, and catches `IllegalStateException`
 *   (including Android 12+ `ForegroundServiceStartNotAllowedException` without
 *   referencing API 31 symbols directly) cleanly so Flutter can abort relay
 *   startup without leaking sockets or locks.
 * - `EventChannel("com.openfin.openfin_mobile/vpn_cast_foreground_events")`:
 *   forwards `"disconnectRequested"` whenever the user taps **Disconnect** on
 *   the persistent notification.
 */
class OpenfinVpnCastForegroundBridge(
    private val activity: Activity,
    binaryMessenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {
    companion object {
        private const val METHOD_CHANNEL = "com.openfin.openfin_mobile/vpn_cast_foreground"
        private const val EVENT_CHANNEL = "com.openfin.openfin_mobile/vpn_cast_foreground_events"
        private const val EVENT_DISCONNECT_REQUESTED = "disconnectRequested"
        private const val REQUEST_CODE_POST_NOTIFICATIONS = 5504
    }

    private val methodChannel = MethodChannel(binaryMessenger, METHOD_CHANNEL)
    private val eventChannel = EventChannel(binaryMessenger, EVENT_CHANNEL)
    private val mainHandler = Handler(Looper.getMainLooper())
    private var eventSink: EventChannel.EventSink? = null

    init {
        methodChannel.setMethodCallHandler(this)
        eventChannel.setStreamHandler(this)
        OpenfinVpnCastRelayService.disconnectListener = {
            if (Looper.myLooper() == Looper.getMainLooper()) {
                val sink = eventSink
                if (sink != null) {
                    sink.success(EVENT_DISCONNECT_REQUESTED)
                    true
                } else {
                    false
                }
            } else {
                mainHandler.post {
                    eventSink?.success(EVENT_DISCONNECT_REQUESTED)
                }
                eventSink != null
            }
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "startForegroundRelay" -> {
                val deviceName = call.argument<String>("deviceName")?.trim().orEmpty()
                val mediaTitle = call.argument<String>("mediaTitle")?.trim()
                requestNotificationPermissionIfNeeded()

                val serviceIntent = Intent(
                    activity.applicationContext,
                    OpenfinVpnCastRelayService::class.java,
                ).apply {
                    action = OpenfinVpnCastRelayService.ACTION_START
                    putExtra(OpenfinVpnCastRelayService.EXTRA_DEVICE_NAME, deviceName)
                    if (!mediaTitle.isNullOrEmpty()) {
                        putExtra(OpenfinVpnCastRelayService.EXTRA_MEDIA_TITLE, mediaTitle)
                    }
                }

                try {
                    ContextCompat.startForegroundService(
                        activity.applicationContext,
                        serviceIntent,
                    )
                    result.success(true)
                } catch (securityError: SecurityException) {
                    result.error(
                        "FOREGROUND_SERVICE_START_FAILED",
                        securityError.message
                            ?: "SecurityException starting VPN Cast foreground service.",
                        null,
                    )
                } catch (illegalState: IllegalStateException) {
                    // WHY: Catching `IllegalStateException` handles both API 24–30
                    // background start rejections and API 31+
                    // `ForegroundServiceStartNotAllowedException` (a subclass of
                    // `IllegalStateException`) without referencing API 31 classes
                    // that would fail verification on Android API 24–30 devices.
                    result.error(
                        "FOREGROUND_SERVICE_START_FAILED",
                        illegalState.message
                            ?: "Android denied VPN Cast foreground service start.",
                        null,
                    )
                }
            }
            "stopForegroundRelay" -> {
                stopForegroundServiceBestEffort()
                result.success(true)
            }
            "disposeService" -> {
                dispose()
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    private fun requestNotificationPermissionIfNeeded() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            return
        }
        val granted = ContextCompat.checkSelfPermission(
            activity,
            Manifest.permission.POST_NOTIFICATIONS,
        ) == PackageManager.PERMISSION_GRANTED
        if (!granted && !activity.isFinishing && !activity.isDestroyed) {
            try {
                ActivityCompat.requestPermissions(
                    activity,
                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                    REQUEST_CODE_POST_NOTIFICATIONS,
                )
            } catch (_: RuntimeException) {
                // Non-destructive: FGS mediaPlayback promotion proceeds safely.
            }
        }
    }

    private fun stopForegroundServiceBestEffort() {
        try {
            val stopIntent = Intent(
                activity.applicationContext,
                OpenfinVpnCastRelayService::class.java,
            ).apply {
                action = OpenfinVpnCastRelayService.ACTION_STOP
            }
            activity.applicationContext.stopService(stopIntent)
        } catch (_: RuntimeException) {
            // Service was not running.
        }
    }

    fun dispose() {
        OpenfinVpnCastRelayService.disconnectListener = null
        stopForegroundServiceBestEffort()
        methodChannel.setMethodCallHandler(null)
        eventChannel.setStreamHandler(null)
        eventSink = null
    }
}

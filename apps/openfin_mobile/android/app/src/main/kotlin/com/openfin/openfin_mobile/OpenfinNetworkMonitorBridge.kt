package com.openfin.openfin_mobile

import android.content.Context
import android.net.ConnectivityManager
import android.net.LinkProperties
import android.net.Network
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel

/**
 * Zero-dependency native Android OS network-path observer bridging
 * [ConnectivityManager.registerDefaultNetworkCallback] (using the existing
 * `ACCESS_NETWORK_STATE` permission) to Flutter's
 * `EventChannel("com.openfin.openfin_mobile/network_events")`.
 *
 * Emits `'networkChanged'`, `'connectivityLost'`, or `'connectivityRestored'`
 * on the Android main thread so Openfin's `NetworkTransportNotifier` can
 * trigger non-destructive WireGuard UDP socket rebinding (`BindUpdate`) across
 * Wi-Fi <-> 5G/LTE handoffs and DHCP renewals.
 */
class OpenfinNetworkMonitorBridge(
    private val context: Context,
    binaryMessenger: BinaryMessenger,
) : EventChannel.StreamHandler {
    companion object {
        private const val EVENT_CHANNEL = "com.openfin.openfin_mobile/network_events"
        private const val EVENT_NETWORK_CHANGED = "networkChanged"
        private const val EVENT_CONNECTIVITY_LOST = "connectivityLost"
        private const val EVENT_CONNECTIVITY_RESTORED = "connectivityRestored"
    }

    private val eventChannel = EventChannel(binaryMessenger, EVENT_CHANNEL)
    private val mainHandler = Handler(Looper.getMainLooper())
    private val stateLock = Any()

    private var eventSink: EventChannel.EventSink? = null
    private var isCallbackRegistered = false
    private var hasObservedInitialNetwork = false
    private var isConnectivityLost = false
    private var activeNetwork: Network? = null
    private var lastLinkSignature: String? = null

    private val networkCallback = object : ConnectivityManager.NetworkCallback() {
        override fun onAvailable(network: Network) {
            val eventToDispatch: String? = synchronized(stateLock) {
                if (!hasObservedInitialNetwork) {
                    hasObservedInitialNetwork = true
                    activeNetwork = network
                    isConnectivityLost = false
                    null
                } else if (isConnectivityLost) {
                    isConnectivityLost = false
                    activeNetwork = network
                    lastLinkSignature = null
                    EVENT_CONNECTIVITY_RESTORED
                } else if (activeNetwork != network) {
                    activeNetwork = network
                    lastLinkSignature = null
                    EVENT_NETWORK_CHANGED
                } else {
                    null
                }
            }
            if (eventToDispatch != null) {
                dispatchEvent(eventToDispatch)
            }
        }

        override fun onLost(network: Network) {
            val shouldDispatchLost = synchronized(stateLock) {
                if (activeNetwork == null || activeNetwork == network) {
                    activeNetwork = null
                    lastLinkSignature = null
                    isConnectivityLost = true
                    hasObservedInitialNetwork
                } else {
                    false
                }
            }
            if (shouldDispatchLost) {
                dispatchEvent(EVENT_CONNECTIVITY_LOST)
            }
        }

        override fun onLinkPropertiesChanged(
            network: Network,
            linkProperties: LinkProperties,
        ) {
            val signature = buildLinkSignature(linkProperties)
            val shouldDispatchChanged = synchronized(stateLock) {
                if (!hasObservedInitialNetwork || isConnectivityLost || activeNetwork != network) {
                    false
                } else if (lastLinkSignature == null) {
                    // Capture initial link properties for the newly active network
                    // without emitting a duplicate initial roaming notification.
                    lastLinkSignature = signature
                    false
                } else if (lastLinkSignature != signature) {
                    lastLinkSignature = signature
                    true
                } else {
                    false
                }
            }
            if (shouldDispatchChanged) {
                dispatchEvent(EVENT_NETWORK_CHANGED)
            }
        }
    }

    init {
        eventChannel.setStreamHandler(this)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        registerCallback()
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
        unregisterCallback()
    }

    fun dispose() {
        eventSink = null
        unregisterCallback()
        eventChannel.setStreamHandler(null)
    }

    private fun registerCallback() {
        if (isCallbackRegistered || Build.VERSION.SDK_INT < Build.VERSION_CODES.N) {
            return
        }
        val connectivityManager =
            context.applicationContext.getSystemService(Context.CONNECTIVITY_SERVICE)
                as? ConnectivityManager ?: return
        synchronized(stateLock) {
            hasObservedInitialNetwork = false
            isConnectivityLost = false
            activeNetwork = null
            lastLinkSignature = null
        }
        try {
            connectivityManager.registerDefaultNetworkCallback(networkCallback)
            isCallbackRegistered = true
        } catch (_: SecurityException) {
            // Gracefully degrade if ACCESS_NETWORK_STATE is restricted by host policy.
        } catch (_: RuntimeException) {
            // Gracefully degrade if Android rejects callback registration.
        }
    }

    private fun unregisterCallback() {
        if (!isCallbackRegistered) {
            return
        }
        val connectivityManager =
            context.applicationContext.getSystemService(Context.CONNECTIVITY_SERVICE)
                as? ConnectivityManager
        try {
            connectivityManager?.unregisterNetworkCallback(networkCallback)
        } catch (_: IllegalArgumentException) {
            // Callback was already unregistered by the OS.
        } finally {
            isCallbackRegistered = false
        }
    }

    private fun dispatchEvent(eventName: String) {
        mainHandler.post {
            eventSink?.success(eventName)
        }
    }

    private fun buildLinkSignature(linkProperties: LinkProperties): String {
        val interfaceName = linkProperties.interfaceName ?: ""
        val addresses = linkProperties.linkAddresses
            .mapNotNull { it.address?.hostAddress }
            .sorted()
            .joinToString(",")
        return "$interfaceName|$addresses"
    }
}

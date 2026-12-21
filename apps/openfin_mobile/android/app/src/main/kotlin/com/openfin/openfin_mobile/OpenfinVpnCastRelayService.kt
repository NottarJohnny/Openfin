package com.openfin.openfin_mobile

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat
import com.google.android.gms.cast.framework.CastContext
import com.google.android.gms.common.ConnectionResult
import com.google.android.gms.common.GoogleApiAvailability

/**
 * Dedicated Android Foreground Service (`foregroundServiceType="mediaPlayback"`)
 * keeping the embedded Go `openfin_wg_netstack` LAN Cast relay responsive while
 * the user locks the screen or switches apps during an active WireGuard VPN
 * Cast session (`ADR-0015`).
 *
 * ### Efficiency & Lock Cleanup Invariants (`ADR-0014`)
 * - Started **strictly** when an active VPN Cast relay session is running
 *   (`0` idle background services, `0` locks during local playback or Web Cast).
 * - Acquires a non-reference-counted `WifiLock` (`WIFI_MODE_FULL_LOW_LATENCY`
 *   on API 29+, `WIFI_MODE_FULL_HIGH_PERF` on API 24–28) and a partial
 *   `WakeLock` (`"Openfin:VpnCastRelayWakeLock"`), releasing both
 *   unconditionally in `ACTION_STOP`, `ACTION_DISCONNECT`, `onTaskRemoved()`,
 *   and `onDestroy()`.
 */
class OpenfinVpnCastRelayService : Service() {
    companion object {
        const val ACTION_START = "com.openfin.openfin_mobile.action.START_VPN_CAST_RELAY"
        const val ACTION_STOP = "com.openfin.openfin_mobile.action.STOP_VPN_CAST_RELAY"
        const val ACTION_DISCONNECT = "com.openfin.openfin_mobile.action.DISCONNECT_VPN_CAST_RELAY"
        const val EXTRA_DEVICE_NAME = "deviceName"
        const val EXTRA_MEDIA_TITLE = "mediaTitle"

        private const val NOTIFICATION_CHANNEL_ID = "openfin_vpn_cast_relay"
        private const val NOTIFICATION_ID = 5501
        private const val REQUEST_CODE_OPEN_APP = 5502
        private const val REQUEST_CODE_DISCONNECT = 5503
        private const val WIFI_LOCK_TAG = "Openfin:VpnCastRelayWifiLock"
        private const val WAKE_LOCK_TAG = "Openfin:VpnCastRelayWakeLock"

        @Volatile
        var disconnectListener: (() -> Boolean)? = null
    }

    private var wifiLock: WifiManager.WifiLock? = null
    private var wakeLock: PowerManager.WakeLock? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_START -> {
                val deviceName = intent.getStringExtra(EXTRA_DEVICE_NAME)
                    ?.trim()
                    .takeUnless { it.isNullOrEmpty() }
                    ?: "Chromecast"
                val mediaTitle = intent.getStringExtra(EXTRA_MEDIA_TITLE)?.trim()
                ensureNotificationChannel()
                val notification = buildNotification(
                    deviceName = deviceName,
                    mediaTitle = mediaTitle,
                )
                // WHY: Android 14+ (API 34) requires passing the declared
                // `FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK` flag explicitly when
                // promoting a service to foreground.
                val serviceType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
                } else {
                    0
                }
                try {
                    ServiceCompat.startForeground(
                        this,
                        NOTIFICATION_ID,
                        notification,
                        serviceType,
                    )
                } catch (_: SecurityException) {
                    releaseLocks()
                    stopSelf()
                    return START_NOT_STICKY
                } catch (_: IllegalStateException) {
                    // WHY: Protects against Android 12+ background FGS promotion
                    // rejections without crashing the process or leaking locks.
                    releaseLocks()
                    stopSelf()
                    return START_NOT_STICKY
                }
                acquireLocks()
            }
            ACTION_DISCONNECT -> {
                releaseLocks()
                // WHY: `onStartCommand` runs on the Android main looper. Notify
                // Flutter synchronously BEFORE ending any native Cast session so
                // `PlayerSessionNotifier` processes the intentional disconnect
                // (and pauses local playback when backgrounded) ahead of native
                // `cast_events` emitting `disconnected`. If Flutter is detached,
                // end the native Cast session directly as a safety fallback.
                val listener = disconnectListener
                val handledByFlutter = listener?.invoke() == true
                if (!handledByFlutter) {
                    endNativeCastSessionBestEffort()
                }
                ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
                stopSelf()
            }
            ACTION_STOP -> {
                releaseLocks()
                ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
                stopSelf()
            }
            else -> {
                releaseLocks()
                stopSelf()
            }
        }
        return START_NOT_STICKY
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        releaseLocks()
        endNativeCastSessionBestEffort()
        ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
        stopSelf()
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        releaseLocks()
        super.onDestroy()
    }

    private fun ensureNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return
        }
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            ?: return
        val channel = NotificationChannel(
            NOTIFICATION_CHANNEL_ID,
            getString(R.string.vpn_cast_notification_channel_name),
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = getString(R.string.vpn_cast_notification_channel_description)
            setShowBadge(false)
        }
        manager.createNotificationChannel(channel)
    }

    private fun buildNotification(deviceName: String, mediaTitle: String?): Notification {
        val launchIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val contentPendingIntent = PendingIntent.getActivity(
            this,
            REQUEST_CODE_OPEN_APP,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val disconnectIntent = Intent(this, OpenfinVpnCastRelayService::class.java).apply {
            action = ACTION_DISCONNECT
        }
        val disconnectPendingIntent = PendingIntent.getService(
            this,
            REQUEST_CODE_DISCONNECT,
            disconnectIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val relayingSummary = getString(R.string.vpn_cast_notification_body, deviceName)
        val contentText = if (!mediaTitle.isNullOrEmpty()) {
            "$relayingSummary • $mediaTitle"
        } else {
            relayingSummary
        }

        return NotificationCompat.Builder(this, NOTIFICATION_CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(getString(R.string.vpn_cast_notification_title))
            .setContentText(contentText)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setContentIntent(contentPendingIntent)
            .addAction(
                0,
                getString(R.string.vpn_cast_notification_action_disconnect),
                disconnectPendingIntent,
            )
            .build()
    }

    private fun acquireLocks() {
        try {
            if (wifiLock == null) {
                val wifiManager =
                    applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
                if (wifiManager != null) {
                    // WHY: Android 10 (API 29) deprecated WIFI_MODE_FULL_HIGH_PERF in
                    // favor of WIFI_MODE_FULL_LOW_LATENCY for active LAN streaming.
                    val lockMode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                        WifiManager.WIFI_MODE_FULL_LOW_LATENCY
                    } else {
                        @Suppress("DEPRECATION")
                        WifiManager.WIFI_MODE_FULL_HIGH_PERF
                    }
                    wifiLock = wifiManager.createWifiLock(lockMode, WIFI_LOCK_TAG).apply {
                        setReferenceCounted(false)
                    }
                }
            }
            if (wifiLock?.isHeld == false) {
                wifiLock?.acquire()
            }
        } catch (_: SecurityException) {
            // Gracefully continue if host policy restricts WifiLock acquisition.
        } catch (_: RuntimeException) {
            // Gracefully continue if WifiManager rejects lock acquisition.
        }

        try {
            if (wakeLock == null) {
                val powerManager =
                    applicationContext.getSystemService(Context.POWER_SERVICE) as? PowerManager
                if (powerManager != null) {
                    wakeLock = powerManager.newWakeLock(
                        PowerManager.PARTIAL_WAKE_LOCK,
                        WAKE_LOCK_TAG,
                    ).apply {
                        setReferenceCounted(false)
                    }
                }
            }
            if (wakeLock?.isHeld == false) {
                wakeLock?.acquire()
            }
        } catch (_: SecurityException) {
            // Gracefully continue if host policy restricts WakeLock acquisition.
        } catch (_: RuntimeException) {
            // Gracefully continue if PowerManager rejects lock acquisition.
        }
    }

    private fun releaseLocks() {
        try {
            if (wifiLock?.isHeld == true) {
                wifiLock?.release()
            }
        } catch (_: RuntimeException) {
            // Lock already released by system.
        } finally {
            wifiLock = null
        }

        try {
            if (wakeLock?.isHeld == true) {
                wakeLock?.release()
            }
        } catch (_: RuntimeException) {
            // Lock already released by system.
        } finally {
            wakeLock = null
        }
    }

    private fun endNativeCastSessionBestEffort() {
        try {
            val availability = GoogleApiAvailability.getInstance()
                .isGooglePlayServicesAvailable(applicationContext)
            if (availability == ConnectionResult.SUCCESS) {
                CastContext.getSharedInstance(applicationContext)
                    .sessionManager
                    .endCurrentSession(true)
            }
        } catch (_: Exception) {
            // Best-effort safety net if CastContext is unavailable.
        }
    }
}

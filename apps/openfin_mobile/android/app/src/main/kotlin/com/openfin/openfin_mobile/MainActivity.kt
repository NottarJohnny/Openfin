package com.openfin.openfin_mobile

import android.app.PictureInPictureParams
import android.content.Context
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.media.AudioManager
import android.os.Build
import android.util.Rational
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.math.roundToInt

/**
 * Host Android [FlutterFragmentActivity] exposing Openfin's native player
 * bridges (PiP, Volume, and Google Cast).
 *
 * Uses [FlutterFragmentActivity] as required by the Google Cast SDK's
 * `CastContext` / `MediaRouter` lifecycle.
 *
 * - `MethodChannel("com.openfin.openfin_mobile/pip")`:
 *   - API 26+ (Android 8.0+): supports manual [enterPictureInPictureMode].
 *   - API 31+ (Android 12+): supports seamless automatic PiP via
 *     `PictureInPictureParams.Builder.setAutoEnterEnabled(...)` strictly while
 *     video playback is active.
 * - `MethodChannel("com.openfin.openfin_mobile/volume")`:
 *   - Reads and updates `AudioManager.STREAM_MUSIC` without showing Android's
 *     system volume toast so Openfin's Liquid Glass volume bar stays clean.
 * - `MethodChannel("com.openfin.openfin_mobile/cast")` &
 *   `EventChannel("com.openfin.openfin_mobile/cast_events")`:
 *   - Google Cast receiver discovery, session handoff, and remote control.
 */
class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val PIP_CHANNEL = "com.openfin.openfin_mobile/pip"
        private const val VOLUME_CHANNEL = "com.openfin.openfin_mobile/volume"
    }

    private var pipChannel: MethodChannel? = null
    private var castBridge: OpenfinCastBridge? = null
    private var vpnCastForegroundBridge: OpenfinVpnCastForegroundBridge? = null
    private var networkMonitorBridge: OpenfinNetworkMonitorBridge? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        pipChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PIP_CHANNEL).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "isPipSupported" -> {
                        val isSupported = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                            packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)
                        result.success(isSupported)
                    }
                    "enterPip" -> {
                        if (isFinishing || isDestroyed ||
                            Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                            !packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)
                        ) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        val numerator = (call.argument<Number>("numerator")?.toInt() ?: 16).coerceAtLeast(1)
                        val denominator = (call.argument<Number>("denominator")?.toInt() ?: 9).coerceAtLeast(1)
                        val params = buildPipParams(
                            numerator = numerator,
                            denominator = denominator,
                            autoEnterEnabled = null,
                        )
                        try {
                            val entered = enterPictureInPictureMode(params)
                            result.success(entered)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                    "configureAutoPip" -> {
                        if (!isFinishing && !isDestroyed &&
                            Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                            packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)
                        ) {
                            val isEnabled = call.argument<Boolean>("isEnabled") ?: false
                            val numerator = (call.argument<Number>("numerator")?.toInt() ?: 16).coerceAtLeast(1)
                            val denominator = (call.argument<Number>("denominator")?.toInt() ?: 9).coerceAtLeast(1)
                            val params = buildPipParams(
                                numerator = numerator,
                                denominator = denominator,
                                autoEnterEnabled = isEnabled,
                            )
                            try {
                                setPictureInPictureParams(params)
                            } catch (_: Exception) {
                                result.success(false)
                                return@setMethodCallHandler
                            }
                        }
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, VOLUME_CHANNEL).setMethodCallHandler { call, result ->
            val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
            if (audioManager == null) {
                result.error("AUDIO_MANAGER_UNAVAILABLE", "Android AudioManager is unavailable.", null)
                return@setMethodCallHandler
            }

            when (call.method) {
                "getVolume" -> {
                    val maxVolume = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                    if (maxVolume <= 0) {
                        result.success(0.5)
                        return@setMethodCallHandler
                    }
                    val currentVolume = audioManager.getStreamVolume(AudioManager.STREAM_MUSIC)
                    result.success((currentVolume.toDouble() / maxVolume.toDouble()).coerceIn(0.0, 1.0))
                }
                "setVolume" -> {
                    val rawVolume = call.argument<Number>("volume")?.toDouble()
                    if (rawVolume == null || !rawVolume.isFinite()) {
                        result.error("INVALID_VOLUME", "Volume must be a finite number.", null)
                        return@setMethodCallHandler
                    }
                    val requestedVolume = rawVolume.coerceIn(0.0, 1.0)
                    val maxVolume = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                    if (maxVolume > 0) {
                        val targetIndex = (requestedVolume * maxVolume).roundToInt().coerceIn(0, maxVolume)
                        try {
                            // Use flags = 0 to suppress Android's duplicate system volume HUD while
                            // Openfin renders its own Liquid Glass vertical volume indicator.
                            audioManager.setStreamVolume(AudioManager.STREAM_MUSIC, targetIndex, 0)
                        } catch (securityError: SecurityException) {
                            result.error("VOLUME_SECURITY_ERROR", securityError.message, null)
                            return@setMethodCallHandler
                        }
                    }
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        castBridge?.dispose()
        castBridge = OpenfinCastBridge(this, flutterEngine.dartExecutor.binaryMessenger)

        vpnCastForegroundBridge?.dispose()
        vpnCastForegroundBridge = OpenfinVpnCastForegroundBridge(
            this,
            flutterEngine.dartExecutor.binaryMessenger,
        )

        networkMonitorBridge?.dispose()
        networkMonitorBridge = OpenfinNetworkMonitorBridge(this, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        networkMonitorBridge?.dispose()
        networkMonitorBridge = null
        vpnCastForegroundBridge?.dispose()
        vpnCastForegroundBridge = null
        castBridge?.dispose()
        castBridge = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onPictureInPictureModeChanged(
        isInPictureInPictureMode: Boolean,
        newConfig: Configuration,
    ) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        pipChannel?.invokeMethod("onPipModeChanged", isInPictureInPictureMode)
    }

    private fun buildPipParams(
        numerator: Int,
        denominator: Int,
        autoEnterEnabled: Boolean?,
    ): PictureInPictureParams {
        val aspectRatio = clampPipAspectRatio(numerator, denominator)
        val builder = PictureInPictureParams.Builder().setAspectRatio(aspectRatio)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && autoEnterEnabled != null) {
            builder.setAutoEnterEnabled(autoEnterEnabled)
        }
        return builder.build()
    }

    // Android PiP enforces aspect ratios between 1:2.39 and 2.39:1; clamping
    // ultra-wide or vertical videos prevents IllegalArgumentException crashes.
    private fun clampPipAspectRatio(numerator: Int, denominator: Int): Rational {
        val ratio = numerator.toDouble() / denominator.toDouble()
        return when {
            ratio < 0.45 -> Rational(45, 100)
            ratio > 2.35 -> Rational(235, 100)
            else -> Rational(numerator, denominator)
        }
    }
}

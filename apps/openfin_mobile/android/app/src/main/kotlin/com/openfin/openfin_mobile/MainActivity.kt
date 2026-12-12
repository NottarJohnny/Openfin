package com.openfin.openfin_mobile

import android.app.PictureInPictureParams
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.os.Build
import android.util.Rational
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Host Android [FlutterActivity] exposing Openfin's Picture-in-Picture bridge
 * over `MethodChannel("com.openfin.openfin_mobile/pip")`.
 *
 * - API 26+ (Android 8.0+): supports manual [enterPictureInPictureMode].
 * - API 31+ (Android 12+): supports seamless automatic PiP via
 *   `PictureInPictureParams.Builder.setAutoEnterEnabled(...)` strictly while
 *   video playback is active.
 */
class MainActivity : FlutterActivity() {
    companion object {
        private const val PIP_CHANNEL = "com.openfin.openfin_mobile/pip"
    }

    private var pipChannel: MethodChannel? = null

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
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                            !packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)
                        ) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        val numerator = (call.argument<Int>("numerator") ?: 16).coerceAtLeast(1)
                        val denominator = (call.argument<Int>("denominator") ?: 9).coerceAtLeast(1)
                        val params = buildPipParams(
                            numerator = numerator,
                            denominator = denominator,
                            autoEnterEnabled = null,
                        )
                        val entered = enterPictureInPictureMode(params)
                        result.success(entered)
                    }
                    "configureAutoPip" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                            packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)
                        ) {
                            val isEnabled = call.argument<Boolean>("isEnabled") ?: false
                            val numerator = (call.argument<Int>("numerator") ?: 16).coerceAtLeast(1)
                            val denominator = (call.argument<Int>("denominator") ?: 9).coerceAtLeast(1)
                            val params = buildPipParams(
                                numerator = numerator,
                                denominator = denominator,
                                autoEnterEnabled = isEnabled,
                            )
                            setPictureInPictureParams(params)
                        }
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
        }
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

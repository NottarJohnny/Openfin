package com.openfin.openfin_mobile

import android.content.Context
import android.net.Uri
import android.os.Handler
import android.os.Looper
import androidx.mediarouter.media.MediaControlIntent
import androidx.mediarouter.media.MediaRouteSelector
import androidx.mediarouter.media.MediaRouter
import com.google.android.gms.cast.CastDevice
import com.google.android.gms.cast.CastMediaControlIntent
import com.google.android.gms.cast.MediaInfo
import com.google.android.gms.cast.MediaLoadRequestData
import com.google.android.gms.cast.MediaMetadata
import com.google.android.gms.cast.MediaSeekOptions
import com.google.android.gms.cast.MediaStatus
import com.google.android.gms.cast.MediaTrack
import com.google.android.gms.cast.framework.CastContext
import com.google.android.gms.cast.framework.CastSession
import com.google.android.gms.cast.framework.SessionManager
import com.google.android.gms.cast.framework.SessionManagerListener
import com.google.android.gms.cast.framework.media.RemoteMediaClient
import com.google.android.gms.common.ConnectionResult
import com.google.android.gms.common.GoogleApiAvailability
import com.google.android.gms.common.images.WebImage
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.net.Inet4Address

/**
 * Native Android Google Cast bridge connecting Openfin's Flutter
 * `MethodChannelPlayerCastService` to `CastContext`, `MediaRouter`,
 * `SessionManager`, and `RemoteMediaClient`.
 */
class OpenfinCastBridge(
    private val context: Context,
    binaryMessenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {
    companion object {
        private const val METHOD_CHANNEL = "com.openfin.openfin_mobile/cast"
        private const val EVENT_CHANNEL = "com.openfin.openfin_mobile/cast_events"
        private const val POSITION_POLL_INTERVAL_MS = 1000L
    }

    private val methodChannel = MethodChannel(binaryMessenger, METHOD_CHANNEL)
    private val eventChannel = EventChannel(binaryMessenger, EVENT_CHANNEL)
    private val mainHandler = Handler(Looper.getMainLooper())

    private var eventSink: EventChannel.EventSink? = null
    private var mediaRouter: MediaRouter? = null
    private var routeSelector: MediaRouteSelector? = null
    private var isDiscovering = false
    private var activeCastSession: CastSession? = null
    private var trackedRemoteClient: RemoteMediaClient? = null

    private val positionPollRunnable = object : Runnable {
        override fun run() {
            if (activeCastSession != null) {
                emitSessionState("connected")
                mainHandler.postDelayed(this, POSITION_POLL_INTERVAL_MS)
            }
        }
    }

    private val mediaRouterCallback = object : MediaRouter.Callback() {
        override fun onRouteAdded(router: MediaRouter, route: MediaRouter.RouteInfo) {
            emitDiscoveredDevices()
        }

        override fun onRouteRemoved(router: MediaRouter, route: MediaRouter.RouteInfo) {
            emitDiscoveredDevices()
        }

        override fun onRouteChanged(router: MediaRouter, route: MediaRouter.RouteInfo) {
            emitDiscoveredDevices()
        }
    }

    private val remoteMediaCallback = object : RemoteMediaClient.Callback() {
        override fun onStatusUpdated() {
            emitSessionState("connected")
        }

        override fun onMetadataUpdated() {
            emitSessionState("connected")
        }
    }

    private val sessionManagerListener = object : SessionManagerListener<CastSession> {
        override fun onSessionStarting(session: CastSession) {
            activeCastSession = session
            emitSessionState("connecting")
        }

        override fun onSessionStarted(session: CastSession, sessionId: String) {
            attachSession(session)
            emitSessionState("connected")
        }

        override fun onSessionStartFailed(session: CastSession, error: Int) {
            detachSession()
            emitSessionState(
                connectionState = "error",
                errorCode = "DEVICE_UNREACHABLE",
                errorMessage = "Cast session start failed (code $error).",
            )
        }

        override fun onSessionEnding(session: CastSession) {
            emitSessionState("disconnecting")
        }

        override fun onSessionEnded(session: CastSession, error: Int) {
            detachSession()
            emitSessionState(
                connectionState = "disconnected",
                errorCode = if (error != 0) "SESSION_LOST" else null,
                errorMessage = if (error != 0) "Cast session ended (code $error)." else null,
            )
        }

        override fun onSessionResuming(session: CastSession, sessionId: String) {
            activeCastSession = session
            emitSessionState("connecting")
        }

        override fun onSessionResumed(session: CastSession, wasSuspended: Boolean) {
            attachSession(session)
            emitSessionState("connected")
        }

        override fun onSessionResumeFailed(session: CastSession, error: Int) {
            detachSession()
            emitSessionState("disconnected")
        }

        override fun onSessionSuspended(session: CastSession, reason: Int) {
            emitSessionState("connecting")
        }
    }

    init {
        methodChannel.setMethodCallHandler(this)
        eventChannel.setStreamHandler(this)
        initializeCastContextIfAvailable()
    }

    private fun initializeCastContextIfAvailable() {
        val castContext = getCastContextOrNull() ?: return
        routeSelector = MediaRouteSelector.Builder()
            .addControlCategory(
                CastMediaControlIntent.categoryForCast(
                    CastMediaControlIntent.DEFAULT_MEDIA_RECEIVER_APPLICATION_ID,
                ),
            )
            .addControlCategory(MediaControlIntent.CATEGORY_REMOTE_PLAYBACK)
            .build()
        mediaRouter = MediaRouter.getInstance(context)
        castContext.sessionManager.addSessionManagerListener(
            sessionManagerListener,
            CastSession::class.java,
        )
        castContext.sessionManager.currentCastSession?.let { existing ->
            attachSession(existing)
        }
    }

    private fun getCastContextOrNull(): CastContext? {
        val availability = GoogleApiAvailability.getInstance()
            .isGooglePlayServicesAvailable(context)
        if (availability != ConnectionResult.SUCCESS) {
            return null
        }
        return try {
            CastContext.getSharedInstance(context)
        } catch (_: Exception) {
            null
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        emitDiscoveredDevices()
        emitSessionState(if (activeCastSession != null) "connected" else "disconnected")
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isCastSupported" -> {
                result.success(getCastContextOrNull() != null)
            }
            "startDiscovery" -> {
                val router = mediaRouter
                val selector = routeSelector
                if (router == null || selector == null) {
                    result.error("UNSUPPORTED", "Google Cast SDK is unavailable.", null)
                    return
                }
                if (!isDiscovering) {
                    router.addCallback(
                        selector,
                        mediaRouterCallback,
                        MediaRouter.CALLBACK_FLAG_PERFORM_ACTIVE_SCAN,
                    )
                    isDiscovering = true
                }
                emitDiscoveredDevices()
                result.success(true)
            }
            "stopDiscovery" -> {
                stopDiscoveryInternal()
                result.success(true)
            }
            "connectDevice" -> {
                val deviceId = call.argument<String>("deviceId")?.trim().orEmpty()
                val router = mediaRouter
                if (router == null || deviceId.isEmpty()) {
                    result.error("DEVICE_UNREACHABLE", "Invalid Cast deviceId.", null)
                    return
                }
                val targetRoute = router.routes.firstOrNull { it.id == deviceId }
                if (targetRoute == null) {
                    result.error("DEVICE_UNREACHABLE", "Cast device not found.", null)
                    return
                }
                router.selectRoute(targetRoute)
                result.success(true)
            }
            "disconnect" -> {
                val stopRemote = call.argument<Boolean>("stopRemotePlayback") ?: true
                val sessionManager: SessionManager? = getCastContextOrNull()?.sessionManager
                if (sessionManager != null) {
                    sessionManager.endCurrentSession(stopRemote)
                }
                detachSession()
                emitSessionState("disconnected")
                result.success(true)
            }
            "loadMedia" -> handleLoadMedia(call, result)
            "play" -> {
                val client = activeCastSession?.remoteMediaClient
                if (client == null) {
                    result.error("SESSION_LOST", "No active Cast media client.", null)
                    return
                }
                client.play()
                result.success(true)
            }
            "pause" -> {
                val client = activeCastSession?.remoteMediaClient
                if (client == null) {
                    result.error("SESSION_LOST", "No active Cast media client.", null)
                    return
                }
                client.pause()
                result.success(true)
            }
            "seek" -> {
                val client = activeCastSession?.remoteMediaClient
                val positionMs = call.argument<Number>("positionMs")?.toLong()
                if (client == null || positionMs == null) {
                    result.error("SESSION_LOST", "Cannot seek without active Cast session.", null)
                    return
                }
                val options = MediaSeekOptions.Builder()
                    .setPosition(positionMs.coerceAtLeast(0L))
                    .build()
                client.seek(options)
                result.success(true)
            }
            "setVolume" -> {
                val session = activeCastSession
                val volume = call.argument<Number>("volume")?.toDouble()
                if (session == null || volume == null) {
                    result.error("SESSION_LOST", "No active Cast session for volume.", null)
                    return
                }
                try {
                    session.volume = volume.coerceIn(0.0, 1.0)
                    emitSessionState("connected")
                    result.success(true)
                } catch (error: Exception) {
                    result.error("SESSION_LOST", error.message, null)
                }
            }
            "selectTracks" -> {
                val client = activeCastSession?.remoteMediaClient
                if (client == null) {
                    result.error("SESSION_LOST", "No active Cast media client.", null)
                    return
                }
                val disableSubtitles = call.argument<Boolean>("disableSubtitles") ?: false
                val subtitleTrackId = call.argument<Number>("subtitleTrackId")?.toLong()
                val activeIds = when {
                    disableSubtitles -> longArrayOf()
                    subtitleTrackId != null -> longArrayOf(subtitleTrackId)
                    else -> longArrayOf()
                }
                client.setActiveMediaTracks(activeIds)
                result.success(true)
            }
            "openAirPlayRoutePicker" -> {
                result.error("UNSUPPORTED", "AirPlay is only supported on iOS.", null)
            }
            "disposeService" -> {
                dispose()
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    private fun handleLoadMedia(call: MethodCall, result: MethodChannel.Result) {
        val client = activeCastSession?.remoteMediaClient
        if (client == null) {
            result.error("SESSION_LOST", "No active Cast session to load media.", null)
            return
        }
        val mediaUrl = call.argument<String>("mediaUrl")?.trim().orEmpty()
        val contentType = call.argument<String>("contentType") ?: "video/mp4"
        val title = call.argument<String>("title") ?: ""
        val subtitle = call.argument<String>("subtitle")
        val artworkUrl = call.argument<String>("artworkUrl")
        val startPositionMs = (call.argument<Number>("startPositionMs")?.toLong() ?: 0L)
            .coerceAtLeast(0L)
        val autoPlay = call.argument<Boolean>("autoPlay") ?: true
        val activeSubtitleTrackId = call.argument<Number>("activeSubtitleTrackId")?.toLong()

        val metadata = MediaMetadata(MediaMetadata.MEDIA_TYPE_MOVIE).apply {
            putString(MediaMetadata.KEY_TITLE, title)
            if (!subtitle.isNullOrBlank()) {
                putString(MediaMetadata.KEY_SUBTITLE, subtitle)
            }
            if (!artworkUrl.isNullOrBlank()) {
                addImage(WebImage(Uri.parse(artworkUrl)))
            }
        }

        val mediaTracks = mutableListOf<MediaTrack>()
        val rawTracks = call.argument<List<Map<String, Any?>>>("subtitleTracks").orEmpty()
        for (rawTrack in rawTracks) {
            val trackId = (rawTrack["trackId"] as? Number)?.toLong() ?: continue
            val trackUrl = (rawTrack["url"] as? String)?.trim().orEmpty()
            if (trackUrl.isEmpty()) continue
            val trackTitle = (rawTrack["title"] as? String) ?: "Subtitle"
            val trackLang = rawTrack["languageCode"] as? String
            val mimeType = (rawTrack["mimeType"] as? String) ?: "text/vtt"
            val builder = MediaTrack.Builder(trackId, MediaTrack.TYPE_TEXT)
                .setName(trackTitle)
                .setSubtype(MediaTrack.SUBTYPE_SUBTITLES)
                .setContentId(trackUrl)
                .setContentType(mimeType)
            if (!trackLang.isNullOrBlank()) {
                builder.setLanguage(trackLang)
            }
            mediaTracks.add(builder.build())
        }

        val mediaInfo = MediaInfo.Builder(mediaUrl)
            .setStreamType(MediaInfo.STREAM_TYPE_BUFFERED)
            .setContentType(contentType)
            .setMetadata(metadata)
            .setMediaTracks(mediaTracks)
            .build()

        val loadRequestBuilder = MediaLoadRequestData.Builder()
            .setMediaInfo(mediaInfo)
            .setAutoplay(autoPlay)
            .setCurrentTime(startPositionMs)
        if (activeSubtitleTrackId != null) {
            loadRequestBuilder.setActiveTrackIds(longArrayOf(activeSubtitleTrackId))
        }

        client.load(loadRequestBuilder.build())
        emitSessionState("connected")
        result.success(true)
    }

    private fun attachSession(session: CastSession) {
        detachSession()
        activeCastSession = session
        trackedRemoteClient = session.remoteMediaClient?.also { client ->
            client.registerCallback(remoteMediaCallback)
        }
        mainHandler.removeCallbacks(positionPollRunnable)
        mainHandler.postDelayed(positionPollRunnable, POSITION_POLL_INTERVAL_MS)
    }

    private fun detachSession() {
        mainHandler.removeCallbacks(positionPollRunnable)
        trackedRemoteClient?.unregisterCallback(remoteMediaCallback)
        trackedRemoteClient = null
        activeCastSession = null
    }

    private fun stopDiscoveryInternal() {
        if (isDiscovering) {
            mediaRouter?.removeCallback(mediaRouterCallback)
            isDiscovering = false
        }
    }

    private fun emitDiscoveredDevices() {
        val router = mediaRouter ?: return
        val selector = routeSelector ?: return
        val devices = router.routes
            .filter { route -> !route.isDefault && route.matchesSelector(selector) }
            .map { route ->
                val castDevice = route.extras?.let { CastDevice.getFromBundle(it) }
                mapOf(
                    "id" to route.id,
                    "name" to route.name,
                    "protocol" to "googleCast",
                    "modelName" to route.description,
                    "ipAddress" to extractIpv4Address(castDevice),
                )
            }
        mainHandler.post {
            eventSink?.success(
                mapOf(
                    "type" to "devices",
                    "devices" to devices,
                ),
            )
        }
    }

    private fun emitSessionState(
        connectionState: String,
        errorCode: String? = null,
        errorMessage: String? = null,
    ) {
        val session = activeCastSession
        val client = session?.remoteMediaClient
        val mediaStatus = client?.mediaStatus
        val playbackStatus = when (mediaStatus?.playerState) {
            MediaStatus.PLAYER_STATE_PLAYING -> "playing"
            MediaStatus.PLAYER_STATE_PAUSED -> "paused"
            MediaStatus.PLAYER_STATE_BUFFERING,
            MediaStatus.PLAYER_STATE_LOADING,
            -> "buffering"
            MediaStatus.PLAYER_STATE_IDLE -> {
                if (mediaStatus.idleReason == MediaStatus.IDLE_REASON_FINISHED) {
                    "completed"
                } else {
                    "idle"
                }
            }
            else -> "idle"
        }

        val deviceMap = session?.castDevice?.let { device ->
            mapOf(
                "id" to device.deviceId,
                "name" to (device.friendlyName ?: "Chromecast"),
                "protocol" to "googleCast",
                "modelName" to device.modelName,
                "ipAddress" to extractIpv4Address(device),
            )
        }

        val payload = hashMapOf<String, Any?>(
            "type" to "sessionState",
            "connectionState" to connectionState,
            "playbackStatus" to playbackStatus,
            "connectedDevice" to deviceMap,
            "positionMs" to (client?.approximateStreamPosition ?: 0L),
            "durationMs" to (client?.streamDuration ?: 0L),
            "volume" to (session?.volume ?: 1.0),
            "isMuted" to (session?.isMute ?: false),
            "errorCode" to errorCode,
            "errorMessage" to errorMessage,
        )
        mainHandler.post {
            eventSink?.success(payload)
        }
    }

    @Suppress("DEPRECATION")
    private fun extractIpv4Address(device: CastDevice?): String? {
        val address = device?.inetAddress
        return if (address is Inet4Address) address.hostAddress else null
    }

    fun dispose() {
        stopDiscoveryInternal()
        detachSession()
        getCastContextOrNull()?.sessionManager?.removeSessionManagerListener(
            sessionManagerListener,
            CastSession::class.java,
        )
        methodChannel.setMethodCallHandler(null)
        eventChannel.setStreamHandler(null)
        eventSink = null
    }
}

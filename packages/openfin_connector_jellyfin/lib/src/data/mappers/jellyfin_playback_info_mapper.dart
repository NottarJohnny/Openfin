import 'package:openfin_core/openfin_core.dart';

import '../client/jellyfin_api_paths.dart';
import '../dtos/jellyfin_media_source_dto.dart';
import '../dtos/jellyfin_playback_info_dto.dart';
import 'jellyfin_media_source_option_mapper.dart';
import 'jellyfin_source_video_metadata.dart';

/// Maps raw [JellyfinPlaybackInfoDto] payloads into immutable domain
/// [JellyfinPlaybackInfo] objects with reverse-proxy-subpath-safe HTTPS
/// Direct Play, HLS transcoding, and external subtitle URLs.
abstract final class JellyfinPlaybackInfoMapper {
  /// Plain-text subtitle codecs eligible for user-configured text appearance
  /// overrides (`SRT`/`VTT`). Styled (`ASS`/`SSA`) and bitmap (`PGS`/`VOBSUB`)
  /// codecs are intentionally excluded so native rendering is preserved.
  static const Set<String> _plainTextSubtitleCodecs = <String>{
    'srt',
    'subrip',
    'vtt',
    'webvtt',
    'text',
    'mov_text',
  };

  /// Converts [dto] into a domain [JellyfinPlaybackInfo].
  static JellyfinPlaybackInfo toDomain({
    required JellyfinPlaybackInfoDto dto,
    required String canonicalServerUrl,
    required String itemId,
    required String accessToken,
    required bool forceTranscoding,
  }) {
    final List<JellyfinPlaybackSource> mappedSources = <JellyfinPlaybackSource>[
      for (final JellyfinMediaSourceDto sourceDto in dto.mediaSources)
        if (_mapSource(
              sourceDto: sourceDto,
              canonicalServerUrl: canonicalServerUrl,
              itemId: itemId,
              playSessionId: dto.playSessionId,
              accessToken: accessToken,
              forceTranscoding: forceTranscoding,
            )
            case final JellyfinPlaybackSource mappedSource)
          mappedSource,
    ];

    return JellyfinPlaybackInfo(
      playSessionId: dto.playSessionId,
      sources: mappedSources,
    );
  }

  static JellyfinPlaybackSource? _mapSource({
    required JellyfinMediaSourceDto sourceDto,
    required String canonicalServerUrl,
    required String itemId,
    required String playSessionId,
    required String accessToken,
    required bool forceTranscoding,
  }) {
    final String directPlayUrl = _buildDirectPlayUrl(
      canonicalServerUrl: canonicalServerUrl,
      itemId: itemId,
      mediaSourceId: sourceDto.id,
      playSessionId: playSessionId,
      accessToken: accessToken,
    );

    final String? resolvedTranscodingUrl = sourceDto.transcodingUrl != null
        ? resolveSubpathSafeUrl(
            canonicalServerUrl: canonicalServerUrl,
            relativeOrAbsoluteUrl: sourceDto.transcodingUrl!,
          )
        : null;
    // WHY: Remote Cast receivers (Chromecast / AirPlay) fetch HLS manifests
    // directly without custom HTTP Authorization headers. Ensuring same-origin
    // HTTPS `api_key` is present on `transcodingUrl` allows receivers to
    // authenticate seamlessly while never leaking tokens to third-party hosts.
    final String? transcodingUrl = resolvedTranscodingUrl != null
        ? _appendApiKeyIfMissing(
            url: resolvedTranscodingUrl,
            canonicalServerUrl: canonicalServerUrl,
            accessToken: accessToken,
          )
        : null;

    // WHY: Prefer Direct Play / Direct Stream whenever the server permits it
    // and the caller has not explicitly requested HLS transcoding fallback.
    // When `forceTranscoding` is true (or Direct Play/Stream are unsupported),
    // fall back to Jellyfin's HLS `TranscodingUrl`.
    final JellyfinPlaybackMethod resolvedMethod;
    final String? resolvedUrl;
    if (!forceTranscoding && sourceDto.supportsDirectPlay) {
      resolvedMethod = JellyfinPlaybackMethod.directPlay;
      resolvedUrl = directPlayUrl;
    } else if (!forceTranscoding && sourceDto.supportsDirectStream) {
      resolvedMethod = JellyfinPlaybackMethod.directStream;
      resolvedUrl = directPlayUrl;
    } else if (transcodingUrl != null) {
      resolvedMethod = JellyfinPlaybackMethod.transcode;
      resolvedUrl = transcodingUrl;
    } else if (sourceDto.supportsDirectPlay || sourceDto.supportsDirectStream) {
      resolvedMethod = sourceDto.supportsDirectPlay
          ? JellyfinPlaybackMethod.directPlay
          : JellyfinPlaybackMethod.directStream;
      resolvedUrl = directPlayUrl;
    } else {
      return null;
    }

    final List<JellyfinMediaStreamTrack> audioTracks =
        <JellyfinMediaStreamTrack>[];
    final List<JellyfinMediaStreamTrack> subtitleTracks =
        <JellyfinMediaStreamTrack>[];

    for (final Map<Object?, Object?> rawStream in sourceDto.mediaStreams) {
      final JellyfinMediaStreamTrack? track = _mapStreamTrack(
        rawStream: rawStream,
        canonicalServerUrl: canonicalServerUrl,
        accessToken: accessToken,
      );
      if (track == null) {
        continue;
      }
      if (track.isAudio) {
        audioTracks.add(track);
      } else if (track.isSubtitle) {
        subtitleTracks.add(track);
      }
    }

    final JellyfinSourceVideoMetadata videoMetadata =
        JellyfinMediaSourceOptionMapper.extractVideoMetadata(
          sourceDto.mediaStreams,
        );

    return JellyfinPlaybackSource(
      mediaSourceId: sourceDto.id,
      name: sourceDto.name,
      resolvedPlayMethod: resolvedMethod,
      resolvedStreamUrl: resolvedUrl,
      directPlayUrl: directPlayUrl,
      transcodingUrl: transcodingUrl,
      container: sourceDto.container,
      bitrate: sourceDto.bitrate,
      sizeBytes: sourceDto.sizeBytes,
      runTimeTicks: sourceDto.runTimeTicks,
      videoWidth: videoMetadata.videoWidth,
      videoHeight: videoMetadata.videoHeight,
      resolutionLabel: videoMetadata.resolutionLabel,
      dynamicRangeLabel: videoMetadata.dynamicRangeLabel,
      videoCodecLabel: videoMetadata.videoCodecLabel,
      supportsDirectPlay: sourceDto.supportsDirectPlay,
      supportsDirectStream: sourceDto.supportsDirectStream,
      supportsTranscoding: sourceDto.supportsTranscoding,
      defaultAudioStreamIndex: sourceDto.defaultAudioStreamIndex,
      defaultSubtitleStreamIndex: sourceDto.defaultSubtitleStreamIndex,
      audioTracks: audioTracks,
      subtitleTracks: subtitleTracks,
    );
  }

  static JellyfinMediaStreamTrack? _mapStreamTrack({
    required Map<Object?, Object?> rawStream,
    required String canonicalServerUrl,
    required String accessToken,
  }) {
    final Object? rawType = rawStream['Type'];
    if (rawType is! String) {
      return null;
    }
    final String normalizedType = rawType.trim().toLowerCase();
    final bool isAudio = normalizedType == 'audio';
    final bool isSubtitle = normalizedType == 'subtitle';
    if (!isAudio && !isSubtitle) {
      return null;
    }

    final Object? rawIndex = rawStream['Index'];
    final int? streamIndex = rawIndex is int
        ? rawIndex
        : (rawIndex is num ? rawIndex.toInt() : null);
    if (streamIndex == null) {
      return null;
    }

    final String? languageCode = _parseOptionalString(rawStream['Language']);
    final String? codec = _parseOptionalString(rawStream['Codec']);
    final String? channelLayout = _parseOptionalString(
      rawStream['ChannelLayout'],
    );
    final int? channels = rawStream['Channels'] is int
        ? rawStream['Channels'] as int
        : (rawStream['Channels'] is num
              ? (rawStream['Channels']! as num).toInt()
              : null);
    final String? deliveryMethod = _parseOptionalString(
      rawStream['DeliveryMethod'],
    );
    final String? rawDeliveryUrl = _parseOptionalString(
      rawStream['DeliveryUrl'],
    );
    final String? resolvedExternalUrl = rawDeliveryUrl != null
        ? resolveSubpathSafeUrl(
            canonicalServerUrl: canonicalServerUrl,
            relativeOrAbsoluteUrl: rawDeliveryUrl,
          )
        : null;
    final String? externalDeliveryUrl = resolvedExternalUrl != null
        ? _appendApiKeyIfMissing(
            url: resolvedExternalUrl,
            canonicalServerUrl: canonicalServerUrl,
            accessToken: accessToken,
          )
        : null;

    final String displayTitle =
        _parseOptionalString(rawStream['DisplayTitle']) ??
        _parseOptionalString(rawStream['Title']) ??
        _synthesizeDisplayTitle(
          languageCode: languageCode,
          codec: codec,
          channelLayout: channelLayout,
          streamIndex: streamIndex,
        );

    final bool isTextSubtitle =
        isSubtitle &&
        codec != null &&
        _plainTextSubtitleCodecs.contains(codec.toLowerCase());

    return JellyfinMediaStreamTrack(
      index: streamIndex,
      isAudio: isAudio,
      isSubtitle: isSubtitle,
      displayTitle: displayTitle,
      languageCode: languageCode,
      codec: codec,
      channels: channels,
      channelLayout: channelLayout,
      isDefault: rawStream['IsDefault'] == true,
      isForced: rawStream['IsForced'] == true,
      isExternal: rawStream['IsExternal'] == true,
      isTextSubtitle: isTextSubtitle,
      deliveryMethod: deliveryMethod,
      externalDeliveryUrl: externalDeliveryUrl,
    );
  }

  static String _buildDirectPlayUrl({
    required String canonicalServerUrl,
    required String itemId,
    required String mediaSourceId,
    required String playSessionId,
    required String accessToken,
  }) {
    final String baseUrlWithSlash = canonicalServerUrl.endsWith('/')
        ? canonicalServerUrl
        : '$canonicalServerUrl/';
    final Uri baseUri = Uri.parse(baseUrlWithSlash);
    final Uri resolvedUri = baseUri.resolve(
      JellyfinApiPaths.videoStream(itemId),
    );
    return resolvedUri
        .replace(
          queryParameters: <String, String>{
            'static': 'true',
            'mediaSourceId': mediaSourceId,
            if (playSessionId.isNotEmpty) 'playSessionId': playSessionId,
            'api_key': accessToken,
          },
        )
        .toString();
  }

  /// Resolves a Jellyfin-returned relative or absolute URL against
  /// [canonicalServerUrl] while strictly preserving reverse-proxy subpaths
  /// (such as `https://media.example.com:8920/jellyfin` or
  /// `http://127.0.0.1:<port>/t/<token>/jellyfin/jellyfin`) and enforcing
  /// ADR-0005 / ADR-0013 wire-URL security invariants.
  ///
  /// Returns `null` for unverified cleartext `http://`, arbitrary schemes
  /// (`file://`, `ftp://`, etc.), or protocol-relative (`//host/...`,
  /// `///host/...`) payloads so `libmpv`'s native sockets can never bypass OS
  /// HTTPS / loopback-bridge policies.
  static String? resolveSubpathSafeUrl({
    required String canonicalServerUrl,
    required String relativeOrAbsoluteUrl,
  }) {
    final String trimmed = relativeOrAbsoluteUrl.trim();
    if (trimmed.isEmpty || trimmed.startsWith('//')) {
      return null;
    }

    final String? normalizedBase =
        OpenfinServerUrlValidator.tryNormalizeWireBaseUrl(canonicalServerUrl);
    if (normalizedBase == null) {
      return null;
    }
    final bool isLoopbackBridge =
        OpenfinServerUrlValidator.isVerifiedLoopbackBridgeUrl(normalizedBase);

    if (trimmed.contains('://')) {
      final Uri? absoluteUri = Uri.tryParse(trimmed);
      if (absoluteUri == null || absoluteUri.host.isEmpty) {
        return null;
      }
      if (isLoopbackBridge) {
        return OpenfinServerUrlValidator.isVerifiedLoopbackBridgeUrl(trimmed)
            ? absoluteUri.toString()
            : null;
      }
      if (absoluteUri.scheme.toLowerCase() != 'https') {
        return null;
      }
      return absoluteUri.toString();
    }

    final String baseUrlWithSlash = '$normalizedBase/';
    final Uri? baseUri = Uri.tryParse(baseUrlWithSlash);
    if (baseUri == null || baseUri.host.isEmpty) {
      return null;
    }

    // WHY (ADR-0013 Loopback Bridge + Reverse-Proxy Subpath Deduplication):
    // When `normalizedBase` is a loopback capability-bridge wire URL such as
    // `http://127.0.0.1:54123/t/<64-hex>/jellyfin/jellyfin`, the first 3 path
    // segments (`/t/<64-hex>/jellyfin`) belong to the local capability bridge
    // while any trailing segments (`/jellyfin/`) represent the upstream
    // reverse-proxy subpath. If Jellyfin returns `/jellyfin/Videos/.../master.m3u8`,
    // we prepend `/t/<64-hex>/jellyfin` rather than resolving from `127.0.0.1`
    // root (which would drop `/t/<64-hex>/jellyfin`) or appending a duplicate
    // `/jellyfin/jellyfin/Videos/...`.
    if (isLoopbackBridge) {
      final List<String> baseSegments = Uri.parse(normalizedBase).pathSegments;
      final String bridgeSlotPrefix =
          '/${baseSegments[0]}/${baseSegments[1]}/${baseSegments[2]}';
      final String upstreamSubpathWithSlash = baseSegments.length > 3
          ? '/${baseSegments.sublist(3).join('/')}/'
          : '/';

      final Uri resolvedBridgeUri;
      if (upstreamSubpathWithSlash.length > 1 &&
          trimmed.startsWith(upstreamSubpathWithSlash)) {
        final Uri slotRootUri = Uri.parse(
          '${baseUri.scheme}://${baseUri.host}:${baseUri.port}$bridgeSlotPrefix/',
        );
        resolvedBridgeUri = slotRootUri.resolve(trimmed.substring(1));
      } else {
        final String relativeWithoutLeadingSlash = trimmed.startsWith('/')
            ? trimmed.substring(1)
            : trimmed;
        if (relativeWithoutLeadingSlash.startsWith('/')) {
          return null;
        }
        resolvedBridgeUri = baseUri.resolve(relativeWithoutLeadingSlash);
      }

      return OpenfinServerUrlValidator.isVerifiedLoopbackBridgeUrl(
            resolvedBridgeUri.toString(),
          )
          ? resolvedBridgeUri.toString()
          : null;
    }

    final String basePath = baseUri.path;

    // If Jellyfin already prefixed the returned URL with the reverse-proxy
    // subpath (e.g. `/jellyfin/videos/...`), resolve from the origin directly
    // so the subpath is not duplicated.
    final Uri resolvedUri;
    if (basePath.length > 1 && trimmed.startsWith(basePath)) {
      resolvedUri = baseUri.resolve(trimmed);
    } else {
      final String relativeWithoutLeadingSlash = trimmed.startsWith('/')
          ? trimmed.substring(1)
          : trimmed;
      // Reject multi-slash inputs such as `///evil.example/sub.srt` whose
      // stripped form still starts with `/` or `//`.
      if (relativeWithoutLeadingSlash.startsWith('/')) {
        return null;
      }
      resolvedUri = baseUri.resolve(relativeWithoutLeadingSlash);
    }

    if (resolvedUri.scheme.toLowerCase() != 'https' ||
        resolvedUri.host.isEmpty) {
      return null;
    }
    return resolvedUri.toString();
  }

  /// Appends `api_key` to a Jellyfin HLS or subtitle delivery URL **only** when
  /// the resolved URL is strictly same-origin with [canonicalServerUrl] (either
  /// same-origin `https://` or the exact same verified `127.0.0.1` loopback
  /// capability token and slot) and does not already carry an `api_key`.
  static String _appendApiKeyIfMissing({
    required String url,
    required String canonicalServerUrl,
    required String accessToken,
  }) {
    final String trimmedToken = accessToken.trim();
    if (trimmedToken.isEmpty) {
      return url;
    }
    final Uri? parsed = Uri.tryParse(url);
    final Uri? serverUri = Uri.tryParse(canonicalServerUrl);
    if (parsed == null || serverUri == null) {
      return url;
    }
    final bool isSameOriginHttps =
        parsed.scheme.toLowerCase() == 'https' &&
        serverUri.scheme.toLowerCase() == 'https' &&
        parsed.host.toLowerCase() == serverUri.host.toLowerCase() &&
        parsed.port == serverUri.port;
    final bool isSameVerifiedLoopbackBridge =
        OpenfinServerUrlValidator.isVerifiedLoopbackBridgeUrl(url) &&
        OpenfinServerUrlValidator.isVerifiedLoopbackBridgeUrl(
          canonicalServerUrl,
        ) &&
        parsed.host == serverUri.host &&
        parsed.port == serverUri.port &&
        parsed.pathSegments.length >= 3 &&
        serverUri.pathSegments.length >= 3 &&
        parsed.pathSegments[1] == serverUri.pathSegments[1] &&
        parsed.pathSegments[2] == serverUri.pathSegments[2];
    if (!isSameOriginHttps && !isSameVerifiedLoopbackBridge) {
      return url;
    }
    final bool hasApiKey = parsed.queryParameters.keys.any(
      (String key) => key.toLowerCase() == 'api_key',
    );
    if (hasApiKey) {
      return url;
    }
    final Map<String, String> mergedQuery = Map<String, String>.from(
      parsed.queryParameters,
    )..['api_key'] = trimmedToken;
    return parsed.replace(queryParameters: mergedQuery).toString();
  }

  static String _synthesizeDisplayTitle({
    required String? languageCode,
    required String? codec,
    required String? channelLayout,
    required int streamIndex,
  }) {
    final List<String> parts = <String>[
      ?languageCode?.toUpperCase(),
      ?codec?.toUpperCase(),
      ?channelLayout,
    ];
    if (parts.isEmpty) {
      return '#$streamIndex';
    }
    return parts.join(' · ');
  }

  static String? _parseOptionalString(Object? rawValue) {
    if (rawValue is String && rawValue.trim().isNotEmpty) {
      return rawValue.trim();
    }
    return null;
  }
}

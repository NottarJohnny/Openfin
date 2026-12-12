import 'package:openfin_core/openfin_core.dart';

import '../client/jellyfin_api_paths.dart';
import '../dtos/jellyfin_media_source_dto.dart';
import '../dtos/jellyfin_playback_info_dto.dart';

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

    final String? transcodingUrl = sourceDto.transcodingUrl != null
        ? resolveSubpathSafeUrl(
            canonicalServerUrl: canonicalServerUrl,
            relativeOrAbsoluteUrl: sourceDto.transcodingUrl!,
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

    return JellyfinPlaybackSource(
      mediaSourceId: sourceDto.id,
      name: sourceDto.name,
      resolvedPlayMethod: resolvedMethod,
      resolvedStreamUrl: resolvedUrl,
      directPlayUrl: directPlayUrl,
      transcodingUrl: transcodingUrl,
      container: sourceDto.container,
      bitrate: sourceDto.bitrate,
      runTimeTicks: sourceDto.runTimeTicks,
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
    final String? externalDeliveryUrl = rawDeliveryUrl != null
        ? _appendApiKeyIfMissing(
            url: resolveSubpathSafeUrl(
              canonicalServerUrl: canonicalServerUrl,
              relativeOrAbsoluteUrl: rawDeliveryUrl,
            ),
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
  /// (such as `https://media.example.com:8920/jellyfin`).
  ///
  /// WHY: Jellyfin frequently returns `TranscodingUrl` and subtitle
  /// `DeliveryUrl` strings with a leading `/` (for example
  /// `/videos/123/master.m3u8?...`). Standard RFC 3986 `Uri.resolve` drops the
  /// base path `/jellyfin/` when given a leading `/`. Stripping the leading `/`
  /// (unless the subpath is already present) guarantees reverse-proxy installs
  /// never receive 404 stream URLs.
  static String resolveSubpathSafeUrl({
    required String canonicalServerUrl,
    required String relativeOrAbsoluteUrl,
  }) {
    final String trimmed = relativeOrAbsoluteUrl.trim();
    if (trimmed.startsWith('https://') || trimmed.startsWith('http://')) {
      return trimmed;
    }

    final String baseUrlWithSlash = canonicalServerUrl.endsWith('/')
        ? canonicalServerUrl
        : '$canonicalServerUrl/';
    final Uri baseUri = Uri.parse(baseUrlWithSlash);
    final String basePath = baseUri.path;

    // If Jellyfin already prefixed the returned URL with the reverse-proxy
    // subpath (e.g. `/jellyfin/videos/...`), resolve from the origin directly
    // so the subpath is not duplicated.
    if (basePath.length > 1 && trimmed.startsWith(basePath)) {
      return baseUri.resolve(trimmed).toString();
    }

    final String relativeWithoutLeadingSlash = trimmed.startsWith('/')
        ? trimmed.substring(1)
        : trimmed;
    return baseUri.resolve(relativeWithoutLeadingSlash).toString();
  }

  /// Appends `api_key` to a Jellyfin subtitle delivery URL when not already
  /// present so `libmpv` `sub-add` requests authenticate without relying on
  /// custom HTTP headers.
  static String _appendApiKeyIfMissing({
    required String url,
    required String accessToken,
  }) {
    final String trimmedToken = accessToken.trim();
    if (trimmedToken.isEmpty) {
      return url;
    }
    final Uri? parsed = Uri.tryParse(url);
    if (parsed == null) {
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

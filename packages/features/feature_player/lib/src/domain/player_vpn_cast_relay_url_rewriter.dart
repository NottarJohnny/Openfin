import 'package:openfin_core/openfin_core.dart';

import 'player_cast_load_request_builder.dart';

/// Pure-Dart active-media [VpnCastRelayAllowlist] extractor and loopback-to-LAN
/// [LoadCastMediaRequest] URL rewriter for WireGuard VPN casting (`ADR-0015`).
///
/// ### Security Invariants
/// 1. Extracts **strictly** the active media item's paths (video stream / HLS
///    playlist, external WebVTT subtitles, and active artwork) from verified
///    Openfin loopback capability-bridge URLs (`127.0.0.1:<port>/t/<token>/<slot>/...`).
/// 2. Scopes HLS directory prefixes strictly to the active playlist's parent
///    directory with `>= 2` non-empty path segments (for example
///    `/Videos/<itemId>/` or `/jellyfin/Videos/<itemId>/`), never admitting
///    server-wide prefixes such as `/` or `/Videos/`.
/// 3. Refuses to rewrite any non-loopback URL, preventing accidental exposure
///    of `127.0.0.1` loopback URLs or arbitrary external hosts to Cast
///    receivers.
abstract final class PlayerVpnCastRelayUrlRewriter {
  static const int _minimumHlsPrefixSegmentCount = 2;

  /// Extracts a strictly scoped [VpnCastRelayAllowlist] containing only the
  /// active media item's upstream paths from [request].
  static VpnCastRelayAllowlist extractAllowlist(LoadCastMediaRequest request) {
    final Set<String> exactPaths = <String>{};
    final Set<String> hlsDirectoryPrefixes = <String>{};

    final String? mediaUpstreamPath = extractUpstreamPathFromLoopbackUrl(
      request.mediaUrl,
    );
    if (mediaUpstreamPath != null) {
      exactPaths.add(mediaUpstreamPath);

      final bool isHlsStream =
          request.contentType == PlayerCastLoadRequestBuilder.hlsContentType ||
          mediaUpstreamPath.toLowerCase().endsWith('.m3u8');
      if (isHlsStream) {
        final String? directoryPrefix = _extractScopedDirectoryPrefix(
          mediaUpstreamPath,
        );
        if (directoryPrefix != null) {
          hlsDirectoryPrefixes.add(directoryPrefix);
        }
      }
    }

    for (final CastSubtitleTrackDescriptor subtitleTrack
        in request.subtitleTracks) {
      final String? subtitlePath = extractUpstreamPathFromLoopbackUrl(
        subtitleTrack.url,
      );
      if (subtitlePath != null) {
        exactPaths.add(subtitlePath);
      }
    }

    final String? rawArtworkUrl = request.artworkUrl;
    if (rawArtworkUrl != null) {
      final String? artworkPath = extractUpstreamPathFromLoopbackUrl(
        rawArtworkUrl,
      );
      if (artworkPath != null) {
        exactPaths.add(artworkPath);
      }
    }

    return VpnCastRelayAllowlist(
      exactPaths: exactPaths,
      hlsDirectoryPrefixes: hlsDirectoryPrefixes,
    );
  }

  /// Rewrites [request]'s verified loopback bridge URLs (`mediaUrl`, external
  /// WebVTT `subtitleTracks`, and optional `artworkUrl`) onto [relayBaseUrl]
  /// (`http://<rfc1918-ipv4>:<port>/c/<64-hex-token>`) while preserving exact
  /// upstream paths and query parameters (`api_key`, `PlaySessionId`, etc.).
  ///
  /// Returns `null` when [request.mediaUrl] is not a verified loopback bridge
  /// URL or [relayBaseUrl] is malformed.
  static LoadCastMediaRequest? rewriteLoadRequest({
    required LoadCastMediaRequest request,
    required String relayBaseUrl,
  }) {
    final String? normalizedRelayBase = _normalizeRelayBaseUrl(relayBaseUrl);
    if (normalizedRelayBase == null) {
      return null;
    }

    final String? rewrittenMediaUrl = rewriteLoopbackUrl(
      loopbackUrl: request.mediaUrl,
      relayBaseUrl: normalizedRelayBase,
    );
    if (rewrittenMediaUrl == null) {
      return null;
    }

    final List<CastSubtitleTrackDescriptor> rewrittenSubtitles =
        <CastSubtitleTrackDescriptor>[];
    int? resolvedActiveSubtitleTrackId;
    for (final CastSubtitleTrackDescriptor track in request.subtitleTracks) {
      final String? rewrittenSubtitleUrl = rewriteLoopbackUrl(
        loopbackUrl: track.url,
        relayBaseUrl: normalizedRelayBase,
      );
      if (rewrittenSubtitleUrl == null) {
        continue;
      }
      rewrittenSubtitles.add(
        CastSubtitleTrackDescriptor(
          trackId: track.trackId,
          streamIndex: track.streamIndex,
          url: rewrittenSubtitleUrl,
          title: track.title,
          languageCode: track.languageCode,
        ),
      );
      if (request.activeSubtitleTrackId == track.trackId) {
        resolvedActiveSubtitleTrackId = track.trackId;
      }
    }

    final String? rewrittenArtworkUrl = request.artworkUrl != null
        ? rewriteLoopbackUrl(
            loopbackUrl: request.artworkUrl!,
            relayBaseUrl: normalizedRelayBase,
          )
        : null;

    return LoadCastMediaRequest(
      mediaUrl: rewrittenMediaUrl,
      contentType: request.contentType,
      title: request.title,
      subtitle: request.subtitle,
      artworkUrl: rewrittenArtworkUrl,
      startPosition: request.startPosition,
      autoPlay: request.autoPlay,
      subtitleTracks: rewrittenSubtitles,
      activeSubtitleTrackId: resolvedActiveSubtitleTrackId,
      correlationId: request.correlationId,
      serverId: request.serverId,
    );
  }

  /// Rewrites a single verified loopback bridge URL onto [relayBaseUrl],
  /// returning `null` if [loopbackUrl] is not a verified loopback bridge URL.
  static String? rewriteLoopbackUrl({
    required String loopbackUrl,
    required String relayBaseUrl,
  }) {
    final String? normalizedRelayBase = _normalizeRelayBaseUrl(relayBaseUrl);
    if (normalizedRelayBase == null) {
      return null;
    }
    final String? upstreamPath = extractUpstreamPathFromLoopbackUrl(
      loopbackUrl,
    );
    if (upstreamPath == null) {
      return null;
    }

    final Uri? parsed = Uri.tryParse(loopbackUrl.trim());
    if (parsed == null) {
      return null;
    }
    final String querySuffix = parsed.hasQuery ? '?${parsed.query}' : '';
    final String candidate = '$normalizedRelayBase$upstreamPath$querySuffix';
    if (!OpenfinServerUrlValidator.isVerifiedLanCastRelayUrl(
      candidate,
      expectedRelayBaseUrl: normalizedRelayBase,
    )) {
      return null;
    }
    return candidate;
  }

  /// Extracts the canonical upstream pathname (including any reverse-proxy
  /// subpath, e.g. `/jellyfin/Videos/<itemId>/main.m3u8`) from a verified
  /// loopback capability-bridge URL, or returns `null` when invalid.
  static String? extractUpstreamPathFromLoopbackUrl(String rawUrl) {
    final String trimmed = rawUrl.trim();
    if (!OpenfinServerUrlValidator.isVerifiedLoopbackBridgeUrl(trimmed)) {
      return null;
    }
    final Uri? parsed = Uri.tryParse(trimmed);
    if (parsed == null) {
      return null;
    }

    // Raw path has the verified form `/t/<64-hex>/<slot>/<upstreamPath...>`.
    final String rawPath = parsed.path;
    final List<String> parts = rawPath.split('/');
    // parts[0] == '', parts[1] == 't', parts[2] == <64-hex>, parts[3] == <slot>
    if (parts.length < 5) {
      return null;
    }
    final String upstreamPath = '/${parts.sublist(4).join('/')}';
    if (upstreamPath.length <= 1 ||
        upstreamPath.contains('//') ||
        upstreamPath.contains(r'\')) {
      return null;
    }
    for (final String segment in parts.sublist(4)) {
      if (segment == '.' || segment == '..') {
        return null;
      }
    }
    return upstreamPath;
  }

  /// Computes the parent directory prefix of an HLS playlist pathname while
  /// enforcing `>= 2` non-empty segments so server-wide prefixes (`/` or
  /// `/Videos/`) can never be admitted even if an unusual playlist URL appears.
  static String? _extractScopedDirectoryPrefix(String upstreamPath) {
    final int lastSlashIndex = upstreamPath.lastIndexOf('/');
    if (lastSlashIndex <= 0) {
      return null;
    }
    final String directoryPrefix = upstreamPath.substring(
      0,
      lastSlashIndex + 1,
    );
    final List<String> nonEmptySegments = directoryPrefix
        .split('/')
        .where((String segment) => segment.isNotEmpty)
        .toList(growable: false);
    // WHY: Requiring at least 2 non-empty path segments (e.g.
    // `/Videos/<itemId>/` or `/jellyfin/Videos/<itemId>/`) ensures the HLS
    // segment allowlist stays strictly confined to the active media item's
    // directory and can never expose sibling movies or general API routes.
    if (nonEmptySegments.length < _minimumHlsPrefixSegmentCount) {
      return null;
    }
    return directoryPrefix;
  }

  static String? _normalizeRelayBaseUrl(String rawRelayBaseUrl) {
    String normalized = rawRelayBaseUrl.trim();
    while (normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    if (normalized.isEmpty) {
      return null;
    }
    if (!OpenfinServerUrlValidator.isVerifiedLanCastRelayUrl(
      '$normalized/probe',
      expectedRelayBaseUrl: normalized,
    )) {
      return null;
    }
    return normalized;
  }
}

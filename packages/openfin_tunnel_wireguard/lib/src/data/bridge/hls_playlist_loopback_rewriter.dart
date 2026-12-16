import 'package:openfin_core/openfin_core.dart';

import '../../domain/loopback_origin_target.dart';

/// Rewrites HLS `.m3u8` master and media playlists served through
/// `LoopbackCapabilityBridgeServer` so root-relative, same-origin absolute, and
/// tag-embedded URIs stay inside `/t/<token>/<slot>/...` while blocking
/// cross-origin SSRF targets.
abstract final class HlsPlaylistLoopbackRewriter {
  static final RegExp _quotedUriAttributePattern = RegExp(r'URI="([^"]+)"');

  /// Rewrites [rawPlaylist] for [allowedOrigin] under [capabilityPathPrefix]
  /// (for example `/t/<64-hex-token>/jellyfin`).
  ///
  /// ### Rewriting & Anti-SSRF Rules
  /// 1. **Relative segment/variant paths** (such as `main.m3u8` or
  ///    `hls1/main/0.ts?api_key=...`) are preserved verbatim because `libmpv`
  ///    resolves them relative to the playlist's `/t/<token>/<slot>/.../master.m3u8`
  ///    loopback URL automatically.
  /// 2. **Root-relative paths** (`/Videos/...`) are prefixed with
  ///    [capabilityPathPrefix] (`/t/<token>/<slot>/Videos/...`) because
  ///    `libmpv` would otherwise resolve a leading `/` to `127.0.0.1:<port>/Videos/...`
  ///    without the capability token.
  /// 3. **Same-origin absolute URLs** (`http://10.8.0.1:8096/Videos/...`) are
  ///    rewritten to `[capabilityPathPrefix]/Videos/...` so `libmpv` never
  ///    attempts to dial private tunnel IPs directly on raw OS sockets.
  /// 4. **Cross-origin absolute URLs or protocol-relative `//host` URLs** abort
  ///    rewriting and return `null` so the bridge blocks the playlist (`403`)
  ///    rather than permitting external/LAN SSRF leaks.
  static String? rewritePlaylist({
    required String rawPlaylist,
    required String capabilityPathPrefix,
    required LoopbackOriginTarget allowedOrigin,
  }) {
    final String normalizedPrefix = capabilityPathPrefix.endsWith('/')
        ? capabilityPathPrefix.substring(0, capabilityPathPrefix.length - 1)
        : capabilityPathPrefix;

    final List<String> rawLines = rawPlaylist.split('\n');
    final List<String> rewrittenLines = <String>[];

    for (final String rawLine in rawLines) {
      final bool hadCarriageReturn = rawLine.endsWith('\r');
      final String cleanLine = hadCarriageReturn
          ? rawLine.substring(0, rawLine.length - 1)
          : rawLine;
      final String trimmedLine = cleanLine.trim();

      if (trimmedLine.isEmpty) {
        rewrittenLines.add(hadCarriageReturn ? '$cleanLine\r' : cleanLine);
        continue;
      }

      if (trimmedLine.startsWith('#')) {
        if (!cleanLine.contains('URI="')) {
          rewrittenLines.add(hadCarriageReturn ? '$cleanLine\r' : cleanLine);
          continue;
        }

        // Rewrite embedded `URI="..."` attributes inside `#EXT-X-KEY`,
        // `#EXT-X-MAP`, `#EXT-X-MEDIA`, `#EXT-X-I-FRAME-STREAM-INF`, etc.
        bool encounteredForbiddenUri = false;
        final String rewrittenTagLine = cleanLine.replaceAllMapped(
          _quotedUriAttributePattern,
          (Match match) {
            final String originalUri = match.group(1) ?? '';
            final String? rewrittenUri = _rewriteSingleUri(
              rawUri: originalUri,
              capabilityPathPrefix: normalizedPrefix,
              allowedOrigin: allowedOrigin,
            );
            if (rewrittenUri == null) {
              encounteredForbiddenUri = true;
              return '';
            }
            return 'URI="$rewrittenUri"';
          },
        );

        if (encounteredForbiddenUri) {
          return null;
        }
        rewrittenLines.add(
          hadCarriageReturn ? '$rewrittenTagLine\r' : rewrittenTagLine,
        );
        continue;
      }

      final String? rewrittenSegmentUri = _rewriteSingleUri(
        rawUri: trimmedLine,
        capabilityPathPrefix: normalizedPrefix,
        allowedOrigin: allowedOrigin,
      );
      if (rewrittenSegmentUri == null) {
        return null;
      }
      rewrittenLines.add(
        hadCarriageReturn ? '$rewrittenSegmentUri\r' : rewrittenSegmentUri,
      );
    }

    return rewrittenLines.join('\n');
  }

  static String? _rewriteSingleUri({
    required String rawUri,
    required String capabilityPathPrefix,
    required LoopbackOriginTarget allowedOrigin,
  }) {
    final String trimmed = rawUri.trim();
    if (trimmed.isEmpty) {
      return trimmed;
    }

    // Protocol-relative `//host/...` URIs bypass origin confinement and are
    // rejected immediately.
    if (trimmed.startsWith('//')) {
      return null;
    }

    // Already capability-prefixed root-relative path.
    if (trimmed == capabilityPathPrefix ||
        trimmed.startsWith('$capabilityPathPrefix/')) {
      return trimmed;
    }

    // Root-relative path (`/Videos/.../seg0.ts?api_key=...`).
    if (trimmed.startsWith('/')) {
      return '$capabilityPathPrefix$trimmed';
    }

    // Explicit scheme (`http://`, `https://`, `file://`, `data:`, etc.).
    final int colonIndex = trimmed.indexOf(':');
    final int slashIndex = trimmed.indexOf('/');
    final bool hasExplicitScheme =
        colonIndex > 0 && (slashIndex < 0 || colonIndex < slashIndex);
    if (hasExplicitScheme) {
      final String? targetOrigin =
          OpenfinServerUrlValidator.extractCanonicalOrigin(trimmed);
      if (targetOrigin == null ||
          targetOrigin != allowedOrigin.canonicalOrigin) {
        return null;
      }
      final Uri? parsedUri = Uri.tryParse(trimmed);
      if (parsedUri == null) {
        return null;
      }
      final String normalizedPath = parsedUri.path.isEmpty
          ? '/'
          : (parsedUri.path.startsWith('/')
                ? parsedUri.path
                : '/${parsedUri.path}');
      final String querySuffix = parsedUri.hasQuery
          ? '?${parsedUri.query}'
          : '';
      return '$capabilityPathPrefix$normalizedPath$querySuffix';
    }

    // Relative path (`main.m3u8` or `hls1/main/0.ts`) resolves naturally inside
    // the capability prefix directory.
    return trimmed;
  }
}

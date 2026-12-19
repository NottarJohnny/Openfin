package main

import (
	"net/url"
	"regexp"
	"strconv"
	"strings"
)

var hlsQuotedURIAttributePattern = regexp.MustCompile(`URI="([^"]+)"`)

// extractCanonicalOrigin normalizes rawURL into a strict `scheme://host[:port]`
// canonical origin matching OpenfinServerUrlValidator.extractCanonicalOrigin in
// openfin_core. Rejects non-HTTP(S) schemes, userinfo, missing hosts, and
// out-of-range ports.
func extractCanonicalOrigin(rawURL string) (string, bool) {
	trimmed := strings.TrimSpace(rawURL)
	if trimmed == "" {
		return "", false
	}

	parsed, err := url.Parse(trimmed)
	if err != nil {
		return "", false
	}

	scheme := strings.ToLower(parsed.Scheme)
	if scheme != "http" && scheme != "https" {
		return "", false
	}
	if parsed.User != nil {
		return "", false
	}

	host := strings.ToLower(strings.TrimSpace(parsed.Hostname()))
	if host == "" {
		return "", false
	}

	port := parsed.Port()
	if port != "" {
		portNum, convErr := strconv.Atoi(port)
		if convErr != nil || portNum < 1 || portNum > 65535 {
			return "", false
		}
		if (scheme == "http" && portNum == 80) || (scheme == "https" && portNum == 443) {
			port = ""
		}
	}

	formattedHost := host
	if strings.Contains(host, ":") {
		formattedHost = "[" + host + "]"
	}

	if port != "" {
		return scheme + "://" + formattedHost + ":" + port, true
	}
	return scheme + "://" + formattedHost, true
}

// rewriteHlsPlaylist is the exact Go-native port of Dart's
// HlsPlaylistLoopbackRewriter.rewritePlaylist.
//
// Rewriting & Anti-SSRF invariants (ADR-0013):
//  1. Relative segment/variant paths (`main.m3u8`, `hls1/main/0.ts`) are
//     preserved verbatim so libmpv resolves them within `/t/<token>/<slot>/...`.
//  2. Root-relative paths (`/Videos/...`) are prefixed with capabilityPathPrefix.
//  3. Same-origin absolute URLs are rewritten under capabilityPathPrefix.
//  4. Cross-origin absolute URLs or protocol-relative `//host/...` URLs (either
//     on URI lines or inside `#EXT-X-*` `URI="..."` attributes) abort rewriting
//     and return ("", false) so the bridge rejects the playlist with HTTP 403.
func rewriteHlsPlaylist(rawPlaylist string, capabilityPathPrefix string, allowedOrigin string) (string, bool) {
	normalizedPrefix := strings.TrimSuffix(capabilityPathPrefix, "/")
	rawLines := strings.Split(rawPlaylist, "\n")
	rewrittenLines := make([]string, 0, len(rawLines))

	for _, rawLine := range rawLines {
		hadCarriageReturn := strings.HasSuffix(rawLine, "\r")
		cleanLine := rawLine
		if hadCarriageReturn {
			cleanLine = rawLine[:len(rawLine)-1]
		}
		trimmedLine := strings.TrimSpace(cleanLine)

		if trimmedLine == "" {
			if hadCarriageReturn {
				rewrittenLines = append(rewrittenLines, cleanLine+"\r")
			} else {
				rewrittenLines = append(rewrittenLines, cleanLine)
			}
			continue
		}

		if strings.HasPrefix(trimmedLine, "#") {
			if !strings.Contains(cleanLine, `URI="`) {
				if hadCarriageReturn {
					rewrittenLines = append(rewrittenLines, cleanLine+"\r")
				} else {
					rewrittenLines = append(rewrittenLines, cleanLine)
				}
				continue
			}

			// Rewrite embedded `URI="..."` attributes inside `#EXT-X-KEY`,
			// `#EXT-X-MAP`, `#EXT-X-MEDIA`, `#EXT-X-I-FRAME-STREAM-INF`, etc.
			encounteredForbiddenURI := false
			rewrittenTagLine := hlsQuotedURIAttributePattern.ReplaceAllStringFunc(cleanLine, func(match string) string {
				submatches := hlsQuotedURIAttributePattern.FindStringSubmatch(match)
				if len(submatches) < 2 {
					encounteredForbiddenURI = true
					return ""
				}
				rewrittenURI, ok := rewriteSingleHlsURI(submatches[1], normalizedPrefix, allowedOrigin)
				if !ok {
					encounteredForbiddenURI = true
					return ""
				}
				return `URI="` + rewrittenURI + `"`
			})

			if encounteredForbiddenURI {
				return "", false
			}
			if hadCarriageReturn {
				rewrittenLines = append(rewrittenLines, rewrittenTagLine+"\r")
			} else {
				rewrittenLines = append(rewrittenLines, rewrittenTagLine)
			}
			continue
		}

		rewrittenSegmentURI, ok := rewriteSingleHlsURI(trimmedLine, normalizedPrefix, allowedOrigin)
		if !ok {
			return "", false
		}
		if hadCarriageReturn {
			rewrittenLines = append(rewrittenLines, rewrittenSegmentURI+"\r")
		} else {
			rewrittenLines = append(rewrittenLines, rewrittenSegmentURI)
		}
	}

	return strings.Join(rewrittenLines, "\n"), true
}

func rewriteSingleHlsURI(rawURI string, capabilityPathPrefix string, allowedOrigin string) (string, bool) {
	trimmed := strings.TrimSpace(rawURI)
	if trimmed == "" {
		return trimmed, true
	}

	// Protocol-relative `//host/...` URIs bypass origin confinement and are
	// rejected immediately.
	if strings.HasPrefix(trimmed, "//") {
		return "", false
	}

	// Already capability-prefixed root-relative path.
	if trimmed == capabilityPathPrefix || strings.HasPrefix(trimmed, capabilityPathPrefix+"/") {
		return trimmed, true
	}

	// Root-relative path (`/Videos/.../seg0.ts?api_key=...`).
	if strings.HasPrefix(trimmed, "/") {
		return capabilityPathPrefix + trimmed, true
	}

	// Explicit scheme (`http://`, `https://`, `file://`, `data:`, etc.).
	colonIndex := strings.IndexByte(trimmed, ':')
	slashIndex := strings.IndexByte(trimmed, '/')
	hasExplicitScheme := colonIndex > 0 && (slashIndex < 0 || colonIndex < slashIndex)
	if hasExplicitScheme {
		targetOrigin, ok := extractCanonicalOrigin(trimmed)
		if !ok || targetOrigin != allowedOrigin {
			return "", false
		}
		parsedURI, err := url.Parse(trimmed)
		if err != nil {
			return "", false
		}
		normalizedPath := parsedURI.EscapedPath()
		if normalizedPath == "" {
			normalizedPath = "/"
		} else if !strings.HasPrefix(normalizedPath, "/") {
			normalizedPath = "/" + normalizedPath
		}
		querySuffix := ""
		if parsedURI.RawQuery != "" {
			querySuffix = "?" + parsedURI.RawQuery
		}
		return capabilityPathPrefix + normalizedPath + querySuffix, true
	}

	// Relative path (`main.m3u8` or `hls1/main/0.ts`) resolves naturally inside
	// the capability prefix directory.
	return trimmed, true
}

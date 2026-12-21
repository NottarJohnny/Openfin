package main

import (
	"context"
	"crypto/rand"
	"crypto/subtle"
	"encoding/hex"
	"errors"
	"fmt"
	"io"
	"net"
	"net/http"
	"net/netip"
	"net/url"
	"os"
	"path"
	"strings"
	"sync"
	"sync/atomic"
	"time"
)

const (
	castRelayPathPrefixMarker = "/c/"
	castRelayCorsAllowMethods = "GET, HEAD, OPTIONS"
	castRelayCorsAllowHeaders = "Range, Origin, Accept, Content-Type, If-Range, If-None-Match, If-Modified-Since"
	castRelayCorsExposeHeader = "Content-Length, Content-Range, Accept-Ranges, Content-Type"
	castRelayCorsMaxAge       = "600"
)

var allowedCastHlsExtensions = map[string]struct{}{
	".m3u8": {},
	".ts":   {},
	".m4s":  {},
	".mp4":  {},
	".aac":  {},
	".vtt":  {},
	".key":  {},
}

// castRelayAllowlistSnapshot is an immutable snapshot swapped atomically into
// lanCastRelay.allowlist so steady-state chunk serving stays 100% lock-free.
type castRelayAllowlistSnapshot struct {
	exactPaths           map[string]struct{}
	hlsDirectoryPrefixes []string
}

type castRelayStartConfig struct {
	BindIpv4             string   `json:"bindIpv4"`
	UpstreamOrigin       string   `json:"upstreamOrigin"`
	PinnedReceiverIpv4   string   `json:"pinnedReceiverIpv4,omitempty"`
	ExactPaths           []string `json:"exactPaths"`
	HlsDirectoryPrefixes []string `json:"hlsDirectoryPrefixes"`
}

type castRelayAllowlistConfig struct {
	ExactPaths           []string `json:"exactPaths"`
	HlsDirectoryPrefixes []string `json:"hlsDirectoryPrefixes"`
}

type castRelayStartResponsePayload struct {
	Ok           bool   `json:"ok"`
	RelayBaseURL string `json:"relayBaseUrl,omitempty"`
	BindIpv4     string `json:"bindIpv4,omitempty"`
	Port         int    `json:"port,omitempty"`
	ErrorCode    string `json:"errorCode,omitempty"`
	Message      string `json:"message,omitempty"`
}

// lanCastRelay hosts the ADR-0015 session-scoped LAN HTTP Cast Relay directly
// inside openfin_wg_netstack so Chromecast and AirPlay receivers stream media
// over `gVisor netstack` -> pooled 128 KiB `io.CopyBuffer` -> LAN TCP socket
// with zero per-chunk Dart<->Go FFI calls.
type lanCastRelay struct {
	listener           net.Listener
	server             *http.Server
	httpClient         *http.Client
	bindIpv4           string
	port               int
	upstreamOrigin     string
	pinnedReceiverAddr netip.Addr
	hasPinnedReceiver  bool
	sessionToken       string
	sessionTokenBytes  []byte
	baseURL            string
	allowlist          atomic.Pointer[castRelayAllowlistSnapshot]
	copyBufPool        sync.Pool
}

// startLanCastRelay validates bindIpv4 strictly against RFC 1918 private IPv4
// ranges, optionally pins pinnedReceiverIpv4, generates a 256-bit CSPRNG hex
// session token, binds strictly to `<bindIpv4>:0` over `tcp4`, and starts the
// hardened active-media-only HTTP server.
func startLanCastRelay(
	httpClient *http.Client,
	cfg castRelayStartConfig,
) (*lanCastRelay, string, error) {
	if httpClient == nil {
		return nil, "OPENFIN_WIREGUARD_NOT_CONNECTED", errors.New("WireGuard netstack HTTP client is not initialized")
	}

	bindAddr, err := netip.ParseAddr(strings.TrimSpace(cfg.BindIpv4))
	if err != nil || !isStrictRfc1918Ipv4(bindAddr) {
		return nil, "OPENFIN_PLAYER_CAST_VPN_RELAY_NO_LOCAL_NETWORK", errors.New("LAN Cast relay bind address must be a strict RFC 1918 IPv4 literal")
	}
	canonicalBindIpv4 := bindAddr.Unmap().String()

	canonicalUpstreamOrigin, ok := extractCanonicalOrigin(cfg.UpstreamOrigin)
	if !ok {
		return nil, "OPENFIN_PLAYER_CAST_VPN_RELAY_START_FAILED", errors.New("invalid upstream Jellyfin origin for LAN Cast relay")
	}

	var pinnedAddr netip.Addr
	hasPinned := false
	trimmedPinned := strings.TrimSpace(cfg.PinnedReceiverIpv4)
	if trimmedPinned != "" {
		parsedPinned, parseErr := netip.ParseAddr(trimmedPinned)
		if parseErr == nil && isStrictRfc1918Ipv4(parsedPinned) {
			pinnedAddr = parsedPinned.Unmap()
			hasPinned = true
		}
	}

	initialSnapshot := sanitizeCastRelayAllowlist(cfg.ExactPaths, cfg.HlsDirectoryPrefixes)
	if initialSnapshot.isEmpty() {
		return nil, "OPENFIN_PLAYER_CAST_VPN_RELAY_START_FAILED", errors.New("LAN Cast relay requires at least one allowlisted active media path")
	}

	tokenBytes := make([]byte, capabilityTokenByteLength)
	if _, err := rand.Read(tokenBytes); err != nil {
		return nil, "OPENFIN_PLAYER_CAST_VPN_RELAY_START_FAILED", fmt.Errorf("failed to generate 256-bit LAN Cast relay token: %w", err)
	}
	sessionToken := hex.EncodeToString(tokenBytes)

	// WHY: Always bind strictly to the host's active RFC 1918 IPv4 literal on
	// an OS-assigned ephemeral port (`tcp4`) — never `0.0.0.0`, loopback, or a
	// cellular/public interface.
	listener, err := net.Listen("tcp4", net.JoinHostPort(canonicalBindIpv4, "0"))
	if err != nil {
		return nil, "OPENFIN_PLAYER_CAST_VPN_RELAY_START_FAILED", fmt.Errorf("failed to bind LAN Cast relay listener: %w", err)
	}

	tcpAddr, ok := listener.Addr().(*net.TCPAddr)
	if !ok {
		_ = listener.Close()
		return nil, "OPENFIN_PLAYER_CAST_VPN_RELAY_START_FAILED", fmt.Errorf("unexpected LAN Cast relay listener address type %T", listener.Addr())
	}

	relay := &lanCastRelay{
		listener:           listener,
		httpClient:         httpClient,
		bindIpv4:           canonicalBindIpv4,
		port:               tcpAddr.Port,
		upstreamOrigin:     canonicalUpstreamOrigin,
		pinnedReceiverAddr: pinnedAddr,
		hasPinnedReceiver:  hasPinned,
		sessionToken:       sessionToken,
		sessionTokenBytes:  []byte(sessionToken),
		baseURL:            fmt.Sprintf("http://%s:%d/c/%s", canonicalBindIpv4, tcpAddr.Port, sessionToken),
		copyBufPool: sync.Pool{
			New: func() any {
				buf := make([]byte, streamCopyBufferSizeBytes)
				return &buf
			},
		},
	}
	relay.allowlist.Store(initialSnapshot)

	relay.server = &http.Server{
		Handler:           relay,
		ReadHeaderTimeout: 15 * time.Second,
		IdleTimeout:       90 * time.Second,
	}

	go func() {
		_ = relay.server.Serve(listener)
	}()

	return relay, "", nil
}

// UpdateAllowlist atomically replaces the active-media allowlist so any
// previously active movie/episode paths are immediately rejected with 403.
func (c *lanCastRelay) UpdateAllowlist(exactPaths []string, hlsDirectoryPrefixes []string) error {
	if c == nil {
		return errors.New("LAN Cast relay is not active")
	}
	nextSnapshot := sanitizeCastRelayAllowlist(exactPaths, hlsDirectoryPrefixes)
	if nextSnapshot.isEmpty() {
		return errors.New("LAN Cast relay allowlist cannot be empty")
	}
	c.allowlist.Store(nextSnapshot)
	return nil
}

// Close clears the allowlist, revokes the ephemeral session token, and
// immediately terminates the LAN listener and all active receiver connections.
func (c *lanCastRelay) Close() {
	if c == nil {
		return
	}
	c.allowlist.Store(&castRelayAllowlistSnapshot{})
	if c.server != nil {
		_ = c.server.Close()
	}
}

func (c *lanCastRelay) ServeHTTP(w http.ResponseWriter, r *http.Request) {
	// Gate 1: Hybrid Source IP Pinning — always require RFC 1918 private LAN
	// IPv4, and enforce exact Chromecast IPv4 match when exposed by the SDK.
	remoteAddr, ok := parseRemoteIpv4Addr(r.RemoteAddr)
	if !ok || !isStrictRfc1918Ipv4(remoteAddr) {
		writeSimpleStatus(w, http.StatusForbidden, "")
		return
	}
	if c.hasPinnedReceiver && remoteAddr != c.pinnedReceiverAddr {
		writeSimpleStatus(w, http.StatusForbidden, "")
		return
	}

	// Gate 2: Read-only media HTTP methods only (`GET`, `HEAD`, `OPTIONS`).
	if r.Method != http.MethodGet && r.Method != http.MethodHead && r.Method != http.MethodOptions {
		w.Header().Set("Allow", castRelayCorsAllowMethods)
		writeSimpleStatus(w, http.StatusMethodNotAllowed, "")
		return
	}

	// Gate 3: Constant-time 256-bit CSPRNG capability token verification on
	// `/c/<64-hex-token>/<upstreamPath>` prior to CORS or upstream dialing.
	rawEscapedPath := r.URL.EscapedPath()
	if !strings.HasPrefix(rawEscapedPath, castRelayPathPrefixMarker) {
		writeSimpleStatus(w, http.StatusForbidden, "")
		return
	}
	afterMarker := rawEscapedPath[len(castRelayPathPrefixMarker):]
	tokenEnd := strings.IndexByte(afterMarker, '/')
	if tokenEnd <= 0 {
		writeSimpleStatus(w, http.StatusForbidden, "")
		return
	}
	candidateToken := afterMarker[:tokenEnd]
	if len(candidateToken) != len(c.sessionTokenBytes) ||
		subtle.ConstantTimeCompare([]byte(candidateToken), c.sessionTokenBytes) != 1 {
		writeSimpleStatus(w, http.StatusForbidden, "")
		return
	}

	upstreamPath := afterMarker[tokenEnd:]
	if upstreamPath == "" {
		writeSimpleStatus(w, http.StatusForbidden, "")
		return
	}

	// Gate 4: Answer Chromecast CORS preflight (`OPTIONS`) locally without
	// dialing `gVisor netstack`, after verifying source IP and 256-bit token.
	if r.Method == http.MethodOptions {
		setCastRelayCorsHeaders(w.Header())
		w.Header().Set("Access-Control-Max-Age", castRelayCorsMaxAge)
		w.WriteHeader(http.StatusNoContent)
		return
	}

	// Gate 5: Strict path traversal and malformed-path rejection.
	if hasForbiddenCastRelayTraversal(upstreamPath) {
		writeSimpleStatus(w, http.StatusForbidden, "")
		return
	}

	// Gate 6: Lock-free atomic active-media-only allowlist authorization.
	snapshot := c.allowlist.Load()
	if !snapshot.isPathAuthorized(upstreamPath) {
		writeSimpleStatus(w, http.StatusForbidden, "")
		return
	}

	capabilityPrefix := "/c/" + c.sessionToken
	upstreamURL := c.upstreamOrigin + upstreamPath
	if r.URL.RawQuery != "" {
		upstreamURL += "?" + r.URL.RawQuery
	}

	// Anti-SSRF defense-in-depth: confirm reconstructed URL still resolves
	// strictly to the registered Jellyfin upstream origin.
	verifiedOrigin, originOk := extractCanonicalOrigin(upstreamURL)
	if !originOk || verifiedOrigin != c.upstreamOrigin {
		writeSimpleStatus(w, http.StatusForbidden, "")
		return
	}

	// Gate 7: Execute upstream request strictly inside `gVisor netstack` with
	// `r.Context()` so receiver seeks/disconnects immediately abort stale work.
	upstreamReq, err := http.NewRequestWithContext(r.Context(), r.Method, upstreamURL, nil)
	if err != nil {
		writeSimpleStatus(w, http.StatusBadGateway, "OPENFIN_WIREGUARD_TUNNEL_CONNECTION_FAILED")
		return
	}

	isHlsRequestPath := strings.HasSuffix(strings.ToLower(upstreamPath), ".m3u8")
	copyFilteredRequestHeaders(r.Header, upstreamReq.Header, isHlsRequestPath)

	resp, err := c.httpClient.Do(upstreamReq)
	if err != nil {
		if errors.Is(err, context.Canceled) || r.Context().Err() != nil {
			// Receiver closed the LAN socket early (for example Chromecast seek).
			return
		}
		bridgeErrorCode := classifyBridgeError(err)
		sanitizedDetail := redactCapabilityTokens(err.Error())
		_, _ = fmt.Fprintf(
			os.Stderr,
			"[OpenfinVPN] Cast relay -> %s failed (%s): %s\n",
			c.upstreamOrigin,
			bridgeErrorCode,
			sanitizedDetail,
		)
		writeSimpleStatus(w, http.StatusBadGateway, bridgeErrorCode)
		return
	}
	defer func() {
		_ = resp.Body.Close()
	}()

	// Gate 8: Anti-SSRF `3xx` redirect verification (blocking cross-origin AND
	// out-of-allowlist redirects) and HLS `.m3u8` bounded rewrite + verification.
	rewrittenLocation := ""
	if isRedirectStatusCode(resp.StatusCode) {
		rawLocation := strings.TrimSpace(resp.Header.Get("Location"))
		if rawLocation != "" {
			safeLocation, locationAllowed := validateAndRewriteCastRelayRedirect(
				rawLocation,
				upstreamPath,
				capabilityPrefix,
				c.upstreamOrigin,
				snapshot,
			)
			if !locationAllowed {
				writeSimpleStatus(w, http.StatusForbidden, "")
				return
			}
			rewrittenLocation = safeLocation
		}
	}

	// WHY: Skip playlist body buffering on `HEAD` requests so upstream
	// `Content-Length` metadata is preserved instead of being overwritten with 0.
	if r.Method != http.MethodHead && isHlsPlaylistResponse(upstreamPath, resp.Header, resp.StatusCode) {
		c.serveRewrittenCastHlsPlaylist(w, resp, upstreamPath, capabilityPrefix, snapshot)
		return
	}

	// Gate 9: Zero-FFI pooled 128 KiB streaming with full Range/206 & CORS.
	copyFilteredResponseHeaders(resp.Header, w.Header(), rewrittenLocation, -1)
	setCastRelayCorsHeaders(w.Header())
	w.WriteHeader(resp.StatusCode)

	if strings.EqualFold(r.Method, http.MethodHead) {
		return
	}

	bufPtr := c.copyBufPool.Get().(*[]byte)
	defer c.copyBufPool.Put(bufPtr)
	_, _ = io.CopyBuffer(w, resp.Body, *bufPtr)
}

func (c *lanCastRelay) serveRewrittenCastHlsPlaylist(
	w http.ResponseWriter,
	resp *http.Response,
	playlistUpstreamPath string,
	capabilityPrefix string,
	snapshot *castRelayAllowlistSnapshot,
) {
	limited := io.LimitReader(resp.Body, maxBufferedHlsPlaylistBytes+1)
	rawBytes, err := io.ReadAll(limited)
	if err != nil {
		writeSimpleStatus(w, http.StatusBadGateway, classifyBridgeError(err))
		return
	}
	if len(rawBytes) > maxBufferedHlsPlaylistBytes {
		writeSimpleStatus(w, http.StatusRequestEntityTooLarge, "")
		return
	}

	rewrittenPlaylist, ok := rewriteHlsPlaylist(string(rawBytes), capabilityPrefix, c.upstreamOrigin)
	if !ok {
		writeSimpleStatus(w, http.StatusForbidden, "")
		return
	}

	// Defense-in-depth: confirm every rewritten URI inside the playlist stays
	// strictly within the active-media allowlist (preventing an upstream
	// playlist from referencing `/Users` or another media item).
	if !verifyRewrittenHlsPlaylistAllowlist(
		rewrittenPlaylist,
		playlistUpstreamPath,
		capabilityPrefix,
		snapshot,
	) {
		writeSimpleStatus(w, http.StatusForbidden, "")
		return
	}

	rewrittenBytes := []byte(rewrittenPlaylist)
	copyFilteredResponseHeaders(resp.Header, w.Header(), "", len(rewrittenBytes))
	setCastRelayCorsHeaders(w.Header())
	w.WriteHeader(resp.StatusCode)
	_, _ = w.Write(rewrittenBytes)
}

func (s *castRelayAllowlistSnapshot) isEmpty() bool {
	if s == nil {
		return true
	}
	return len(s.exactPaths) == 0 && len(s.hlsDirectoryPrefixes) == 0
}

func (s *castRelayAllowlistSnapshot) isPathAuthorized(upstreamPath string) bool {
	if s == nil || upstreamPath == "" || hasForbiddenCastRelayTraversal(upstreamPath) {
		return false
	}
	if _, exactMatch := s.exactPaths[upstreamPath]; exactMatch {
		return true
	}
	if len(s.hlsDirectoryPrefixes) == 0 || !hasAllowedCastHlsExtension(upstreamPath) {
		return false
	}
	for _, prefix := range s.hlsDirectoryPrefixes {
		if strings.HasPrefix(upstreamPath, prefix) {
			return true
		}
	}
	return false
}

func sanitizeCastRelayAllowlist(
	exactPaths []string,
	hlsDirectoryPrefixes []string,
) *castRelayAllowlistSnapshot {
	exactSet := make(map[string]struct{}, len(exactPaths))
	for _, rawPath := range exactPaths {
		trimmed := strings.TrimSpace(rawPath)
		if trimmed == "" || !strings.HasPrefix(trimmed, "/") || hasForbiddenCastRelayTraversal(trimmed) {
			continue
		}
		exactSet[trimmed] = struct{}{}
	}

	seenPrefixes := make(map[string]struct{}, len(hlsDirectoryPrefixes))
	prefixes := make([]string, 0, len(hlsDirectoryPrefixes))
	for _, rawPrefix := range hlsDirectoryPrefixes {
		trimmed := strings.TrimSpace(rawPrefix)
		if trimmed == "" || !strings.HasPrefix(trimmed, "/") {
			continue
		}
		if !strings.HasSuffix(trimmed, "/") {
			trimmed += "/"
		}
		if hasForbiddenCastRelayTraversal(trimmed) {
			continue
		}
		// WHY: Require at least 2 non-empty segments (e.g. `/Videos/<itemId>/`
		// or `/jellyfin/Videos/<itemId>/`) so broad server-wide prefixes like
		// `/` or `/Videos/` can never be admitted into the HLS allowlist.
		if countNonEmptyPathSegments(trimmed) < 2 {
			continue
		}
		if _, dup := seenPrefixes[trimmed]; dup {
			continue
		}
		seenPrefixes[trimmed] = struct{}{}
		prefixes = append(prefixes, trimmed)
	}

	return &castRelayAllowlistSnapshot{
		exactPaths:           exactSet,
		hlsDirectoryPrefixes: prefixes,
	}
}

func countNonEmptyPathSegments(p string) int {
	trimmed := strings.Trim(p, "/")
	if trimmed == "" {
		return 0
	}
	count := 0
	for _, segment := range strings.Split(trimmed, "/") {
		if segment != "" {
			count++
		}
	}
	return count
}

func hasAllowedCastHlsExtension(upstreamPath string) bool {
	lowerPath := strings.ToLower(upstreamPath)
	dotIndex := strings.LastIndexByte(lowerPath, '.')
	slashIndex := strings.LastIndexByte(lowerPath, '/')
	if dotIndex < 0 || dotIndex < slashIndex {
		return false
	}
	ext := lowerPath[dotIndex:]
	_, allowed := allowedCastHlsExtensions[ext]
	return allowed
}

func hasForbiddenCastRelayTraversal(rawEscapedPath string) bool {
	if rawEscapedPath == "" || !strings.HasPrefix(rawEscapedPath, "/") {
		return true
	}
	lowerPath := strings.ToLower(rawEscapedPath)
	if strings.Contains(lowerPath, "//") ||
		strings.Contains(lowerPath, `\`) ||
		strings.Contains(lowerPath, "\x00") ||
		strings.Contains(lowerPath, "%00") ||
		strings.Contains(lowerPath, "%2e") ||
		strings.Contains(lowerPath, "%2f") ||
		strings.Contains(lowerPath, "%5c") {
		return true
	}
	for _, segment := range strings.Split(rawEscapedPath, "/") {
		if segment == "." || segment == ".." {
			return true
		}
	}
	return false
}

func parseRemoteIpv4Addr(remoteAddr string) (netip.Addr, bool) {
	trimmed := strings.TrimSpace(remoteAddr)
	if trimmed == "" {
		return netip.Addr{}, false
	}
	host := trimmed
	if parsedHost, _, err := net.SplitHostPort(trimmed); err == nil {
		host = parsedHost
	}
	addr, err := netip.ParseAddr(host)
	if err != nil {
		return netip.Addr{}, false
	}
	unmapped := addr.Unmap()
	if !unmapped.Is4() {
		return netip.Addr{}, false
	}
	return unmapped, true
}

func isStrictRfc1918Ipv4(addr netip.Addr) bool {
	if !addr.IsValid() {
		return false
	}
	unmapped := addr.Unmap()
	if !unmapped.Is4() {
		return false
	}
	b := unmapped.As4()
	if b[0] == 10 {
		return true
	}
	if b[0] == 172 && b[1] >= 16 && b[1] <= 31 {
		return true
	}
	if b[0] == 192 && b[1] == 168 {
		return true
	}
	return false
}

func setCastRelayCorsHeaders(headers http.Header) {
	headers.Set("Access-Control-Allow-Origin", "*")
	headers.Set("Access-Control-Allow-Methods", castRelayCorsAllowMethods)
	headers.Set("Access-Control-Allow-Headers", castRelayCorsAllowHeaders)
	headers.Set("Access-Control-Expose-Headers", castRelayCorsExposeHeader)
}

func validateAndRewriteCastRelayRedirect(
	rawLocation string,
	currentUpstreamPath string,
	capabilityPrefix string,
	allowedOrigin string,
	snapshot *castRelayAllowlistSnapshot,
) (string, bool) {
	rewrittenLocation, ok := validateAndRewriteRedirectLocation(
		rawLocation,
		capabilityPrefix,
		allowedOrigin,
	)
	if !ok {
		return "", false
	}
	resolvedUpstreamPath, pathOk := resolveCastRelayTargetPath(
		rewrittenLocation,
		currentUpstreamPath,
		capabilityPrefix,
	)
	if !pathOk || !snapshot.isPathAuthorized(resolvedUpstreamPath) {
		return "", false
	}
	return rewrittenLocation, true
}

func verifyRewrittenHlsPlaylistAllowlist(
	rewrittenPlaylist string,
	playlistUpstreamPath string,
	capabilityPrefix string,
	snapshot *castRelayAllowlistSnapshot,
) bool {
	for _, rawLine := range strings.Split(rewrittenPlaylist, "\n") {
		cleanLine := strings.TrimSuffix(rawLine, "\r")
		trimmedLine := strings.TrimSpace(cleanLine)
		if trimmedLine == "" {
			continue
		}
		if strings.HasPrefix(trimmedLine, "#") {
			if !strings.Contains(cleanLine, `URI="`) {
				continue
			}
			matches := hlsQuotedURIAttributePattern.FindAllStringSubmatch(cleanLine, -1)
			for _, match := range matches {
				if len(match) < 2 {
					return false
				}
				targetPath, ok := resolveCastRelayTargetPath(
					match[1],
					playlistUpstreamPath,
					capabilityPrefix,
				)
				if !ok || !snapshot.isPathAuthorized(targetPath) {
					return false
				}
			}
			continue
		}

		targetPath, ok := resolveCastRelayTargetPath(
			trimmedLine,
			playlistUpstreamPath,
			capabilityPrefix,
		)
		if !ok || !snapshot.isPathAuthorized(targetPath) {
			return false
		}
	}
	return true
}

func resolveCastRelayTargetPath(
	rewrittenURI string,
	currentUpstreamPath string,
	capabilityPrefix string,
) (string, bool) {
	trimmed := strings.TrimSpace(rewrittenURI)
	if trimmed == "" || strings.HasPrefix(trimmed, "//") {
		return "", false
	}
	// Strip query and fragment before path inspection.
	rawPathPart := trimmed
	if queryOrFrag := strings.IndexAny(rawPathPart, "?#"); queryOrFrag >= 0 {
		rawPathPart = rawPathPart[:queryOrFrag]
	}
	if rawPathPart == "" {
		return "", false
	}

	if strings.HasPrefix(rawPathPart, capabilityPrefix+"/") {
		candidatePath := rawPathPart[len(capabilityPrefix):]
		if hasForbiddenCastRelayTraversal(candidatePath) {
			return "", false
		}
		return candidatePath, true
	}

	if strings.HasPrefix(rawPathPart, "/") {
		return "", false
	}

	// Reject explicit schemes that were not rewritten under capabilityPrefix.
	colonIndex := strings.IndexByte(rawPathPart, ':')
	slashIndex := strings.IndexByte(rawPathPart, '/')
	if colonIndex > 0 && (slashIndex < 0 || colonIndex < slashIndex) {
		return "", false
	}

	// Reject traversal segments in relative HLS/redirect paths.
	lowerRel := strings.ToLower(rawPathPart)
	if strings.Contains(lowerRel, `\`) ||
		strings.Contains(lowerRel, "\x00") ||
		strings.Contains(lowerRel, "%00") ||
		strings.Contains(lowerRel, "%2e") ||
		strings.Contains(lowerRel, "%2f") ||
		strings.Contains(lowerRel, "%5c") ||
		strings.Contains(lowerRel, "//") {
		return "", false
	}
	for _, seg := range strings.Split(rawPathPart, "/") {
		if seg == "." || seg == ".." {
			return "", false
		}
	}

	// Resolve relative path against currentUpstreamPath's directory without
	// allowing escape above the base directory.
	baseDir := path.Dir(currentUpstreamPath)
	if !strings.HasSuffix(baseDir, "/") {
		baseDir += "/"
	}
	resolved := baseDir + rawPathPart
	if parsed, err := url.Parse(resolved); err != nil || parsed.Host != "" {
		return "", false
	}
	if hasForbiddenCastRelayTraversal(resolved) {
		return "", false
	}
	return resolved, true
}

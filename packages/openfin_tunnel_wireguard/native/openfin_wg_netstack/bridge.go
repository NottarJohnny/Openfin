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
	"net/url"
	"os"
	"regexp"
	"strconv"
	"strings"
	"sync"
	"sync/atomic"
	"time"
)

const (
	capabilityTokenByteLength    = 32
	maxProxyRequestBodyBytes     = 16 * 1024 * 1024
	maxBufferedHlsPlaylistBytes  = 8 * 1024 * 1024
	streamCopyBufferSizeBytes    = 128 * 1024
	bridgeErrorHeaderName          = "X-Openfin-Bridge-Error"
	redactedCapabilityPathMarker   = "/t/<redacted>/"
	redactedCastRelayPathTemplate  = "/c/<redacted-cast-token>$1"
)

var (
	capabilityTokenPathPattern = regexp.MustCompile(`/t/[0-9a-fA-F]{64}/`)
	castRelayTokenPathPattern  = regexp.MustCompile(`/c/[0-9a-fA-F]{64}(/|$|\?|#)`)

	allowedBridgeSlots = map[string]struct{}{
		"jellyfin": {},
		"seerr":    {},
	}

	hopByHopRequestHeaders = map[string]struct{}{
		"host":                {},
		"connection":          {},
		"keep-alive":          {},
		"proxy-authenticate":  {},
		"proxy-authorization": {},
		"te":                  {},
		"trailer":             {},
		"transfer-encoding":   {},
		"upgrade":             {},
	}

	hopByHopResponseHeaders = map[string]struct{}{
		"connection":          {},
		"keep-alive":          {},
		"proxy-authenticate":  {},
		"proxy-authorization": {},
		"te":                  {},
		"trailer":             {},
		"transfer-encoding":   {},
		"upgrade":             {},
	}
)

// loopbackCapabilityBridge hosts the ADR-0013 hardened 127.0.0.1:<port> HTTP
// loopback proxy natively inside Go, eliminating per-chunk Dart FFI Isolate.run
// and dlopen overhead during high-bitrate video streaming while preserving 100%
// of ADR-0013 security invariants.
type loopbackCapabilityBridge struct {
	listener          net.Listener
	server            *http.Server
	httpClient        *http.Client
	sessionToken      string
	sessionTokenBytes []byte
	baseURL           string
	allowedOrigins    atomic.Pointer[map[string]string]
	copyBufPool       sync.Pool
}

// startLoopbackCapabilityBridge binds strictly to IPv4 loopback `127.0.0.1:0`,
// generates a fresh 256-bit CSPRNG hex token, and starts serving requests over
// httpClient.
func startLoopbackCapabilityBridge(
	httpClient *http.Client,
	initialOrigins map[string]string,
) (*loopbackCapabilityBridge, error) {
	tokenBytes := make([]byte, capabilityTokenByteLength)
	if _, err := rand.Read(tokenBytes); err != nil {
		return nil, fmt.Errorf("failed to generate 256-bit loopback capability token: %w", err)
	}
	sessionToken := hex.EncodeToString(tokenBytes)

	listener, err := net.Listen("tcp4", "127.0.0.1:0")
	if err != nil {
		return nil, fmt.Errorf("failed to bind 127.0.0.1 loopback bridge listener: %w", err)
	}

	tcpAddr, ok := listener.Addr().(*net.TCPAddr)
	if !ok {
		_ = listener.Close()
		return nil, fmt.Errorf("unexpected loopback listener address type %T", listener.Addr())
	}

	bridge := &loopbackCapabilityBridge{
		listener:          listener,
		httpClient:        httpClient,
		sessionToken:      sessionToken,
		sessionTokenBytes: []byte(sessionToken),
		baseURL:           fmt.Sprintf("http://127.0.0.1:%d/t/%s", tcpAddr.Port, sessionToken),
		copyBufPool: sync.Pool{
			New: func() any {
				buf := make([]byte, streamCopyBufferSizeBytes)
				return &buf
			},
		},
	}
	bridge.UpdateAllowedOrigins(initialOrigins)

	bridge.server = &http.Server{
		Handler:           bridge,
		ReadHeaderTimeout: 15 * time.Second,
		IdleTimeout:       90 * time.Second,
	}

	go func() {
		_ = bridge.server.Serve(listener)
	}()

	return bridge, nil
}

// BaseURL returns the capability-authenticated loopback base URL
// (`http://127.0.0.1:<port>/t/<64-hex-token>`).
func (b *loopbackCapabilityBridge) BaseURL() string {
	if b == nil {
		return ""
	}
	return b.baseURL
}

// UpdateAllowedOrigins atomically swaps the strict registered slot allowlist
// (`jellyfin` and `seerr`) without dropping active HTTP connections.
func (b *loopbackCapabilityBridge) UpdateAllowedOrigins(rawOrigins map[string]string) {
	if b == nil {
		return
	}
	sanitized := make(map[string]string, len(rawOrigins))
	for rawSlot, rawOrigin := range rawOrigins {
		slot := strings.ToLower(strings.TrimSpace(rawSlot))
		if _, isAllowedSlot := allowedBridgeSlots[slot]; !isAllowedSlot {
			continue
		}
		canonicalOrigin, ok := extractCanonicalOrigin(rawOrigin)
		if !ok {
			continue
		}
		sanitized[slot] = canonicalOrigin
	}
	b.allowedOrigins.Store(&sanitized)
}

// Close invalidates all allowlisted origins and immediately closes the loopback
// listener and active HTTP connections.
func (b *loopbackCapabilityBridge) Close() {
	if b == nil {
		return
	}
	emptyOrigins := make(map[string]string)
	b.allowedOrigins.Store(&emptyOrigins)
	if b.server != nil {
		_ = b.server.Close()
	}
}

func (b *loopbackCapabilityBridge) ServeHTTP(w http.ResponseWriter, r *http.Request) {
	// Step 1: Parse and verify `/t/<64-hex-token>/<slot>/<upstreamPath>`.
	rawEscapedPath := r.URL.EscapedPath()
	if !strings.HasPrefix(rawEscapedPath, "/t/") {
		writeSimpleStatus(w, http.StatusForbidden, "")
		return
	}

	afterT := rawEscapedPath[len("/t/"):]
	tokenEnd := strings.IndexByte(afterT, '/')
	if tokenEnd <= 0 {
		writeSimpleStatus(w, http.StatusForbidden, "")
		return
	}
	candidateToken := afterT[:tokenEnd]

	// Constant-time comparison prevents timing side-channels against the 256-bit
	// per-session capability token.
	if len(candidateToken) != len(b.sessionTokenBytes) ||
		subtle.ConstantTimeCompare([]byte(candidateToken), b.sessionTokenBytes) != 1 {
		writeSimpleStatus(w, http.StatusForbidden, "")
		return
	}

	afterToken := afterT[tokenEnd+1:]
	slot := afterToken
	upstreamPath := "/"
	if slotEnd := strings.IndexByte(afterToken, '/'); slotEnd >= 0 {
		slot = afterToken[:slotEnd]
		upstreamPath = afterToken[slotEnd:]
		if upstreamPath == "" {
			upstreamPath = "/"
		}
	}

	originsMapPtr := b.allowedOrigins.Load()
	if originsMapPtr == nil {
		writeSimpleStatus(w, http.StatusForbidden, "")
		return
	}
	allowedOrigin, slotRegistered := (*originsMapPtr)[slot]
	if !slotRegistered || allowedOrigin == "" {
		writeSimpleStatus(w, http.StatusForbidden, "")
		return
	}

	// Block protocol-relative authority injection (`//evil.host/...`).
	if !strings.HasPrefix(upstreamPath, "/") || strings.HasPrefix(upstreamPath, "//") {
		writeSimpleStatus(w, http.StatusForbidden, "")
		return
	}

	capabilityPrefix := "/t/" + b.sessionToken + "/" + slot
	upstreamURL := allowedOrigin + upstreamPath
	if r.URL.RawQuery != "" {
		upstreamURL += "?" + r.URL.RawQuery
	}

	// Anti-SSRF defense-in-depth: confirm the reconstructed target URL still
	// resolves strictly to the slot's registered canonical origin.
	verifiedOrigin, ok := extractCanonicalOrigin(upstreamURL)
	if !ok || verifiedOrigin != allowedOrigin {
		writeSimpleStatus(w, http.StatusForbidden, "")
		return
	}

	// Step 2: Enforce bounded streaming request body limit (16 MiB).
	if r.ContentLength > maxProxyRequestBodyBytes {
		writeSimpleStatus(w, http.StatusRequestEntityTooLarge, "")
		return
	}

	var bodyReader io.Reader
	if r.Body != nil && r.Body != http.NoBody && (r.ContentLength != 0) {
		bodyReader = http.MaxBytesReader(w, r.Body, maxProxyRequestBodyBytes)
	}

	// Step 3: Build upstream request with r.Context() so client disconnects
	// (such as libmpv Range seeks) immediately cancel the upstream netstack call.
	upstreamReq, err := http.NewRequestWithContext(r.Context(), r.Method, upstreamURL, bodyReader)
	if err != nil {
		writeSimpleStatus(w, http.StatusBadGateway, "OPENFIN_WIREGUARD_TUNNEL_CONNECTION_FAILED")
		return
	}
	if r.ContentLength > 0 {
		upstreamReq.ContentLength = r.ContentLength
	}

	isHlsRequestPath := strings.HasSuffix(strings.ToLower(upstreamPath), ".m3u8")
	copyFilteredRequestHeaders(r.Header, upstreamReq.Header, isHlsRequestPath)

	// Step 4: Execute request exclusively over the WireGuard netstack HTTP client.
	resp, err := b.httpClient.Do(upstreamReq)
	if err != nil {
		var maxBytesErr *http.MaxBytesError
		if errors.As(err, &maxBytesErr) {
			writeSimpleStatus(w, http.StatusRequestEntityTooLarge, "")
			return
		}
		if errors.Is(err, context.Canceled) || r.Context().Err() != nil {
			// Client closed loopback socket early (for example libmpv seek).
			return
		}

		bridgeErrorCode := classifyBridgeError(err)
		sanitizedDetail := redactCapabilityTokens(err.Error())
		_, _ = fmt.Fprintf(
			os.Stderr,
			"[OpenfinVPN] Bridge %s -> %s failed (%s): %s\n",
			slot,
			allowedOrigin,
			bridgeErrorCode,
			sanitizedDetail,
		)
		writeSimpleStatus(w, http.StatusBadGateway, bridgeErrorCode)
		return
	}
	defer func() {
		_ = resp.Body.Close()
	}()

	// Step 5: Validate and rewrite 3xx redirect Location headers before sending
	// any headers to the client so cross-origin redirects are blocked (403).
	rewrittenLocation := ""
	if isRedirectStatusCode(resp.StatusCode) {
		rawLocation := strings.TrimSpace(resp.Header.Get("Location"))
		if rawLocation != "" {
			safeLocation, locationAllowed := validateAndRewriteRedirectLocation(
				rawLocation,
				capabilityPrefix,
				allowedOrigin,
			)
			if !locationAllowed {
				writeSimpleStatus(w, http.StatusForbidden, "")
				return
			}
			rewrittenLocation = safeLocation
		}
	}

	// Step 6: Rewrite HLS `.m3u8` playlists in bounded memory (<= 8 MiB).
	if isHlsPlaylistResponse(upstreamPath, resp.Header, resp.StatusCode) {
		b.serveRewrittenHlsPlaylist(w, resp, capabilityPrefix, allowedOrigin)
		return
	}

	// Step 7: Stream response directly with a pooled 128 KiB buffer, preserving
	// HTTP Range / 206 Partial Content / Content-Range / Content-Length headers.
	copyFilteredResponseHeaders(resp.Header, w.Header(), rewrittenLocation, -1)
	w.WriteHeader(resp.StatusCode)

	if strings.EqualFold(r.Method, http.MethodHead) {
		return
	}

	bufPtr := b.copyBufPool.Get().(*[]byte)
	defer b.copyBufPool.Put(bufPtr)
	_, _ = io.CopyBuffer(w, resp.Body, *bufPtr)
}

func (b *loopbackCapabilityBridge) serveRewrittenHlsPlaylist(
	w http.ResponseWriter,
	resp *http.Response,
	capabilityPrefix string,
	allowedOrigin string,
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

	rewrittenPlaylist, ok := rewriteHlsPlaylist(string(rawBytes), capabilityPrefix, allowedOrigin)
	if !ok {
		writeSimpleStatus(w, http.StatusForbidden, "")
		return
	}

	rewrittenBytes := []byte(rewrittenPlaylist)
	copyFilteredResponseHeaders(resp.Header, w.Header(), "", len(rewrittenBytes))
	w.WriteHeader(resp.StatusCode)
	_, _ = w.Write(rewrittenBytes)
}

func validateAndRewriteRedirectLocation(
	rawLocation string,
	capabilityPrefix string,
	allowedOrigin string,
) (string, bool) {
	if strings.HasPrefix(rawLocation, "//") {
		return "", false
	}
	if strings.HasPrefix(rawLocation, "/") {
		if rawLocation == capabilityPrefix || strings.HasPrefix(rawLocation, capabilityPrefix+"/") {
			return rawLocation, true
		}
		return capabilityPrefix + rawLocation, true
	}

	colonIndex := strings.IndexByte(rawLocation, ':')
	slashIndex := strings.IndexByte(rawLocation, '/')
	hasExplicitScheme := colonIndex > 0 && (slashIndex < 0 || colonIndex < slashIndex)
	if hasExplicitScheme {
		redirectOrigin, ok := extractCanonicalOrigin(rawLocation)
		if !ok || redirectOrigin != allowedOrigin {
			return "", false
		}
		parsedLocation, err := url.Parse(rawLocation)
		if err != nil {
			return "", false
		}
		normalizedPath := parsedLocation.EscapedPath()
		if normalizedPath == "" {
			normalizedPath = "/"
		} else if !strings.HasPrefix(normalizedPath, "/") {
			normalizedPath = "/" + normalizedPath
		}
		querySuffix := ""
		if parsedLocation.RawQuery != "" {
			querySuffix = "?" + parsedLocation.RawQuery
		}
		return capabilityPrefix + normalizedPath + querySuffix, true
	}

	// Relative redirect within the current directory remains inside the
	// capability prefix.
	return rawLocation, true
}

func isRedirectStatusCode(statusCode int) bool {
	switch statusCode {
	case http.StatusMovedPermanently,
		http.StatusFound,
		http.StatusSeeOther,
		http.StatusTemporaryRedirect,
		http.StatusPermanentRedirect:
		return true
	default:
		return false
	}
}

func isHlsPlaylistResponse(upstreamPath string, headers http.Header, statusCode int) bool {
	if statusCode < 200 || statusCode >= 300 {
		return false
	}
	if strings.HasSuffix(strings.ToLower(upstreamPath), ".m3u8") {
		return true
	}
	contentType := strings.ToLower(headers.Get("Content-Type"))
	return strings.Contains(contentType, "mpegurl")
}

func copyFilteredRequestHeaders(src http.Header, dst http.Header, omitAcceptEncoding bool) {
	connectionTokens := parseConnectionHeaderTokens(src)
	for headerName, values := range src {
		lowerName := strings.ToLower(headerName)
		if _, isHopByHop := hopByHopRequestHeaders[lowerName]; isHopByHop {
			continue
		}
		if _, listedInConnection := connectionTokens[lowerName]; listedInConnection {
			continue
		}
		if omitAcceptEncoding && lowerName == "accept-encoding" {
			continue
		}
		for _, value := range values {
			dst.Add(headerName, value)
		}
	}
}

func copyFilteredResponseHeaders(
	src http.Header,
	dst http.Header,
	rewrittenLocation string,
	overrideContentLength int,
) {
	connectionTokens := parseConnectionHeaderTokens(src)
	for headerName, values := range src {
		lowerName := strings.ToLower(headerName)
		if _, isHopByHop := hopByHopResponseHeaders[lowerName]; isHopByHop {
			continue
		}
		if _, listedInConnection := connectionTokens[lowerName]; listedInConnection {
			continue
		}
		if lowerName == "location" && rewrittenLocation != "" {
			continue
		}
		if lowerName == "content-length" && overrideContentLength >= 0 {
			continue
		}
		for _, value := range values {
			dst.Add(headerName, value)
		}
	}
	if rewrittenLocation != "" {
		dst.Set("Location", rewrittenLocation)
	}
	if overrideContentLength >= 0 {
		dst.Set("Content-Length", strconv.Itoa(overrideContentLength))
	}
}

func parseConnectionHeaderTokens(headers http.Header) map[string]struct{} {
	tokens := make(map[string]struct{})
	for _, value := range headers.Values("Connection") {
		for _, part := range strings.Split(value, ",") {
			trimmed := strings.ToLower(strings.TrimSpace(part))
			if trimmed != "" {
				tokens[trimmed] = struct{}{}
			}
		}
	}
	return tokens
}

func classifyBridgeError(err error) string {
	if err == nil {
		return "OPENFIN_WIREGUARD_TUNNEL_CONNECTION_FAILED"
	}
	lowerErr := strings.ToLower(err.Error())
	if strings.Contains(lowerErr, "lookup") ||
		strings.Contains(lowerErr, "no such host") ||
		strings.Contains(lowerErr, "no [interface] dns") {
		return "OPENFIN_WIREGUARD_TUNNEL_DNS_RESOLUTION_FAILED"
	}
	if strings.Contains(lowerErr, "x509:") ||
		strings.Contains(lowerErr, "tls:") ||
		strings.Contains(lowerErr, "certificate") {
		return "OPENFIN_WIREGUARD_TLS_ERROR"
	}
	if errors.Is(err, context.DeadlineExceeded) ||
		strings.Contains(lowerErr, "timeout") ||
		strings.Contains(lowerErr, "deadline exceeded") {
		return "OPENFIN_WIREGUARD_TIMEOUT"
	}
	return "OPENFIN_WIREGUARD_TUNNEL_CONNECTION_FAILED"
}

func redactCapabilityTokens(input string) string {
	redacted := capabilityTokenPathPattern.ReplaceAllString(input, redactedCapabilityPathMarker)
	return castRelayTokenPathPattern.ReplaceAllString(redacted, redactedCastRelayPathTemplate)
}

func writeSimpleStatus(w http.ResponseWriter, statusCode int, bridgeErrorCode string) {
	if bridgeErrorCode != "" {
		w.Header().Set(bridgeErrorHeaderName, bridgeErrorCode)
	}
	w.Header().Set("Content-Type", "text/plain; charset=utf-8")
	w.WriteHeader(statusCode)
	_, _ = fmt.Fprintf(w, "HTTP %d", statusCode)
}

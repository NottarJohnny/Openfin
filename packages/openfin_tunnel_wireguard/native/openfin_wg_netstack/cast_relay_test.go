package main

import (
	"bytes"
	"net/http"
	"net/http/httptest"
	"net/netip"
	"strings"
	"sync"
	"sync/atomic"
	"testing"
	"time"
)

const testCastRelayToken = "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"

func newTestLanCastRelay(
	t *testing.T,
	upstreamOrigin string,
	pinnedReceiverIpv4 string,
	exactPaths []string,
	hlsDirectoryPrefixes []string,
) *lanCastRelay {
	t.Helper()
	snapshot := sanitizeCastRelayAllowlist(exactPaths, hlsDirectoryPrefixes)
	if snapshot.isEmpty() {
		t.Fatalf("test allowlist unexpectedly sanitized to empty")
	}
	var pinnedAddr netip.Addr
	hasPinned := false
	if pinnedReceiverIpv4 != "" {
		pinnedAddr = netip.MustParseAddr(pinnedReceiverIpv4)
		hasPinned = true
	}
	relay := &lanCastRelay{
		httpClient:         newTestUpstreamHTTPClient(),
		bindIpv4:           "192.168.1.42",
		port:               54321,
		upstreamOrigin:     upstreamOrigin,
		pinnedReceiverAddr: pinnedAddr,
		hasPinnedReceiver:  hasPinned,
		sessionToken:       testCastRelayToken,
		sessionTokenBytes:  []byte(testCastRelayToken),
		baseURL:            "http://192.168.1.42:54321/c/" + testCastRelayToken,
		copyBufPool: sync.Pool{
			New: func() any {
				buf := make([]byte, streamCopyBufferSizeBytes)
				return &buf
			},
		},
	}
	relay.allowlist.Store(snapshot)
	return relay
}

func executeCastRelayRequest(
	relay *lanCastRelay,
	method string,
	targetPath string,
	remoteAddr string,
	headers map[string]string,
) *httptest.ResponseRecorder {
	req := httptest.NewRequest(method, "http://192.168.1.42:54321"+targetPath, nil)
	req.RemoteAddr = remoteAddr
	for key, value := range headers {
		req.Header.Set(key, value)
	}
	rec := httptest.NewRecorder()
	relay.ServeHTTP(rec, req)
	return rec
}

func TestStartLanCastRelayRejectsNonRfc1918BindAddressesAndInvalidConfig(t *testing.T) {
	invalidBindIPs := []struct {
		name     string
		bindIpv4 string
	}{
		{name: "wildcard_all_interfaces", bindIpv4: "0.0.0.0"},
		{name: "loopback_ipv4", bindIpv4: "127.0.0.1"},
		{name: "public_ipv4", bindIpv4: "8.8.8.8"},
		{name: "cgnat_ipv4", bindIpv4: "100.64.0.1"},
		{name: "link_local_ipv4", bindIpv4: "169.254.1.1"},
		{name: "rfc1918_172_lower_boundary", bindIpv4: "172.15.255.254"},
		{name: "rfc1918_172_upper_boundary", bindIpv4: "172.32.0.1"},
		{name: "ipv6_loopback", bindIpv4: "::1"},
		{name: "ipv6_ula", bindIpv4: "fd00::1"},
		{name: "empty_bind", bindIpv4: ""},
	}

	for _, tc := range invalidBindIPs {
		t.Run(tc.name, func(t *testing.T) {
			relay, errCode, err := startLanCastRelay(newTestUpstreamHTTPClient(), castRelayStartConfig{
				BindIpv4:       tc.bindIpv4,
				UpstreamOrigin: "http://10.8.0.10:8096",
				ExactPaths:     []string{"/Videos/item1/stream.mp4"},
			})
			if err == nil || relay != nil {
				if relay != nil {
					relay.Close()
				}
				t.Fatalf("expected bind rejection for %q, got relay=%v err=%v", tc.bindIpv4, relay, err)
			}
			if errCode != "OPENFIN_PLAYER_CAST_VPN_RELAY_NO_LOCAL_NETWORK" {
				t.Fatalf("expected OPENFIN_PLAYER_CAST_VPN_RELAY_NO_LOCAL_NETWORK for %q, got %q", tc.bindIpv4, errCode)
			}
		})
	}

	// Nil HTTP client must fail closed with OPENFIN_WIREGUARD_NOT_CONNECTED.
	if relay, errCode, err := startLanCastRelay(nil, castRelayStartConfig{
		BindIpv4:       "192.168.1.42",
		UpstreamOrigin: "http://10.8.0.10:8096",
		ExactPaths:     []string{"/Videos/item1/stream.mp4"},
	}); err == nil || relay != nil || errCode != "OPENFIN_WIREGUARD_NOT_CONNECTED" {
		t.Fatalf("expected OPENFIN_WIREGUARD_NOT_CONNECTED for nil httpClient, got relay=%v code=%q err=%v", relay, errCode, err)
	}

	// Empty allowlist (or broad prefixes like `/` or `/Videos/` stripped down to empty) must fail closed.
	if relay, errCode, err := startLanCastRelay(newTestUpstreamHTTPClient(), castRelayStartConfig{
		BindIpv4:             "192.168.1.42",
		UpstreamOrigin:       "http://10.8.0.10:8096",
		HlsDirectoryPrefixes: []string{"/", "/Videos/"},
	}); err == nil || relay != nil || errCode != "OPENFIN_PLAYER_CAST_VPN_RELAY_START_FAILED" {
		t.Fatalf("expected OPENFIN_PLAYER_CAST_VPN_RELAY_START_FAILED for broad/empty allowlist, got relay=%v code=%q err=%v", relay, errCode, err)
	}

	// Verify strict RFC 1918 helper across all three private IPv4 blocks.
	for _, valid := range []string{"10.0.0.1", "10.255.255.254", "172.16.0.1", "172.31.255.254", "192.168.0.1", "192.168.255.254"} {
		if !isStrictRfc1918Ipv4(netip.MustParseAddr(valid)) {
			t.Fatalf("expected %s to be accepted as strict RFC 1918 IPv4", valid)
		}
	}
}

func TestLanCastRelayConstantTimeTokenVerification(t *testing.T) {
	var upstreamHits atomic.Int32
	upstream := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		upstreamHits.Add(1)
		w.WriteHeader(http.StatusOK)
		_, _ = w.Write([]byte("media-bytes"))
	}))
	defer upstream.Close()

	relay := newTestLanCastRelay(
		t,
		upstream.URL,
		"",
		[]string{"/Videos/item1/stream.mp4"},
		nil,
	)

	badPaths := []struct {
		name string
		path string
	}{
		{name: "missing_c_prefix", path: "/Videos/item1/stream.mp4"},
		{name: "loopback_t_prefix", path: "/t/" + testCastRelayToken + "/Videos/item1/stream.mp4"},
		{name: "missing_token_segment", path: "/c/"},
		{name: "wrong_64_hex_token", path: "/c/" + strings.Repeat("f", 64) + "/Videos/item1/stream.mp4"},
		{name: "short_token", path: "/c/deadbeef/Videos/item1/stream.mp4"},
		{name: "token_only_no_path", path: "/c/" + testCastRelayToken},
	}

	for _, tc := range badPaths {
		t.Run(tc.name, func(t *testing.T) {
			rec := executeCastRelayRequest(relay, http.MethodGet, tc.path, "192.168.1.88:50000", nil)
			if rec.Code != http.StatusForbidden {
				t.Fatalf("expected 403 Forbidden for %s, got %d", tc.name, rec.Code)
			}
		})
	}

	// OPTIONS preflight with invalid token must also be rejected with 403.
	optBad := executeCastRelayRequest(
		relay,
		http.MethodOptions,
		"/c/"+strings.Repeat("a", 64)+"/Videos/item1/stream.mp4",
		"192.168.1.88:50000",
		nil,
	)
	if optBad.Code != http.StatusForbidden {
		t.Fatalf("expected 403 Forbidden for OPTIONS with invalid token, got %d", optBad.Code)
	}

	if hits := upstreamHits.Load(); hits != 0 {
		t.Fatalf("expected zero upstream dials on invalid token requests, got %d", hits)
	}
}

func TestLanCastRelayHybridSourceIpPinningAndAirPlayFallback(t *testing.T) {
	var upstreamHits atomic.Int32
	upstream := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		upstreamHits.Add(1)
		w.WriteHeader(http.StatusOK)
		_, _ = w.Write([]byte("ok"))
	}))
	defer upstream.Close()

	validPath := "/c/" + testCastRelayToken + "/Videos/item1/stream.mp4"

	// Case A: Pinned Chromecast receiver IPv4 (`192.168.1.88`).
	pinnedRelay := newTestLanCastRelay(
		t,
		upstream.URL,
		"192.168.1.88",
		[]string{"/Videos/item1/stream.mp4"},
		nil,
	)

	rejectedRemotes := []string{
		"127.0.0.1:50000",
		"203.0.113.10:50000",
		"100.64.0.5:50000",
		"[::1]:50000",
		"[fd00::1]:50000",
		"192.168.1.99:50000", // Different RFC 1918 LAN device must be rejected when pinned.
	}
	for _, remote := range rejectedRemotes {
		rec := executeCastRelayRequest(pinnedRelay, http.MethodGet, validPath, remote, nil)
		if rec.Code != http.StatusForbidden {
			t.Fatalf("expected 403 Forbidden for remote %s on pinned relay, got %d", remote, rec.Code)
		}
	}
	if hits := upstreamHits.Load(); hits != 0 {
		t.Fatalf("expected zero upstream dials for rejected source IPs, got %d", hits)
	}

	recPinnedOk := executeCastRelayRequest(pinnedRelay, http.MethodGet, validPath, "192.168.1.88:50000", nil)
	if recPinnedOk.Code != http.StatusOK {
		t.Fatalf("expected 200 OK for matching pinned Chromecast IPv4, got %d", recPinnedOk.Code)
	}

	// Case B: Unpinned AirPlay fallback (RFC 1918 allowed; non-RFC 1918 still blocked).
	unpinnedRelay := newTestLanCastRelay(
		t,
		upstream.URL,
		"",
		[]string{"/Videos/item1/stream.mp4"},
		nil,
	)
	recAirPlayOk := executeCastRelayRequest(unpinnedRelay, http.MethodGet, validPath, "10.0.1.25:51234", nil)
	if recAirPlayOk.Code != http.StatusOK {
		t.Fatalf("expected 200 OK for RFC 1918 AirPlay receiver on unpinned relay, got %d", recAirPlayOk.Code)
	}
	recPublicDenied := executeCastRelayRequest(unpinnedRelay, http.MethodGet, validPath, "198.51.100.7:51234", nil)
	if recPublicDenied.Code != http.StatusForbidden {
		t.Fatalf("expected 403 Forbidden for public IP on unpinned relay, got %d", recPublicDenied.Code)
	}
}

func TestLanCastRelayActiveMediaAllowlistCorsRangeHlsAndMethodGate(t *testing.T) {
	videoPayload := bytes.Repeat([]byte("0123456789abcdef"), 16*1024) // 256 KiB
	var upstreamURL string
	var seenHlsAcceptEncoding string
	var blockedPathHits atomic.Int32

	upstream := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		switch r.URL.Path {
		case "/Videos/item1/stream.mp4":
			http.ServeContent(w, r, "stream.mp4", time.Unix(1700000000, 0), bytes.NewReader(videoPayload))
		case "/Videos/item1/master.m3u8":
			seenHlsAcceptEncoding = r.Header.Get("Accept-Encoding")
			w.Header().Set("Content-Type", "application/vnd.apple.mpegurl")
			playlist := strings.Join([]string{
				"#EXTM3U",
				`#EXT-X-MAP:URI="` + upstreamURL + `/Videos/item1/init.mp4?api_key=abc"`,
				"seg0.ts",
				"/Videos/item1/seg1.m4s?api_key=abc",
			}, "\n")
			_, _ = w.Write([]byte(playlist))
		case "/Videos/item1/seg0.ts":
			w.Header().Set("Content-Type", "video/mp2t")
			_, _ = w.Write([]byte("ts-segment-0"))
		case "/Videos/item1/seg1.m4s":
			w.Header().Set("Content-Type", "video/iso.segment")
			_, _ = w.Write([]byte("m4s-segment-1"))
		case "/Videos/item1/Subtitles/3/Stream.vtt":
			w.Header().Set("Content-Type", "text/vtt")
			_, _ = w.Write([]byte("WEBVTT\n\n00:00:00.000 --> 00:00:02.000\nHello"))
		case "/Items/item1/Images/Backdrop":
			w.Header().Set("Content-Type", "image/jpeg")
			_, _ = w.Write([]byte("jpeg-bytes"))
		default:
			blockedPathHits.Add(1)
			w.WriteHeader(http.StatusOK)
			_, _ = w.Write([]byte("should-never-be-reached"))
		}
	}))
	defer upstream.Close()
	upstreamURL = upstream.URL

	relay := newTestLanCastRelay(
		t,
		upstream.URL,
		"192.168.1.88",
		[]string{
			"/Videos/item1/stream.mp4",
			"/Videos/item1/master.m3u8",
			"/Videos/item1/Subtitles/3/Stream.vtt",
			"/Items/item1/Images/Backdrop",
		},
		[]string{"/Videos/item1/"},
	)

	capPrefix := "/c/" + testCastRelayToken
	receiverAddr := "192.168.1.88:52000"

	// 1. Direct Play Range 206 + CORS headers.
	rangeRec := executeCastRelayRequest(
		relay,
		http.MethodGet,
		capPrefix+"/Videos/item1/stream.mp4",
		receiverAddr,
		map[string]string{"Range": "bytes=1024-2047"},
	)
	if rangeRec.Code != http.StatusPartialContent {
		t.Fatalf("expected 206 Partial Content, got %d", rangeRec.Code)
	}
	if !bytes.Equal(rangeRec.Body.Bytes(), videoPayload[1024:2048]) {
		t.Fatalf("unexpected Range body length=%d", rangeRec.Body.Len())
	}
	if got := rangeRec.Header().Get("Content-Range"); !strings.HasPrefix(got, "bytes 1024-2047/") {
		t.Fatalf("unexpected Content-Range: %q", got)
	}
	if got := rangeRec.Header().Get("Access-Control-Allow-Origin"); got != "*" {
		t.Fatalf("expected Access-Control-Allow-Origin: *, got %q", got)
	}

	// 2. HEAD on allowlisted stream returns 200 with empty body and CORS headers.
	headRec := executeCastRelayRequest(relay, http.MethodHead, capPrefix+"/Videos/item1/stream.mp4", receiverAddr, nil)
	if headRec.Code != http.StatusOK || headRec.Body.Len() != 0 {
		t.Fatalf("expected 200 empty HEAD response, got status=%d len=%d", headRec.Code, headRec.Body.Len())
	}
	if headRec.Header().Get("Access-Control-Allow-Origin") != "*" {
		t.Fatalf("expected CORS header on HEAD response")
	}

	// 3. OPTIONS CORS preflight succeeds locally with 204 No Content without dialing upstream.
	optRec := executeCastRelayRequest(relay, http.MethodOptions, capPrefix+"/Videos/item1/stream.mp4", receiverAddr, nil)
	if optRec.Code != http.StatusNoContent {
		t.Fatalf("expected 204 No Content for valid OPTIONS preflight, got %d", optRec.Code)
	}
	if optRec.Header().Get("Access-Control-Max-Age") != castRelayCorsMaxAge {
		t.Fatalf("unexpected Access-Control-Max-Age: %q", optRec.Header().Get("Access-Control-Max-Age"))
	}

	// 4. HLS .m3u8 playlist rewrite (Accept-Encoding omitted) + .ts / .m4s segments under scoped prefix.
	hlsRec := executeCastRelayRequest(
		relay,
		http.MethodGet,
		capPrefix+"/Videos/item1/master.m3u8",
		receiverAddr,
		map[string]string{"Accept-Encoding": "gzip, deflate"},
	)
	if hlsRec.Code != http.StatusOK {
		t.Fatalf("expected 200 for HLS playlist, got %d", hlsRec.Code)
	}
	if seenHlsAcceptEncoding != "" {
		t.Fatalf("expected Accept-Encoding omitted upstream for .m3u8, got %q", seenHlsAcceptEncoding)
	}
	rewrittenPlaylist := hlsRec.Body.String()
	for _, expected := range []string{
		`#EXT-X-MAP:URI="` + capPrefix + `/Videos/item1/init.mp4?api_key=abc"`,
		"seg0.ts",
		capPrefix + "/Videos/item1/seg1.m4s?api_key=abc",
	} {
		if !strings.Contains(rewrittenPlaylist, expected) {
			t.Fatalf("expected rewritten HLS to contain %q, got:\n%s", expected, rewrittenPlaylist)
		}
	}

	for _, segPath := range []string{"/Videos/item1/seg0.ts", "/Videos/item1/seg1.m4s"} {
		segRec := executeCastRelayRequest(relay, http.MethodGet, capPrefix+segPath, receiverAddr, nil)
		if segRec.Code != http.StatusOK || segRec.Header().Get("Access-Control-Allow-Origin") != "*" {
			t.Fatalf("expected 200 + CORS for HLS segment %s, got %d", segPath, segRec.Code)
		}
	}

	// 5. External WebVTT subtitles & active artwork exact paths succeed with CORS headers.
	subRec := executeCastRelayRequest(relay, http.MethodGet, capPrefix+"/Videos/item1/Subtitles/3/Stream.vtt", receiverAddr, nil)
	if subRec.Code != http.StatusOK || !strings.Contains(subRec.Body.String(), "WEBVTT") {
		t.Fatalf("expected 200 WebVTT subtitle, got status=%d", subRec.Code)
	}
	artRec := executeCastRelayRequest(relay, http.MethodGet, capPrefix+"/Items/item1/Images/Backdrop", receiverAddr, nil)
	if artRec.Code != http.StatusOK || artRec.Body.String() != "jpeg-bytes" {
		t.Fatalf("expected 200 artwork, got status=%d", artRec.Code)
	}

	// 6. Disallowed Jellyfin APIs, Seerr paths, disallowed extensions, and path traversal return 403.
	forbiddenPaths := []string{
		"/Users",
		"/Users/me",
		"/Sessions",
		"/System/Info",
		"/seerr/api/v1/status",
		"/Videos/item2/stream.mp4",
		"/Videos/item1/metadata.json",
		"/Videos/item1/../item2/stream.mp4",
		"/Videos/item1/%2e%2e/Users",
		"/Videos/item1//seg0.ts",
		"/Videos/item1/%2fseg0.ts",
		"/Videos/item1/%5cseg0.ts",
	}
	for _, badPath := range forbiddenPaths {
		rec := executeCastRelayRequest(relay, http.MethodGet, capPrefix+badPath, receiverAddr, nil)
		if rec.Code != http.StatusForbidden {
			t.Fatalf("expected 403 Forbidden for %s, got %d", badPath, rec.Code)
		}
	}

	// 7. Mutating HTTP methods return 405 Method Not Allowed with Allow header.
	for _, method := range []string{http.MethodPost, http.MethodPut, http.MethodPatch, http.MethodDelete} {
		rec := executeCastRelayRequest(relay, method, capPrefix+"/Videos/item1/stream.mp4", receiverAddr, nil)
		if rec.Code != http.StatusMethodNotAllowed {
			t.Fatalf("expected 405 Method Not Allowed for %s, got %d", method, rec.Code)
		}
		if got := rec.Header().Get("Allow"); got != castRelayCorsAllowMethods {
			t.Fatalf("expected Allow: %q for %s, got %q", castRelayCorsAllowMethods, method, got)
		}
	}

	if hits := blockedPathHits.Load(); hits != 0 {
		t.Fatalf("expected zero upstream dials for disallowed paths/methods, got %d", hits)
	}
}

func TestLanCastRelayAtomicAllowlistSwapInvalidatesPreviousItem(t *testing.T) {
	var item1Hits atomic.Int32
	upstream := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if strings.HasPrefix(r.URL.Path, "/Videos/item1/") {
			item1Hits.Add(1)
		}
		w.WriteHeader(http.StatusOK)
		_, _ = w.Write([]byte("served:" + r.URL.Path))
	}))
	defer upstream.Close()

	relay := newTestLanCastRelay(
		t,
		upstream.URL,
		"192.168.1.88",
		[]string{"/Videos/item1/stream.mp4"},
		[]string{"/Videos/item1/"},
	)

	capPrefix := "/c/" + testCastRelayToken
	receiverAddr := "192.168.1.88:52001"

	// Before swap: item1 succeeds, item2 is rejected.
	if rec := executeCastRelayRequest(relay, http.MethodGet, capPrefix+"/Videos/item1/stream.mp4", receiverAddr, nil); rec.Code != http.StatusOK {
		t.Fatalf("expected 200 for item1 before swap, got %d", rec.Code)
	}
	if rec := executeCastRelayRequest(relay, http.MethodGet, capPrefix+"/Videos/item2/stream.mp4", receiverAddr, nil); rec.Code != http.StatusForbidden {
		t.Fatalf("expected 403 for item2 before swap, got %d", rec.Code)
	}

	// Rejecting an empty allowlist update must leave the current snapshot intact.
	if err := relay.UpdateAllowlist(nil, []string{"/Videos/"}); err == nil {
		t.Fatalf("expected error when swapping to an empty/broad allowlist")
	}

	// Atomically swap to item2.
	if err := relay.UpdateAllowlist([]string{"/Videos/item2/stream.mp4"}, []string{"/Videos/item2/"}); err != nil {
		t.Fatalf("unexpected error swapping allowlist to item2: %v", err)
	}
	hitsBeforeOldRequest := item1Hits.Load()

	// After swap: item2 succeeds, item1 is immediately 403 without dialing upstream.
	if rec := executeCastRelayRequest(relay, http.MethodGet, capPrefix+"/Videos/item2/stream.mp4", receiverAddr, nil); rec.Code != http.StatusOK {
		t.Fatalf("expected 200 for item2 after swap, got %d", rec.Code)
	}
	if rec := executeCastRelayRequest(relay, http.MethodGet, capPrefix+"/Videos/item1/stream.mp4", receiverAddr, nil); rec.Code != http.StatusForbidden {
		t.Fatalf("expected 403 for prior item1 after swap, got %d", rec.Code)
	}
	if rec := executeCastRelayRequest(relay, http.MethodGet, capPrefix+"/Videos/item1/seg0.ts", receiverAddr, nil); rec.Code != http.StatusForbidden {
		t.Fatalf("expected 403 for prior item1 HLS segment after swap, got %d", rec.Code)
	}
	if item1Hits.Load() != hitsBeforeOldRequest {
		t.Fatalf("expected zero upstream dials for invalidated item1 after swap")
	}
}

func TestLanCastRelayAntiSsrfRedirectsAndHlsAllowlistVerification(t *testing.T) {
	var upstreamURL string
	upstream := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		switch r.URL.Path {
		case "/Videos/item1/redirect-cross-origin":
			w.Header().Set("Location", "https://evil.example.com/steal.mp4")
			w.WriteHeader(http.StatusFound)
		case "/Videos/item1/redirect-protocol-relative":
			w.Header().Set("Location", "//evil.example.com/steal.mp4")
			w.WriteHeader(http.StatusFound)
		case "/Videos/item1/redirect-outside-allowlist":
			w.Header().Set("Location", upstreamURL+"/Users/me")
			w.WriteHeader(http.StatusFound)
		case "/Videos/item1/redirect-allowed":
			w.Header().Set("Location", upstreamURL+"/Videos/item1/variant.m3u8?x=1")
			w.WriteHeader(http.StatusFound)
		case "/Videos/item1/evil-cross-origin.m3u8":
			w.Header().Set("Content-Type", "application/vnd.apple.mpegurl")
			_, _ = w.Write([]byte("#EXTM3U\nhttps://evil.example.com/seg0.ts\n"))
		case "/Videos/item1/evil-outside-allowlist.m3u8":
			w.Header().Set("Content-Type", "application/vnd.apple.mpegurl")
			_, _ = w.Write([]byte("#EXTM3U\n/Users/secret\n"))
		case "/Videos/item1/evil-other-item.m3u8":
			w.Header().Set("Content-Type", "application/vnd.apple.mpegurl")
			_, _ = w.Write([]byte("#EXTM3U\n/Videos/item2/seg0.ts\n"))
		default:
			w.WriteHeader(http.StatusNotFound)
		}
	}))
	defer upstream.Close()
	upstreamURL = upstream.URL

	relay := newTestLanCastRelay(
		t,
		upstream.URL,
		"192.168.1.88",
		[]string{
			"/Videos/item1/redirect-cross-origin",
			"/Videos/item1/redirect-protocol-relative",
			"/Videos/item1/redirect-outside-allowlist",
			"/Videos/item1/redirect-allowed",
			"/Videos/item1/evil-cross-origin.m3u8",
			"/Videos/item1/evil-outside-allowlist.m3u8",
			"/Videos/item1/evil-other-item.m3u8",
		},
		[]string{"/Videos/item1/"},
	)

	capPrefix := "/c/" + testCastRelayToken
	receiverAddr := "192.168.1.88:52002"

	for _, blocked := range []string{
		"/Videos/item1/redirect-cross-origin",
		"/Videos/item1/redirect-protocol-relative",
		"/Videos/item1/redirect-outside-allowlist",
		"/Videos/item1/evil-cross-origin.m3u8",
		"/Videos/item1/evil-outside-allowlist.m3u8",
		"/Videos/item1/evil-other-item.m3u8",
	} {
		rec := executeCastRelayRequest(relay, http.MethodGet, capPrefix+blocked, receiverAddr, nil)
		if rec.Code != http.StatusForbidden {
			t.Fatalf("expected 403 Forbidden for anti-SSRF case %s, got %d", blocked, rec.Code)
		}
	}

	allowedRedirect := executeCastRelayRequest(relay, http.MethodGet, capPrefix+"/Videos/item1/redirect-allowed", receiverAddr, nil)
	if allowedRedirect.Code != http.StatusFound {
		t.Fatalf("expected 302 Found for same-origin allowlisted redirect, got %d", allowedRedirect.Code)
	}
	expectedLoc := capPrefix + "/Videos/item1/variant.m3u8?x=1"
	if got := allowedRedirect.Header().Get("Location"); got != expectedLoc {
		t.Fatalf("expected rewritten Location %q, got %q", expectedLoc, got)
	}
}

func TestRedactCapabilityTokensRedactsCastRelayTokens(t *testing.T) {
	loopbackToken := strings.Repeat("1a", 32)
	castToken := strings.Repeat("9f", 32)
	rawLog := "bridge=http://127.0.0.1:50001/t/" + loopbackToken + "/jellyfin/System/Info relay=http://192.168.1.42:54321/c/" + castToken + "/Videos/item1/stream.mp4 base=http://192.168.1.42:54321/c/" + castToken

	redacted := redactCapabilityTokens(rawLog)
	if strings.Contains(redacted, loopbackToken) {
		t.Fatalf("loopback token leaked in redacted output: %q", redacted)
	}
	if strings.Contains(redacted, castToken) {
		t.Fatalf("cast relay token leaked in redacted output: %q", redacted)
	}
	if !strings.Contains(redacted, "/t/<redacted>/") {
		t.Fatalf("expected /t/<redacted>/ marker in %q", redacted)
	}
	if !strings.Contains(redacted, "/c/<redacted-cast-token>/Videos/item1/stream.mp4") {
		t.Fatalf("expected /c/<redacted-cast-token>/ marker in %q", redacted)
	}
	if !strings.HasSuffix(redacted, "/c/<redacted-cast-token>") {
		t.Fatalf("expected trailing /c/<redacted-cast-token> redaction in %q", redacted)
	}
}

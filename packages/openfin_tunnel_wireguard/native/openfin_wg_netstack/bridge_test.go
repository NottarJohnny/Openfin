package main

import (
	"bytes"
	"context"
	"errors"
	"io"
	"net"
	"net/http"
	"net/http/httptest"
	"net/netip"
	"strings"
	"testing"
	"time"
)

func newTestUpstreamHTTPClient() *http.Client {
	return &http.Client{
		// WHY: Mirror production `newNetstackHTTPClient` (`DisableCompression: true`)
		// so Go's Transport does not auto-inject `Accept-Encoding: gzip` when
		// `bridge.go` / `cast_relay.go` intentionally omit it for `.m3u8` rewrites.
		Transport: &http.Transport{
			DisableCompression: true,
		},
		CheckRedirect: func(_ *http.Request, _ []*http.Request) error {
			return http.ErrUseLastResponse
		},
	}
}

func TestLoopbackBridgeRejectsInvalidTokenUnregisteredSlotAndProtocolRelativePath(t *testing.T) {
	upstream := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(http.StatusOK)
		_, _ = w.Write([]byte("upstream-ok"))
	}))
	defer upstream.Close()

	bridge, err := startLoopbackCapabilityBridge(newTestUpstreamHTTPClient(), map[string]string{
		"jellyfin": upstream.URL,
	})
	if err != nil {
		t.Fatalf("failed to start bridge: %v", err)
	}
	defer bridge.Close()

	client := newTestUpstreamHTTPClient()
	baseURL := bridge.BaseURL()
	hostPrefix := strings.Split(baseURL, "/t/")[0]

	cases := []struct {
		name string
		url  string
	}{
		{name: "missing_token_prefix", url: hostPrefix + "/jellyfin/System/Info/Public"},
		{name: "wrong_token", url: hostPrefix + "/t/" + strings.Repeat("a", 64) + "/jellyfin/System/Info/Public"},
		{name: "unregistered_slot", url: baseURL + "/seerr/api/v1/status"},
		{name: "unknown_slot", url: baseURL + "/admin/secret"},
		{name: "protocol_relative_path", url: baseURL + "/jellyfin//evil.example.com/secret"},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			resp, reqErr := client.Get(tc.url)
			if reqErr != nil {
				t.Fatalf("request failed: %v", reqErr)
			}
			defer resp.Body.Close()
			if resp.StatusCode != http.StatusForbidden {
				t.Fatalf("expected 403 Forbidden for %s, got %d", tc.name, resp.StatusCode)
			}
		})
	}
}

func TestLoopbackBridgeRedirectPolicyAndLocationRewriting(t *testing.T) {
	var upstreamURL string
	upstream := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		switch r.URL.Path {
		case "/redirect-cross-origin":
			w.Header().Set("Location", "https://evil.example.com/steal")
			w.WriteHeader(http.StatusFound)
		case "/redirect-protocol-relative":
			w.Header().Set("Location", "//evil.example.com/steal")
			w.WriteHeader(http.StatusFound)
		case "/redirect-same-origin-abs":
			w.Header().Set("Location", upstreamURL+"/web/index.html?x=1")
			w.WriteHeader(http.StatusFound)
		case "/redirect-root-relative":
			w.Header().Set("Location", "/web/dashboard")
			w.WriteHeader(http.StatusTemporaryRedirect)
		default:
			w.WriteHeader(http.StatusOK)
		}
	}))
	defer upstream.Close()
	upstreamURL = upstream.URL

	bridge, err := startLoopbackCapabilityBridge(newTestUpstreamHTTPClient(), map[string]string{
		"jellyfin": upstream.URL,
	})
	if err != nil {
		t.Fatalf("failed to start bridge: %v", err)
	}
	defer bridge.Close()

	client := newTestUpstreamHTTPClient()
	capPrefix := "/t/" + bridge.sessionToken + "/jellyfin"

	respCross, err := client.Get(bridge.BaseURL() + "/jellyfin/redirect-cross-origin")
	if err != nil {
		t.Fatalf("cross-origin redirect test error: %v", err)
	}
	_ = respCross.Body.Close()
	if respCross.StatusCode != http.StatusForbidden {
		t.Fatalf("expected 403 for cross-origin redirect, got %d", respCross.StatusCode)
	}

	respProto, err := client.Get(bridge.BaseURL() + "/jellyfin/redirect-protocol-relative")
	if err != nil {
		t.Fatalf("protocol-relative redirect test error: %v", err)
	}
	_ = respProto.Body.Close()
	if respProto.StatusCode != http.StatusForbidden {
		t.Fatalf("expected 403 for protocol-relative redirect, got %d", respProto.StatusCode)
	}

	respSameAbs, err := client.Get(bridge.BaseURL() + "/jellyfin/redirect-same-origin-abs")
	if err != nil {
		t.Fatalf("same-origin abs redirect test error: %v", err)
	}
	_ = respSameAbs.Body.Close()
	if respSameAbs.StatusCode != http.StatusFound {
		t.Fatalf("expected 302, got %d", respSameAbs.StatusCode)
	}
	if got := respSameAbs.Header.Get("Location"); got != capPrefix+"/web/index.html?x=1" {
		t.Fatalf("unexpected rewritten Location: %q", got)
	}

	respRootRel, err := client.Get(bridge.BaseURL() + "/jellyfin/redirect-root-relative")
	if err != nil {
		t.Fatalf("root-relative redirect test error: %v", err)
	}
	_ = respRootRel.Body.Close()
	if respRootRel.StatusCode != http.StatusTemporaryRedirect {
		t.Fatalf("expected 307, got %d", respRootRel.StatusCode)
	}
	if got := respRootRel.Header.Get("Location"); got != capPrefix+"/web/dashboard" {
		t.Fatalf("unexpected rewritten root-relative Location: %q", got)
	}
}

func TestLoopbackBridgeHlsPlaylistRewritingAndAntiSSRF(t *testing.T) {
	var upstreamURL string
	var seenAcceptEncoding string
	upstream := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		seenAcceptEncoding = r.Header.Get("Accept-Encoding")
		w.Header().Set("Content-Type", "application/vnd.apple.mpegurl")
		switch r.URL.Path {
		case "/Videos/item1/master.m3u8":
			playlist := strings.Join([]string{
				"#EXTM3U",
				`#EXT-X-KEY:METHOD=AES-128,URI="/Videos/item1/key.bin"`,
				`#EXT-X-MAP:URI="` + upstreamURL + `/Videos/item1/init.mp4?token=abc"`,
				"relative/seg0.ts",
				"/Videos/item1/seg1.ts?api_key=123",
				upstreamURL + "/Videos/item1/seg2.ts?api_key=123",
			}, "\n")
			_, _ = w.Write([]byte(playlist))
		case "/Videos/item1/evil.m3u8":
			playlist := "#EXTM3U\nhttps://evil.example.com/seg0.ts\n"
			_, _ = w.Write([]byte(playlist))
		case "/Videos/item1/evil-tag.m3u8":
			playlist := "#EXTM3U\n#EXT-X-KEY:METHOD=AES-128,URI=\"//evil.example.com/key.bin\"\nseg0.ts\n"
			_, _ = w.Write([]byte(playlist))
		}
	}))
	defer upstream.Close()
	upstreamURL = upstream.URL

	bridge, err := startLoopbackCapabilityBridge(newTestUpstreamHTTPClient(), map[string]string{
		"jellyfin": upstream.URL,
	})
	if err != nil {
		t.Fatalf("failed to start bridge: %v", err)
	}
	defer bridge.Close()

	client := newTestUpstreamHTTPClient()
	req, _ := http.NewRequest(http.MethodGet, bridge.BaseURL()+"/jellyfin/Videos/item1/master.m3u8", nil)
	req.Header.Set("Accept-Encoding", "gzip, deflate")
	resp, err := client.Do(req)
	if err != nil {
		t.Fatalf("HLS request failed: %v", err)
	}
	bodyBytes, _ := io.ReadAll(resp.Body)
	_ = resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		t.Fatalf("expected 200 for valid HLS, got %d", resp.StatusCode)
	}
	if seenAcceptEncoding != "" {
		t.Fatalf("expected Accept-Encoding omitted for .m3u8, got %q", seenAcceptEncoding)
	}

	capPrefix := "/t/" + bridge.sessionToken + "/jellyfin"
	rewritten := string(bodyBytes)
	expectedLines := []string{
		`#EXT-X-KEY:METHOD=AES-128,URI="` + capPrefix + `/Videos/item1/key.bin"`,
		`#EXT-X-MAP:URI="` + capPrefix + `/Videos/item1/init.mp4?token=abc"`,
		"relative/seg0.ts",
		capPrefix + "/Videos/item1/seg1.ts?api_key=123",
		capPrefix + "/Videos/item1/seg2.ts?api_key=123",
	}
	for _, expected := range expectedLines {
		if !strings.Contains(rewritten, expected) {
			t.Fatalf("expected rewritten HLS to contain %q, got:\n%s", expected, rewritten)
		}
	}

	for _, badPath := range []string{"/Videos/item1/evil.m3u8", "/Videos/item1/evil-tag.m3u8"} {
		badResp, badErr := client.Get(bridge.BaseURL() + "/jellyfin" + badPath)
		if badErr != nil {
			t.Fatalf("bad HLS request failed: %v", badErr)
		}
		_ = badResp.Body.Close()
		if badResp.StatusCode != http.StatusForbidden {
			t.Fatalf("expected 403 for cross-origin HLS %s, got %d", badPath, badResp.StatusCode)
		}
	}
}

func TestLoopbackBridgeRange206StreamingAndAtomicOriginUpdate(t *testing.T) {
	payload := bytes.Repeat([]byte("0123456789abcdef"), 16*1024) // 256 KiB
	jellyfinServer := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		http.ServeContent(w, r, "video.mp4", time.Unix(1700000000, 0), bytes.NewReader(payload))
	}))
	defer jellyfinServer.Close()

	seerrServer := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		_, _ = w.Write([]byte(`{"version":"2.0.0"}`))
	}))
	defer seerrServer.Close()

	bridge, err := startLoopbackCapabilityBridge(newTestUpstreamHTTPClient(), map[string]string{
		"jellyfin": jellyfinServer.URL,
	})
	if err != nil {
		t.Fatalf("failed to start bridge: %v", err)
	}
	defer bridge.Close()

	client := newTestUpstreamHTTPClient()
	rangeReq, _ := http.NewRequest(http.MethodGet, bridge.BaseURL()+"/jellyfin/Videos/1/stream.mp4", nil)
	rangeReq.Header.Set("Range", "bytes=1024-2047")
	rangeResp, err := client.Do(rangeReq)
	if err != nil {
		t.Fatalf("Range request failed: %v", err)
	}
	rangeBody, _ := io.ReadAll(rangeResp.Body)
	_ = rangeResp.Body.Close()

	if rangeResp.StatusCode != http.StatusPartialContent {
		t.Fatalf("expected 206 Partial Content, got %d", rangeResp.StatusCode)
	}
	if len(rangeBody) != 1024 || !bytes.Equal(rangeBody, payload[1024:2048]) {
		t.Fatalf("unexpected Range response length=%d", len(rangeBody))
	}
	if contentRange := rangeResp.Header.Get("Content-Range"); !strings.HasPrefix(contentRange, "bytes 1024-2047/") {
		t.Fatalf("unexpected Content-Range header: %q", contentRange)
	}

	// Seerr slot initially blocked, then atomically enabled via UpdateAllowedOrigins.
	beforeResp, err := client.Get(bridge.BaseURL() + "/seerr/api/v1/status")
	if err != nil {
		t.Fatalf("pre-update seerr request error: %v", err)
	}
	_ = beforeResp.Body.Close()
	if beforeResp.StatusCode != http.StatusForbidden {
		t.Fatalf("expected 403 before adding seerr origin, got %d", beforeResp.StatusCode)
	}

	bridge.UpdateAllowedOrigins(map[string]string{
		"jellyfin": jellyfinServer.URL,
		"seerr":    seerrServer.URL,
	})

	afterResp, err := client.Get(bridge.BaseURL() + "/seerr/api/v1/status")
	if err != nil {
		t.Fatalf("post-update seerr request error: %v", err)
	}
	afterBody, _ := io.ReadAll(afterResp.Body)
	_ = afterResp.Body.Close()
	if afterResp.StatusCode != http.StatusOK || string(afterBody) != `{"version":"2.0.0"}` {
		t.Fatalf("unexpected post-update seerr response: status=%d body=%q", afterResp.StatusCode, string(afterBody))
	}
}

func TestLoopbackBridgePropagatesClientCancellation(t *testing.T) {
	upstreamCanceled := make(chan struct{}, 1)
	upstream := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		select {
		case <-r.Context().Done():
			upstreamCanceled <- struct{}{}
		case <-time.After(5 * time.Second):
		}
	}))
	defer upstream.Close()

	bridge, err := startLoopbackCapabilityBridge(newTestUpstreamHTTPClient(), map[string]string{
		"jellyfin": upstream.URL,
	})
	if err != nil {
		t.Fatalf("failed to start bridge: %v", err)
	}
	defer bridge.Close()

	reqCtx, cancel := context.WithCancel(context.Background())
	req, _ := http.NewRequestWithContext(reqCtx, http.MethodGet, bridge.BaseURL()+"/jellyfin/slow", nil)

	go func() {
		time.Sleep(100 * time.Millisecond)
		cancel()
	}()

	_, _ = newTestUpstreamHTTPClient().Do(req)

	select {
	case <-upstreamCanceled:
	case <-time.After(2 * time.Second):
		t.Fatalf("expected upstream request context to cancel when loopback client disconnected")
	}
}

func TestFamilyAwareDNSAndResolvedIPFiltering(t *testing.T) {
	localV4Only := []netip.Addr{netip.MustParseAddr("10.8.0.2")}
	localV6Only := []netip.Addr{netip.MustParseAddr("fd42::2")}
	localDual := []netip.Addr{netip.MustParseAddr("10.8.0.2"), netip.MustParseAddr("fd42::2")}

	dnsMixed := []netip.Addr{
		netip.MustParseAddr("fd42::1"),
		netip.MustParseAddr("10.8.0.1"),
		netip.MustParseAddr("10.8.0.53"),
	}

	gotV4DNS := filterCompatibleDNSServers(dnsMixed, localV4Only)
	if len(gotV4DNS) != 2 || gotV4DNS[0] != netip.MustParseAddr("10.8.0.1") || gotV4DNS[1] != netip.MustParseAddr("10.8.0.53") {
		t.Fatalf("unexpected IPv4-filtered DNS list: %v", gotV4DNS)
	}

	gotV6DNS := filterCompatibleDNSServers(dnsMixed, localV6Only)
	if len(gotV6DNS) != 1 || gotV6DNS[0] != netip.MustParseAddr("fd42::1") {
		t.Fatalf("unexpected IPv6-filtered DNS list: %v", gotV6DNS)
	}

	resolvedMixed := []net.IPAddr{
		{IP: net.ParseIP("fd42::10")},
		{IP: net.ParseIP("192.168.1.50")},
		{IP: net.ParseIP("192.168.1.50")},
	}
	gotDualIPs := filterAndOrderResolvedIPs(resolvedMixed, localDual)
	if len(gotDualIPs) != 2 || !gotDualIPs[0].Is4() || !gotDualIPs[1].Is6() {
		t.Fatalf("expected IPv4-first deduplicated list on dual-stack, got %v", gotDualIPs)
	}

	gotV4IPs := filterAndOrderResolvedIPs(resolvedMixed, localV4Only)
	if len(gotV4IPs) != 1 || gotV4IPs[0] != netip.MustParseAddr("192.168.1.50") {
		t.Fatalf("expected only IPv4 answer on IPv4-only tunnel, got %v", gotV4IPs)
	}
}

func TestClassifyBridgeErrorAndTokenRedaction(t *testing.T) {
	if got := classifyBridgeError(errors.New("lookup media.lan: no such host")); got != "OPENFIN_WIREGUARD_TUNNEL_DNS_RESOLUTION_FAILED" {
		t.Fatalf("unexpected DNS error code: %s", got)
	}
	if got := classifyBridgeError(errors.New("x509: certificate signed by unknown authority")); got != "OPENFIN_WIREGUARD_TLS_ERROR" {
		t.Fatalf("unexpected TLS error code: %s", got)
	}
	if got := classifyBridgeError(context.DeadlineExceeded); got != "OPENFIN_WIREGUARD_TIMEOUT" {
		t.Fatalf("unexpected timeout error code: %s", got)
	}

	secretToken := strings.Repeat("9a", 32)
	redacted := redactCapabilityTokens("GET http://127.0.0.1:54321/t/" + secretToken + "/jellyfin/System/Info")
	if strings.Contains(redacted, secretToken) || !strings.Contains(redacted, "/t/<redacted>/") {
		t.Fatalf("capability token was not redacted: %q", redacted)
	}
}

// Package main compiles Openfin's embedded userspace WireGuard + gVisor netstack
// C-ABI shared/static library (`openfin_wg_netstack`).
//
// Per ADR-0013 and Issue #54, all WireGuard packet framing, DNS resolution,
// TCP/TLS media sockets, and the hardened `127.0.0.1` loopback capability bridge
// run strictly inside application userspace over a standard outbound UDP socket
// — requiring zero Android VpnService prompts, zero Apple
// NEPacketTunnelProvider entitlements, and zero Windows Wintun kernel drivers.
package main

/*
#include <stdint.h>
#include <stdlib.h>
*/
import "C"

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net"
	"net/http"
	"net/netip"
	"strconv"
	"strings"
	"sync"
	"sync/atomic"
	"time"
	"unsafe"

	"golang.zx2c4.com/wireguard/conn"
	"golang.zx2c4.com/wireguard/device"
	"golang.zx2c4.com/wireguard/tun/netstack"
)

type activeTunnelRuntime struct {
	wgDevice        *device.Device
	tunnelNet       *netstack.Net
	httpClient      *http.Client
	localAddresses  []netip.Addr
	dnsServers      []netip.Addr
	allowedPrefixes []netip.Prefix
	bridge          *loopbackCapabilityBridge
	castRelay       *lanCastRelay
	castRelayMutex  sync.Mutex
	stopped         bool
}

type openStreamEntry struct {
	body io.ReadCloser
}

var (
	runtimeMutex  sync.RWMutex
	activeRuntime *activeTunnelRuntime

	streamsMutex  sync.Mutex
	nextStreamID  int64
	activeStreams = make(map[int64]*openStreamEntry)
)

type statsResponsePayload struct {
	Ok                    bool   `json:"ok"`
	LastHandshakeSec      int64  `json:"lastHandshakeSec"`
	RxBytes               int64  `json:"rxBytes"`
	TxBytes               int64  `json:"txBytes"`
	LoopbackBridgeBaseURL string `json:"loopbackBridgeBaseUrl,omitempty"`
	ErrorCode             string `json:"errorCode,omitempty"`
	Message               string `json:"message,omitempty"`
}

type simpleActionResponsePayload struct {
	Ok        bool   `json:"ok"`
	ErrorCode string `json:"errorCode,omitempty"`
	Message   string `json:"message,omitempty"`
}

type httpOpenRequestPayload struct {
	Method  string              `json:"method"`
	URL     string              `json:"url"`
	Headers map[string][]string `json:"headers"`
}

type httpOpenResponsePayload struct {
	Ok         bool                `json:"ok"`
	Handle     int64               `json:"handle"`
	StatusCode int                 `json:"statusCode"`
	Headers    map[string][]string `json:"headers"`
	ErrorCode  string              `json:"errorCode,omitempty"`
	Message    string              `json:"message,omitempty"`
}

func encodeJSONCString(payload any) *C.char {
	encoded, err := json.Marshal(payload)
	if err != nil {
		return C.CString(`{"ok":false,"errorCode":"OPENFIN_UNEXPECTED_ERROR","message":"JSON marshal failure"}`)
	}
	return C.CString(string(encoded))
}

func startRuntimeInternal(
	uapiConfig string,
	addressesCsv string,
	dnsCsv string,
	mtu int,
	handshakeTimeoutMs int,
	withNativeBridge bool,
	initialOrigins map[string]string,
) statsResponsePayload {
	localAddresses, err := parseTunnelPrefixes(addressesCsv)
	if err != nil {
		return statsResponsePayload{
			Ok:        false,
			ErrorCode: "OPENFIN_WIREGUARD_INVALID_ADDRESS_CIDR",
			Message:   err.Error(),
		}
	}

	dnsAddrs, err := parseDNSAddrs(dnsCsv)
	if err != nil {
		return statsResponsePayload{
			Ok:        false,
			ErrorCode: "OPENFIN_WIREGUARD_INVALID_DNS_ADDRESS",
			Message:   err.Error(),
		}
	}

	// Tear down any previous userspace tunnel instance and bridge before
	// starting a new one.
	stopActiveRuntime()

	tunDevice, tunnelNet, err := netstack.CreateNetTUN(localAddresses, dnsAddrs, mtu)
	if err != nil {
		return statsResponsePayload{
			Ok:        false,
			ErrorCode: "OPENFIN_WIREGUARD_TUNNEL_CONNECTION_FAILED",
			Message:   fmt.Sprintf("failed to initialize userspace netstack TUN: %v", err),
		}
	}

	// Silent logger ensures PrivateKey / PresharedKey / UAPI material never
	// prints to stdout or platform logcat.
	wgDevice := device.NewDevice(tunDevice, conn.NewDefaultBind(), device.NewLogger(device.LogLevelSilent, ""))

	// WHY: Keys and peer configuration are applied strictly in memory via UAPI
	// IpcSet so zero plaintext .conf files ever touch the filesystem.
	if err := wgDevice.IpcSet(uapiConfig); err != nil {
		wgDevice.Close()
		return statsResponsePayload{
			Ok:        false,
			ErrorCode: "OPENFIN_WIREGUARD_INVALID_CONFIG_FORMAT",
			Message:   "failed to apply in-memory WireGuard UAPI configuration",
		}
	}

	if err := wgDevice.Up(); err != nil {
		wgDevice.Close()
		return statsResponsePayload{
			Ok:        false,
			ErrorCode: "OPENFIN_WIREGUARD_TUNNEL_CONNECTION_FAILED",
			Message:   fmt.Sprintf("failed to bring WireGuard device up: %v", err),
		}
	}

	httpClient := buildNetstackHTTPClient(tunnelNet, localAddresses, dnsAddrs)
	allowedPrefixes := parseUapiAllowedPrefixes(uapiConfig)

	// WHY: WireGuard initiates its Noise_IKpsk2 handshake lazily upon outbound
	// packet egress (or PersistentKeepalive). We trigger a lightweight tunnel
	// probe targeting an address inside `peer.AllowedIPs` and poll IpcGet()
	// until `last_handshake_time_sec > 0` within the caller's bounded timeout so
	// wrong keys, blocked UDP ports, or offline peers never report false-positive
	// `Connected` status.
	timeoutDuration := time.Duration(handshakeTimeoutMs) * time.Millisecond
	if timeoutDuration <= 0 {
		timeoutDuration = 12 * time.Second
	}
	stats, verified := awaitVerifiedHandshake(
		wgDevice,
		tunnelNet,
		dnsAddrs,
		localAddresses,
		allowedPrefixes,
		timeoutDuration,
	)
	if !verified {
		wgDevice.Close()
		return statsResponsePayload{
			Ok:        false,
			ErrorCode: "OPENFIN_WIREGUARD_HANDSHAKE_TIMEOUT",
			Message:   "WireGuard Noise_IKpsk2 peer handshake did not complete before timeout",
		}
	}

	var bridge *loopbackCapabilityBridge
	if withNativeBridge {
		var bridgeErr error
		bridge, bridgeErr = startLoopbackCapabilityBridge(httpClient, initialOrigins)
		if bridgeErr != nil {
			wgDevice.Close()
			return statsResponsePayload{
				Ok:        false,
				ErrorCode: "OPENFIN_WIREGUARD_TUNNEL_CONNECTION_FAILED",
				Message:   bridgeErr.Error(),
			}
		}
		stats.LoopbackBridgeBaseURL = bridge.BaseURL()
	}

	runtimeMutex.Lock()
	activeRuntime = &activeTunnelRuntime{
		wgDevice:        wgDevice,
		tunnelNet:       tunnelNet,
		httpClient:      httpClient,
		localAddresses:  localAddresses,
		dnsServers:      dnsAddrs,
		allowedPrefixes: allowedPrefixes,
		bridge:          bridge,
	}
	runtimeMutex.Unlock()

	stats.Ok = true
	return stats
}

//export openfin_wg_start
func openfin_wg_start(
	uapiConfigCStr *C.char,
	addressesCsvCStr *C.char,
	dnsCsvCStr *C.char,
	mtu C.int,
	handshakeTimeoutMs C.int,
) *C.char {
	result := startRuntimeInternal(
		C.GoString(uapiConfigCStr),
		C.GoString(addressesCsvCStr),
		C.GoString(dnsCsvCStr),
		int(mtu),
		int(handshakeTimeoutMs),
		false,
		nil,
	)
	return encodeJSONCString(result)
}

//export openfin_wg_start_with_bridge
func openfin_wg_start_with_bridge(
	uapiConfigCStr *C.char,
	addressesCsvCStr *C.char,
	dnsCsvCStr *C.char,
	mtu C.int,
	handshakeTimeoutMs C.int,
	originsJsonCStr *C.char,
) *C.char {
	originsMap := make(map[string]string)
	if originsJsonCStr != nil {
		rawOrigins := strings.TrimSpace(C.GoString(originsJsonCStr))
		if rawOrigins != "" {
			if err := json.Unmarshal([]byte(rawOrigins), &originsMap); err != nil {
				return encodeJSONCString(statsResponsePayload{
					Ok:        false,
					ErrorCode: "OPENFIN_UNEXPECTED_ERROR",
					Message:   "invalid allowed origins JSON payload",
				})
			}
		}
	}

	result := startRuntimeInternal(
		C.GoString(uapiConfigCStr),
		C.GoString(addressesCsvCStr),
		C.GoString(dnsCsvCStr),
		int(mtu),
		int(handshakeTimeoutMs),
		true,
		originsMap,
	)
	return encodeJSONCString(result)
}

//export openfin_wg_update_origins
func openfin_wg_update_origins(originsJsonCStr *C.char) *C.char {
	runtimeMutex.RLock()
	rt := activeRuntime
	runtimeMutex.RUnlock()

	if rt == nil || rt.bridge == nil {
		return encodeJSONCString(simpleActionResponsePayload{
			Ok:        false,
			ErrorCode: "OPENFIN_WIREGUARD_NOT_CONNECTED",
			Message:   "WireGuard native loopback capability bridge is not running",
		})
	}

	originsMap := make(map[string]string)
	if originsJsonCStr != nil {
		rawOrigins := strings.TrimSpace(C.GoString(originsJsonCStr))
		if rawOrigins != "" {
			if err := json.Unmarshal([]byte(rawOrigins), &originsMap); err != nil {
				return encodeJSONCString(simpleActionResponsePayload{
					Ok:        false,
					ErrorCode: "OPENFIN_UNEXPECTED_ERROR",
					Message:   "invalid allowed origins JSON payload",
				})
			}
		}
	}

	rt.bridge.UpdateAllowedOrigins(originsMap)
	return encodeJSONCString(simpleActionResponsePayload{Ok: true})
}

//export openfin_wg_start_cast_relay
func openfin_wg_start_cast_relay(configJsonCStr *C.char) *C.char {
	runtimeMutex.RLock()
	rt := activeRuntime
	runtimeMutex.RUnlock()

	if rt == nil || rt.httpClient == nil {
		return encodeJSONCString(castRelayStartResponsePayload{
			Ok:        false,
			ErrorCode: "OPENFIN_WIREGUARD_NOT_CONNECTED",
			Message:   "WireGuard tunnel is not connected",
		})
	}

	if configJsonCStr == nil {
		return encodeJSONCString(castRelayStartResponsePayload{
			Ok:        false,
			ErrorCode: "OPENFIN_PLAYER_CAST_VPN_RELAY_START_FAILED",
			Message:   "missing LAN Cast relay JSON configuration",
		})
	}

	var cfg castRelayStartConfig
	if err := json.Unmarshal([]byte(C.GoString(configJsonCStr)), &cfg); err != nil {
		return encodeJSONCString(castRelayStartResponsePayload{
			Ok:        false,
			ErrorCode: "OPENFIN_PLAYER_CAST_VPN_RELAY_START_FAILED",
			Message:   "invalid LAN Cast relay JSON configuration",
		})
	}

	rt.castRelayMutex.Lock()
	defer rt.castRelayMutex.Unlock()

	// WHY: Guard against concurrent `stopActiveRuntime()` tearing down the
	// WireGuard runtime after `activeRuntime` was read under `runtimeMutex`.
	if rt.stopped {
		return encodeJSONCString(castRelayStartResponsePayload{
			Ok:        false,
			ErrorCode: "OPENFIN_WIREGUARD_NOT_CONNECTED",
			Message:   "WireGuard tunnel is not connected",
		})
	}

	// Tear down any previous LAN Cast relay instance before binding a fresh one.
	if rt.castRelay != nil {
		rt.castRelay.Close()
		rt.castRelay = nil
	}

	relay, errCode, err := startLanCastRelay(rt.httpClient, cfg)
	if err != nil {
		return encodeJSONCString(castRelayStartResponsePayload{
			Ok:        false,
			ErrorCode: errCode,
			Message:   redactCapabilityTokens(err.Error()),
		})
	}
	rt.castRelay = relay

	return encodeJSONCString(castRelayStartResponsePayload{
		Ok:           true,
		RelayBaseURL: relay.baseURL,
		BindIpv4:     relay.bindIpv4,
		Port:         relay.port,
	})
}

//export openfin_wg_update_cast_relay_allowlist
func openfin_wg_update_cast_relay_allowlist(allowlistJsonCStr *C.char) *C.char {
	runtimeMutex.RLock()
	rt := activeRuntime
	runtimeMutex.RUnlock()

	if rt == nil {
		return encodeJSONCString(simpleActionResponsePayload{
			Ok:        false,
			ErrorCode: "OPENFIN_WIREGUARD_NOT_CONNECTED",
			Message:   "WireGuard tunnel is not connected",
		})
	}

	if allowlistJsonCStr == nil {
		return encodeJSONCString(simpleActionResponsePayload{
			Ok:        false,
			ErrorCode: "OPENFIN_PLAYER_CAST_VPN_RELAY_START_FAILED",
			Message:   "missing LAN Cast relay allowlist JSON payload",
		})
	}

	var cfg castRelayAllowlistConfig
	if err := json.Unmarshal([]byte(C.GoString(allowlistJsonCStr)), &cfg); err != nil {
		return encodeJSONCString(simpleActionResponsePayload{
			Ok:        false,
			ErrorCode: "OPENFIN_PLAYER_CAST_VPN_RELAY_START_FAILED",
			Message:   "invalid LAN Cast relay allowlist JSON payload",
		})
	}

	rt.castRelayMutex.Lock()
	relay := rt.castRelay
	rt.castRelayMutex.Unlock()

	if relay == nil {
		return encodeJSONCString(simpleActionResponsePayload{
			Ok:        false,
			ErrorCode: "OPENFIN_PLAYER_CAST_VPN_RELAY_START_FAILED",
			Message:   "LAN Cast relay is not active",
		})
	}

	if err := relay.UpdateAllowlist(cfg.ExactPaths, cfg.HlsDirectoryPrefixes); err != nil {
		return encodeJSONCString(simpleActionResponsePayload{
			Ok:        false,
			ErrorCode: "OPENFIN_PLAYER_CAST_VPN_RELAY_START_FAILED",
			Message:   redactCapabilityTokens(err.Error()),
		})
	}

	return encodeJSONCString(simpleActionResponsePayload{Ok: true})
}

//export openfin_wg_stop_cast_relay
func openfin_wg_stop_cast_relay() *C.char {
	runtimeMutex.RLock()
	rt := activeRuntime
	runtimeMutex.RUnlock()

	if rt != nil {
		rt.castRelayMutex.Lock()
		if rt.castRelay != nil {
			rt.castRelay.Close()
			rt.castRelay = nil
		}
		rt.castRelayMutex.Unlock()
	}

	return encodeJSONCString(simpleActionResponsePayload{Ok: true})
}

//export openfin_wg_network_changed
func openfin_wg_network_changed(probeTimeoutMs C.int) *C.char {
	runtimeMutex.RLock()
	rt := activeRuntime
	runtimeMutex.RUnlock()

	if rt == nil || rt.wgDevice == nil {
		return encodeJSONCString(statsResponsePayload{
			Ok:        false,
			ErrorCode: "OPENFIN_WIREGUARD_NOT_CONNECTED",
			Message:   "WireGuard userspace engine is not running",
		})
	}

	previousStats, _ := readUapiStats(rt.wgDevice)

	// Rebind underlying UDP sockets non-destructively so the active loopback
	// port, 256-bit capability token, and in-flight streams survive Wi-Fi <->
	// 5G/LTE handoffs whenever the peer remains reachable.
	if err := rt.wgDevice.BindUpdate(); err != nil {
		return encodeJSONCString(statsResponsePayload{
			Ok:        false,
			ErrorCode: "OPENFIN_WIREGUARD_TUNNEL_CONNECTION_FAILED",
			Message:   fmt.Sprintf("failed to rebind WireGuard UDP socket: %v", err),
		})
	}

	if rt.httpClient != nil {
		rt.httpClient.CloseIdleConnections()
	}

	probeTimeout := time.Duration(int(probeTimeoutMs)) * time.Millisecond
	if probeTimeout <= 0 {
		probeTimeout = 2500 * time.Millisecond
	}
	deadline := time.Now().Add(probeTimeout)

	triggerTunnelInitiationPacket(rt.tunnelNet, rt.dnsServers, rt.localAddresses, rt.allowedPrefixes)

	ticker := time.NewTicker(100 * time.Millisecond)
	defer ticker.Stop()

	probeCounter := 0
	for {
		stats, err := readUapiStats(rt.wgDevice)
		if err == nil &&
			stats.LastHandshakeSec > 0 &&
			(stats.LastHandshakeSec > previousStats.LastHandshakeSec || stats.RxBytes > previousStats.RxBytes) {
			stats.Ok = true
			if rt.bridge != nil {
				stats.LoopbackBridgeBaseURL = rt.bridge.BaseURL()
			}
			return encodeJSONCString(stats)
		}
		if time.Now().After(deadline) {
			return encodeJSONCString(statsResponsePayload{
				Ok:        false,
				ErrorCode: "OPENFIN_WIREGUARD_HANDSHAKE_TIMEOUT",
				Message:   "WireGuard peer did not confirm liveness after UDP socket rebind",
			})
		}
		<-ticker.C
		probeCounter++
		if probeCounter%6 == 0 {
			triggerTunnelInitiationPacket(rt.tunnelNet, rt.dnsServers, rt.localAddresses, rt.allowedPrefixes)
		}
	}
}

//export openfin_wg_stop
func openfin_wg_stop() {
	stopActiveRuntime()
}

//export openfin_wg_get_stats
func openfin_wg_get_stats() *C.char {
	runtimeMutex.RLock()
	rt := activeRuntime
	runtimeMutex.RUnlock()

	if rt == nil || rt.wgDevice == nil {
		return encodeJSONCString(statsResponsePayload{
			Ok:        false,
			ErrorCode: "OPENFIN_WIREGUARD_NOT_CONNECTED",
			Message:   "WireGuard userspace engine is not running",
		})
	}

	stats, err := readUapiStats(rt.wgDevice)
	if err != nil {
		return encodeJSONCString(statsResponsePayload{
			Ok:        false,
			ErrorCode: "OPENFIN_WIREGUARD_TUNNEL_CONNECTION_FAILED",
			Message:   err.Error(),
		})
	}
	if rt.bridge != nil {
		stats.LoopbackBridgeBaseURL = rt.bridge.BaseURL()
	}
	stats.Ok = true
	return encodeJSONCString(stats)
}

//export openfin_wg_http_open
func openfin_wg_http_open(
	requestJSONCStr *C.char,
	bodyPtr *C.uint8_t,
	bodyLen C.int,
) *C.char {
	runtimeMutex.RLock()
	rt := activeRuntime
	runtimeMutex.RUnlock()

	if rt == nil || rt.httpClient == nil {
		return encodeJSONCString(httpOpenResponsePayload{
			Ok:        false,
			ErrorCode: "OPENFIN_WIREGUARD_NOT_CONNECTED",
			Message:   "WireGuard tunnel is not active",
		})
	}

	var reqSpec httpOpenRequestPayload
	if err := json.Unmarshal([]byte(C.GoString(requestJSONCStr)), &reqSpec); err != nil {
		return encodeJSONCString(httpOpenResponsePayload{
			Ok:        false,
			ErrorCode: "OPENFIN_UNEXPECTED_ERROR",
			Message:   "invalid proxy request descriptor",
		})
	}

	var bodyReader io.Reader
	if bodyPtr != nil && int(bodyLen) > 0 {
		rawBytes := C.GoBytes(unsafe.Pointer(bodyPtr), bodyLen)
		bodyReader = bytes.NewReader(rawBytes)
	}

	httpReq, err := http.NewRequest(reqSpec.Method, reqSpec.URL, bodyReader)
	if err != nil {
		return encodeJSONCString(httpOpenResponsePayload{
			Ok:        false,
			ErrorCode: "OPENFIN_WIREGUARD_TUNNEL_CONNECTION_FAILED",
			Message:   err.Error(),
		})
	}

	for headerName, values := range reqSpec.Headers {
		for _, value := range values {
			httpReq.Header.Add(headerName, value)
		}
	}

	resp, err := rt.httpClient.Do(httpReq)
	if err != nil {
		return encodeJSONCString(httpOpenResponsePayload{
			Ok:        false,
			ErrorCode: classifyBridgeError(err),
			Message:   redactCapabilityTokens(err.Error()),
		})
	}

	handle := atomic.AddInt64(&nextStreamID, 1)
	streamsMutex.Lock()
	activeStreams[handle] = &openStreamEntry{body: resp.Body}
	streamsMutex.Unlock()

	return encodeJSONCString(httpOpenResponsePayload{
		Ok:         true,
		Handle:     handle,
		StatusCode: resp.StatusCode,
		Headers:    resp.Header,
	})
}

//export openfin_wg_http_read_chunk
func openfin_wg_http_read_chunk(
	handle C.int64_t,
	bufferPtr *C.uint8_t,
	bufferCapacity C.int,
) C.int {
	if bufferPtr == nil || int(bufferCapacity) <= 0 {
		return -1
	}

	streamsMutex.Lock()
	entry := activeStreams[int64(handle)]
	streamsMutex.Unlock()
	if entry == nil || entry.body == nil {
		return -1
	}

	targetSlice := unsafe.Slice((*byte)(unsafe.Pointer(bufferPtr)), int(bufferCapacity))
	bytesRead, err := entry.body.Read(targetSlice)
	if bytesRead > 0 {
		return C.int(bytesRead)
	}
	if err == io.EOF {
		return 0
	}
	return -1
}

//export openfin_wg_http_close
func openfin_wg_http_close(handle C.int64_t) {
	streamsMutex.Lock()
	entry, exists := activeStreams[int64(handle)]
	if exists {
		delete(activeStreams, int64(handle))
	}
	streamsMutex.Unlock()

	if exists && entry != nil && entry.body != nil {
		_ = entry.body.Close()
	}
}

//export openfin_wg_free_string
func openfin_wg_free_string(strPtr *C.char) {
	if strPtr != nil {
		C.free(unsafe.Pointer(strPtr))
	}
}

func stopActiveRuntime() {
	streamsMutex.Lock()
	openEntries := make([]*openStreamEntry, 0, len(activeStreams))
	for key, entry := range activeStreams {
		openEntries = append(openEntries, entry)
		delete(activeStreams, key)
	}
	streamsMutex.Unlock()

	for _, entry := range openEntries {
		if entry != nil && entry.body != nil {
			_ = entry.body.Close()
		}
	}

	runtimeMutex.Lock()
	rt := activeRuntime
	activeRuntime = nil
	runtimeMutex.Unlock()

	if rt != nil {
		rt.castRelayMutex.Lock()
		rt.stopped = true
		if rt.castRelay != nil {
			rt.castRelay.Close()
			rt.castRelay = nil
		}
		rt.castRelayMutex.Unlock()
		if rt.bridge != nil {
			rt.bridge.Close()
		}
		if rt.httpClient != nil {
			rt.httpClient.CloseIdleConnections()
		}
		if rt.wgDevice != nil {
			rt.wgDevice.Close()
		}
	}
}

func awaitVerifiedHandshake(
	wgDevice *device.Device,
	tunnelNet *netstack.Net,
	dnsServers []netip.Addr,
	localAddresses []netip.Addr,
	allowedPrefixes []netip.Prefix,
	timeout time.Duration,
) (statsResponsePayload, bool) {
	deadline := time.Now().Add(timeout)

	triggerTunnelInitiationPacket(tunnelNet, dnsServers, localAddresses, allowedPrefixes)

	ticker := time.NewTicker(120 * time.Millisecond)
	defer ticker.Stop()

	probeCounter := 0
	for {
		stats, err := readUapiStats(wgDevice)
		if err == nil && stats.LastHandshakeSec > 0 {
			return stats, true
		}
		if time.Now().After(deadline) {
			return stats, false
		}
		<-ticker.C
		probeCounter++
		if probeCounter%8 == 0 {
			triggerTunnelInitiationPacket(tunnelNet, dnsServers, localAddresses, allowedPrefixes)
		}
	}
}

func triggerTunnelInitiationPacket(
	tunnelNet *netstack.Net,
	dnsServers []netip.Addr,
	localAddresses []netip.Addr,
	allowedPrefixes []netip.Prefix,
) {
	probeTargetAddr := selectHandshakeProbeAddress(dnsServers, localAddresses, allowedPrefixes)
	go func() {
		ctx, cancel := context.WithTimeout(context.Background(), 350*time.Millisecond)
		defer cancel()

		connHandle, err := tunnelNet.DialContext(ctx, "udp", probeTargetAddr)
		if err == nil && connHandle != nil {
			_, _ = connHandle.Write([]byte{0})
			_ = connHandle.Close()
		}
	}()
}

// selectHandshakeProbeAddress picks a UDP probe destination `<ip>:53` whose IP
// family matches one of `localAddresses` AND lies inside `allowedPrefixes`.
func selectHandshakeProbeAddress(
	dnsServers []netip.Addr,
	localAddresses []netip.Addr,
	allowedPrefixes []netip.Prefix,
) string {
	hasLocalIPv4, hasLocalIPv6 := detectLocalIPFamilies(localAddresses)

	matchesLocalFamily := func(candidate netip.Addr) bool {
		return (candidate.Is4() && hasLocalIPv4) || (candidate.Is6() && hasLocalIPv6)
	}
	isLocalInterfaceAddr := func(candidate netip.Addr) bool {
		for _, localAddr := range localAddresses {
			if localAddr == candidate {
				return true
			}
		}
		return false
	}
	isAllowedByPeer := func(candidate netip.Addr) bool {
		if len(allowedPrefixes) == 0 {
			return true
		}
		for _, prefix := range allowedPrefixes {
			if prefix.Contains(candidate) {
				return true
			}
		}
		return false
	}

	// 1. Prefer a configured `[Interface] DNS` server matching both a local TUN
	// address family and `peer.AllowedIPs`.
	for _, dnsAddr := range dnsServers {
		if matchesLocalFamily(dnsAddr) && isAllowedByPeer(dnsAddr) && !isLocalInterfaceAddr(dnsAddr) {
			return net.JoinHostPort(dnsAddr.String(), "53")
		}
	}

	// 2. Otherwise derive an in-range host IP from the first `allowedPrefix`
	// matching a local TUN address family, avoiding `localAddresses` themselves
	// whenever the prefix holds another usable host address.
	for _, prefix := range allowedPrefixes {
		masked := prefix.Masked()
		baseAddr := masked.Addr()
		if !matchesLocalFamily(baseAddr) {
			continue
		}

		if masked.Bits() == 0 {
			if baseAddr.Is4() {
				fallbackV4 := netip.MustParseAddr("10.255.255.254")
				if isLocalInterfaceAddr(fallbackV4) {
					fallbackV4 = netip.MustParseAddr("10.255.255.253")
				}
				return net.JoinHostPort(fallbackV4.String(), "53")
			}
			fallbackV6 := netip.MustParseAddr("fd00::1")
			if isLocalInterfaceAddr(fallbackV6) {
				fallbackV6 = netip.MustParseAddr("fd00::2")
			}
			return net.JoinHostPort(fallbackV6.String(), "53")
		}

		candidate := baseAddr.Next()
		if masked.Contains(candidate) {
			if isLocalInterfaceAddr(candidate) {
				nextCandidate := candidate.Next()
				if masked.Contains(nextCandidate) && !isLocalInterfaceAddr(nextCandidate) {
					candidate = nextCandidate
				} else if !isLocalInterfaceAddr(baseAddr) {
					candidate = baseAddr
				}
			}
			return net.JoinHostPort(candidate.String(), "53")
		}

		// `/32` or `/128` single-host route.
		return net.JoinHostPort(baseAddr.String(), "53")
	}

	if hasLocalIPv6 && !hasLocalIPv4 {
		return "[fd00::1]:53"
	}
	return "10.255.255.254:53"
}

func parseUapiAllowedPrefixes(uapiConfig string) []netip.Prefix {
	var prefixes []netip.Prefix
	for _, line := range strings.Split(uapiConfig, "\n") {
		trimmed := strings.TrimSpace(line)
		if !strings.HasPrefix(trimmed, "allowed_ip=") {
			continue
		}
		rawPrefix := strings.TrimSpace(strings.TrimPrefix(trimmed, "allowed_ip="))
		if prefix, err := netip.ParsePrefix(rawPrefix); err == nil {
			prefixes = append(prefixes, prefix)
		}
	}
	return prefixes
}

func readUapiStats(wgDevice *device.Device) (statsResponsePayload, error) {
	uapiOutput, err := wgDevice.IpcGet()
	if err != nil {
		return statsResponsePayload{}, err
	}

	var result statsResponsePayload
	for _, line := range strings.Split(uapiOutput, "\n") {
		trimmed := strings.TrimSpace(line)
		if strings.HasPrefix(trimmed, "last_handshake_time_sec=") {
			val, _ := strconv.ParseInt(strings.TrimPrefix(trimmed, "last_handshake_time_sec="), 10, 64)
			if val > result.LastHandshakeSec {
				result.LastHandshakeSec = val
			}
		} else if strings.HasPrefix(trimmed, "rx_bytes=") {
			val, _ := strconv.ParseInt(strings.TrimPrefix(trimmed, "rx_bytes="), 10, 64)
			result.RxBytes += val
		} else if strings.HasPrefix(trimmed, "tx_bytes=") {
			val, _ := strconv.ParseInt(strings.TrimPrefix(trimmed, "tx_bytes="), 10, 64)
			result.TxBytes += val
		}
	}
	return result, nil
}

func parseTunnelPrefixes(addressesCsv string) ([]netip.Addr, error) {
	var addrs []netip.Addr
	for _, token := range strings.Split(addressesCsv, ",") {
		trimmed := strings.TrimSpace(token)
		if trimmed == "" {
			continue
		}
		prefix, err := netip.ParsePrefix(trimmed)
		if err != nil {
			return nil, fmt.Errorf("invalid tunnel CIDR %q: %w", trimmed, err)
		}
		addrs = append(addrs, prefix.Addr())
	}
	if len(addrs) == 0 {
		return nil, fmt.Errorf("at least one [Interface] Address CIDR is required")
	}
	return addrs, nil
}

func parseDNSAddrs(dnsCsv string) ([]netip.Addr, error) {
	var addrs []netip.Addr
	for _, token := range strings.Split(dnsCsv, ",") {
		trimmed := strings.TrimSpace(token)
		if trimmed == "" {
			continue
		}
		addr, err := netip.ParseAddr(trimmed)
		if err != nil {
			return nil, fmt.Errorf("invalid [Interface] DNS IP %q: %w", trimmed, err)
		}
		addrs = append(addrs, addr)
	}
	return addrs, nil
}

func main() {}

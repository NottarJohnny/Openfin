package main

import (
	"context"
	"crypto/tls"
	"fmt"
	"net"
	"net/http"
	"net/netip"
	"strings"
	"time"

	"golang.zx2c4.com/wireguard/tun/netstack"
)

const (
	perAttemptDialTimeout = 5 * time.Second
	dnsQueryTimeout       = 3 * time.Second
)

// filterCompatibleDNSServers retains only `[Interface] DNS` servers whose IP
// family matches at least one configured `[Interface] Address` on the userspace
// netstack TUN.
//
// WHY: On IPv4-only tunnels (e.g., `Address = 10.8.0.2/32`), a profile listing an
// IPv6 DNS server first (e.g., `DNS = fd42::1, 10.8.0.1`) would otherwise fail
// every hostname lookup with "no route to host" inside gVisor netstack.
func filterCompatibleDNSServers(dnsServers []netip.Addr, localAddresses []netip.Addr) []netip.Addr {
	if len(dnsServers) == 0 {
		return nil
	}
	hasLocalV4, hasLocalV6 := detectLocalIPFamilies(localAddresses)
	if !hasLocalV4 && !hasLocalV6 {
		copied := make([]netip.Addr, len(dnsServers))
		copy(copied, dnsServers)
		return copied
	}

	compatible := make([]netip.Addr, 0, len(dnsServers))
	seen := make(map[netip.Addr]struct{}, len(dnsServers))
	for _, rawAddr := range dnsServers {
		addr := rawAddr.Unmap()
		if !addr.IsValid() {
			continue
		}
		if (addr.Is4() && !hasLocalV4) || (addr.Is6() && !hasLocalV6) {
			continue
		}
		if _, exists := seen[addr]; exists {
			continue
		}
		seen[addr] = struct{}{}
		compatible = append(compatible, addr)
	}
	return compatible
}

// filterAndOrderResolvedIPs filters DNS answers to IP families supported by
// localAddresses, deduplicates them, and orders IPv4 ahead of IPv6 on
// dual-stack tunnels so residential/VPN split-tunnel hosts connect reliably.
func filterAndOrderResolvedIPs(resolved []net.IPAddr, localAddresses []netip.Addr) []netip.Addr {
	hasLocalV4, hasLocalV6 := detectLocalIPFamilies(localAddresses)
	ipv4Candidates := make([]netip.Addr, 0, len(resolved))
	ipv6Candidates := make([]netip.Addr, 0, len(resolved))
	seen := make(map[netip.Addr]struct{}, len(resolved))

	for _, ipAddr := range resolved {
		addr, ok := netip.AddrFromSlice(ipAddr.IP)
		if !ok {
			continue
		}
		addr = addr.Unmap()
		if !addr.IsValid() {
			continue
		}
		if hasLocalV4 || hasLocalV6 {
			if (addr.Is4() && !hasLocalV4) || (addr.Is6() && !hasLocalV6) {
				continue
			}
		}
		if _, exists := seen[addr]; exists {
			continue
		}
		seen[addr] = struct{}{}
		if addr.Is4() {
			ipv4Candidates = append(ipv4Candidates, addr)
		} else if addr.Is6() {
			ipv6Candidates = append(ipv6Candidates, addr)
		}
	}

	ordered := make([]netip.Addr, 0, len(ipv4Candidates)+len(ipv6Candidates))
	ordered = append(ordered, ipv4Candidates...)
	ordered = append(ordered, ipv6Candidates...)
	return ordered
}

// resolveHostOverDNSServers queries each compatible tunnel DNS server in order
// (supporting both UDP and automatic Go net.Resolver TCP fallback on truncated
// responses) until one returns at least one IP address.
func resolveHostOverDNSServers(
	ctx context.Context,
	host string,
	dnsServers []netip.Addr,
	dialDNS func(ctx context.Context, network, address string) (net.Conn, error),
) ([]net.IPAddr, error) {
	if len(dnsServers) == 0 {
		return nil, fmt.Errorf("lookup %s: no [Interface] DNS configured in WireGuard profile", host)
	}

	var lastErr error
	for _, dnsServer := range dnsServers {
		if ctx.Err() != nil {
			return nil, ctx.Err()
		}

		dnsTarget := net.JoinHostPort(dnsServer.String(), "53")
		resolver := &net.Resolver{
			PreferGo: true,
			Dial: func(dialCtx context.Context, network, _ string) (net.Conn, error) {
				if strings.HasPrefix(network, "tcp") {
					return dialDNS(dialCtx, "tcp", dnsTarget)
				}
				return dialDNS(dialCtx, "udp", dnsTarget)
			},
		}

		queryCtx, cancel := context.WithTimeout(ctx, dnsQueryTimeout)
		resolvedAddrs, lookupErr := resolver.LookupIPAddr(queryCtx, host)
		cancel()

		if lookupErr == nil && len(resolvedAddrs) > 0 {
			return resolvedAddrs, nil
		}
		if lookupErr != nil {
			lastErr = lookupErr
		} else {
			lastErr = fmt.Errorf("lookup %s via %s returned zero addresses", host, dnsServer.String())
		}
	}

	return nil, fmt.Errorf("lookup %s over WireGuard DNS failed: %v", host, lastErr)
}

func detectLocalIPFamilies(localAddresses []netip.Addr) (bool, bool) {
	hasLocalV4 := false
	hasLocalV6 := false
	for _, rawAddr := range localAddresses {
		addr := rawAddr.Unmap()
		if addr.Is4() {
			hasLocalV4 = true
		} else if addr.Is6() {
			hasLocalV6 = true
		}
	}
	return hasLocalV4, hasLocalV6
}

// buildNetstackHTTPClient constructs a pooled HTTP/1.1 + HTTP/2 client that
// resolves DNS and dials TCP/TLS sockets exclusively inside gVisor netstack.
func buildNetstackHTTPClient(
	tunnelNet *netstack.Net,
	localAddresses []netip.Addr,
	dnsServers []netip.Addr,
) *http.Client {
	compatibleDNSServers := filterCompatibleDNSServers(dnsServers, localAddresses)

	dialTunnel := func(ctx context.Context, network, address string) (net.Conn, error) {
		host, port, err := net.SplitHostPort(address)
		if err != nil {
			return nil, err
		}

		// Direct IP literal: dial inside netstack without DNS lookup.
		if _, parseErr := netip.ParseAddr(host); parseErr == nil {
			dialCtx, cancel := context.WithTimeout(ctx, 10*time.Second)
			defer cancel()
			return tunnelNet.DialContext(dialCtx, network, address)
		}

		// Hostname: resolve strictly over compatible `[Interface] DNS` servers
		// inside netstack so private LAN/VPN names never leak to ISP resolvers.
		resolvedAddrs, lookupErr := resolveHostOverDNSServers(
			ctx,
			host,
			compatibleDNSServers,
			tunnelNet.DialContext,
		)
		if lookupErr != nil {
			return nil, lookupErr
		}

		candidateIPs := filterAndOrderResolvedIPs(resolvedAddrs, localAddresses)
		if len(candidateIPs) == 0 {
			return nil, fmt.Errorf(
				"lookup %s over WireGuard DNS failed: no resolved IPs match tunnel IP family",
				host,
			)
		}

		// Fail over across all compatible resolved IPs with a bounded per-attempt
		// dial timeout so stale or unreachable A/AAAA records never stall media.
		var lastDialErr error
		for _, candidateIP := range candidateIPs {
			if ctx.Err() != nil {
				return nil, ctx.Err()
			}
			attemptCtx, cancel := context.WithTimeout(ctx, perAttemptDialTimeout)
			connHandle, dialErr := tunnelNet.DialContext(
				attemptCtx,
				network,
				net.JoinHostPort(candidateIP.String(), port),
			)
			cancel()
			if dialErr == nil {
				return connHandle, nil
			}
			lastDialErr = dialErr
		}

		return nil, lastDialErr
	}

	transport := &http.Transport{
		DialContext:           dialTunnel,
		ForceAttemptHTTP2:     true,
		MaxIdleConns:          64,
		MaxIdleConnsPerHost:   16,
		MaxConnsPerHost:       32,
		IdleConnTimeout:       90 * time.Second,
		TLSHandshakeTimeout:   10 * time.Second,
		ResponseHeaderTimeout: 15 * time.Second,
		ExpectContinueTimeout: 1 * time.Second,
		DisableCompression:    true,
		TLSClientConfig: &tls.Config{
			MinVersion:         tls.VersionTLS12,
			ClientSessionCache: tls.NewLRUClientSessionCache(64),
		},
	}

	return &http.Client{
		Transport: transport,
		// WHY: Never follow 3xx redirects automatically inside Go's Transport;
		// return the raw 3xx response to loopbackCapabilityBridge so it can
		// enforce the registered-origin anti-SSRF allowlist and rewrite
		// same-origin Location headers under `/t/<token>/<slot>/...`.
		CheckRedirect: func(_ *http.Request, _ []*http.Request) error {
			return http.ErrUseLastResponse
		},
	}
}

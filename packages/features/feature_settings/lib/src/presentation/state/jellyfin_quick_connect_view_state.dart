import 'package:flutter/foundation.dart';
import 'package:openfin_core/openfin_core.dart';

import 'jellyfin_quick_connect_phase.dart';

/// Immutable UI presentation state exposed by `jellyfinQuickConnectProvider`.
///
/// ### Security Invariant
/// Intentionally omits the raw Jellyfin Quick Connect `Secret` — the secret is
/// held strictly inside private volatile fields of
/// `JellyfinQuickConnectNotifier` and wiped immediately upon exit, expiry,
/// flag disable, or authentication completion.
@immutable
final class JellyfinQuickConnectViewState {
  /// Creates a [JellyfinQuickConnectViewState].
  const JellyfinQuickConnectViewState({
    this.phase = JellyfinQuickConnectPhase.idle,
    this.formattedCode,
    this.serverName,
    this.activeTransportMode = NetworkTransportMode.web,
    this.remainingSeconds = 0,
    this.isTransientPollRetrying = false,
    this.isVpnNotConnected = false,
    this.lastError,
  });

  /// Current pairing lifecycle phase.
  final JellyfinQuickConnectPhase phase;

  /// Spaced 10-foot legible pairing code (for example `482 915`), when active.
  final String? formattedCode;

  /// Human-readable Jellyfin server name reported by `System/Info/Public`.
  final String? serverName;

  /// Active transport mode (`web` or `vpn`) used for this Quick Connect session.
  final NetworkTransportMode activeTransportMode;

  /// Remaining countdown seconds until local 5-minute TTL expiration.
  final int remainingSeconds;

  /// Whether a transient network/timeout poll failure occurred and the next
  /// 3-second poll retry is pending.
  final bool isTransientPollRetrying;

  /// Whether the fail-closed VPN gate blocked initiation because WireGuard is
  /// not connected (enabling a direct deep-link action to **Network & VPN**).
  final bool isVpnNotConnected;

  /// Structured diagnostic error when [phase] is
  /// [JellyfinQuickConnectPhase.error] or
  /// [JellyfinQuickConnectPhase.disabledOnServer].
  final OpenfinError? lastError;

  /// Returns a copy of this view state with updated fields.
  JellyfinQuickConnectViewState copyWith({
    JellyfinQuickConnectPhase? phase,
    String? formattedCode,
    bool clearFormattedCode = false,
    String? serverName,
    bool clearServerName = false,
    NetworkTransportMode? activeTransportMode,
    int? remainingSeconds,
    bool? isTransientPollRetrying,
    bool? isVpnNotConnected,
    OpenfinError? lastError,
    bool clearError = false,
  }) {
    return JellyfinQuickConnectViewState(
      phase: phase ?? this.phase,
      formattedCode: clearFormattedCode
          ? null
          : (formattedCode ?? this.formattedCode),
      serverName: clearServerName ? null : (serverName ?? this.serverName),
      activeTransportMode: activeTransportMode ?? this.activeTransportMode,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      isTransientPollRetrying:
          isTransientPollRetrying ?? this.isTransientPollRetrying,
      isVpnNotConnected: isVpnNotConnected ?? this.isVpnNotConnected,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinQuickConnectViewState &&
        other.phase == phase &&
        other.formattedCode == formattedCode &&
        other.serverName == serverName &&
        other.activeTransportMode == activeTransportMode &&
        other.remainingSeconds == remainingSeconds &&
        other.isTransientPollRetrying == isTransientPollRetrying &&
        other.isVpnNotConnected == isVpnNotConnected &&
        other.lastError == lastError;
  }

  @override
  int get hashCode => Object.hash(
    phase,
    formattedCode,
    serverName,
    activeTransportMode,
    remainingSeconds,
    isTransientPollRetrying,
    isVpnNotConnected,
    lastError,
  );
}

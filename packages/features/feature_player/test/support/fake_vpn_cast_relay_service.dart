import 'dart:async';

import 'package:openfin_core/openfin_core.dart';

/// Deterministic in-memory [VpnCastRelayService] test double recording start,
/// allowlist swap, and stop calls while letting tests emit mid-cast session
/// drops on [sessionStream].
final class FakeVpnCastRelayService implements VpnCastRelayService {
  /// Creates a [FakeVpnCastRelayService].
  FakeVpnCastRelayService({
    this.relaySupported = true,
    this.startRelayHandler,
    this.updateAllowlistHandler,
    this.relayBaseUrl =
        'http://192.168.1.42:54321/c/'
        '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef',
    this.bindIpv4 = '192.168.1.42',
    this.port = 54321,
  });

  final StreamController<VpnCastRelaySession?> _sessionController =
      StreamController<VpnCastRelaySession?>.broadcast();

  /// Whether [isRelaySupported] reports native LAN Cast relay capability.
  bool relaySupported;

  /// Base URL assigned to sessions started by this fake.
  String relayBaseUrl;

  /// RFC 1918 LAN bind IPv4 assigned to sessions started by this fake.
  String bindIpv4;

  /// Ephemeral port assigned to sessions started by this fake.
  int port;

  /// Optional custom handler for [startRelay].
  Future<ObjectResult<VpnCastRelaySession>> Function(
    StartVpnCastRelayRequest request,
  )?
  startRelayHandler;

  /// Optional custom handler for [updateAllowlist].
  Future<ObjectResult<VpnCastRelaySession>> Function(
    UpdateVpnCastRelayAllowlistRequest request,
  )?
  updateAllowlistHandler;

  /// Recorded [StartVpnCastRelayRequest] calls.
  final List<StartVpnCastRelayRequest> startRequests =
      <StartVpnCastRelayRequest>[];

  /// Recorded [UpdateVpnCastRelayAllowlistRequest] calls.
  final List<UpdateVpnCastRelayAllowlistRequest> updateAllowlistRequests =
      <UpdateVpnCastRelayAllowlistRequest>[];

  /// Recorded [StopVpnCastRelayRequest] calls.
  final List<StopVpnCastRelayRequest> stopRequests =
      <StopVpnCastRelayRequest>[];

  VpnCastRelaySession? _currentSession;

  @override
  VpnCastRelaySession? get currentSession => _currentSession;

  @override
  Stream<VpnCastRelaySession?> get sessionStream => _sessionController.stream;

  @override
  bool isAuthorizedActiveRelayUrl(String candidateUrl) {
    final VpnCastRelaySession? active = _currentSession;
    if (active == null) {
      return false;
    }
    return OpenfinServerUrlValidator.isVerifiedLanCastRelayUrl(
      candidateUrl,
      expectedRelayBaseUrl: active.relayBaseUrl,
    );
  }

  /// Pushes [session] (or `null` to simulate mid-cast tunnel/Wi-Fi drop) to
  /// [sessionStream].
  void emitSession(VpnCastRelaySession? session) {
    _currentSession = session;
    if (!_sessionController.isClosed) {
      _sessionController.add(session);
    }
  }

  /// Closes the internal stream controller.
  Future<void> dispose() async {
    if (!_sessionController.isClosed) {
      await _sessionController.close();
    }
  }

  @override
  Future<ObjectResult<bool>> isRelaySupported(
    CheckVpnCastRelaySupportRequest request,
  ) async {
    return ObjectResult<bool>.success(
      actionType: request.actionType,
      data: relaySupported,
    );
  }

  @override
  Future<ObjectResult<VpnCastRelaySession>> startRelay(
    StartVpnCastRelayRequest request,
  ) async {
    startRequests.add(request);
    if (startRelayHandler != null) {
      final ObjectResult<VpnCastRelaySession> customResult =
          await startRelayHandler!(request);
      if (customResult.isSuccess && customResult.data != null) {
        emitSession(customResult.data);
      }
      return customResult;
    }
    final VpnCastRelaySession started = VpnCastRelaySession(
      relayBaseUrl: relayBaseUrl,
      bindIpv4: bindIpv4,
      port: port,
      upstreamOrigin: request.upstreamOrigin,
      pinnedReceiverIpv4: request.pinnedReceiverIpv4,
      allowlist: request.allowlist,
    );
    emitSession(started);
    return ObjectResult<VpnCastRelaySession>.success(
      actionType: request.actionType,
      data: started,
    );
  }

  @override
  Future<ObjectResult<VpnCastRelaySession>> updateAllowlist(
    UpdateVpnCastRelayAllowlistRequest request,
  ) async {
    updateAllowlistRequests.add(request);
    if (updateAllowlistHandler != null) {
      return updateAllowlistHandler!(request);
    }
    final VpnCastRelaySession? active = _currentSession;
    if (active == null) {
      return ObjectResult<VpnCastRelaySession>.failure(
        actionType: request.actionType,
        error: const OpenfinError(
          code: OpenfinErrorCodes.playerCastVpnRelayStartFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.playerCastVpnRelayStartFailed,
          technicalMessage: 'No active relay session to update.',
        ),
      );
    }
    final VpnCastRelaySession updated = active.copyWith(
      allowlist: request.allowlist,
    );
    emitSession(updated);
    return ObjectResult<VpnCastRelaySession>.success(
      actionType: request.actionType,
      data: updated,
    );
  }

  @override
  Future<ActionResult> stopRelay(StopVpnCastRelayRequest request) async {
    stopRequests.add(request);
    final bool hadActive = _currentSession != null;
    _currentSession = null;
    if (hadActive && !_sessionController.isClosed) {
      _sessionController.add(null);
    }
    return ActionResult.success(actionType: request.actionType);
  }
}

import 'dart:typed_data';

import 'package:openfin_core/openfin_core.dart';

/// Pure-Dart builder translating a validated [WireguardTunnelProfile] into
/// WireGuard's userspace UAPI `IpcSet` text protocol (lowercase hex keys) in
/// memory.
final class WireguardUapiConfigBuilder {
  /// Creates a stateless [WireguardUapiConfigBuilder].
  const WireguardUapiConfigBuilder();

  /// Builds the newline-terminated WireGuard UAPI `IpcSet` payload for
  /// [profile], returning `ResultStatus.validationError` if [profile] fails
  /// validation.
  ///
  /// When [resolvedNumericEndpoint] is supplied (for example after resolving a
  /// domain-name `[Peer] Endpoint` to an IP literal for `wireguard-go`'s
  /// `netip.ParseAddrPort`), it overrides `endpoint=` in the UAPI payload
  /// without mutating [profile].
  ObjectResult<String> buildUapiConfig(
    WireguardTunnelProfile profile, {
    String? resolvedNumericEndpoint,
    ResultActionType actionType = ResultActionType.command,
  }) {
    final ObjectResult<WireguardTunnelProfile> validationResult =
        WireguardProfileValidator.validateAndNormalize(
          profile,
          actionType: actionType,
        );
    final WireguardTunnelProfile? normalized = validationResult.data;
    if (validationResult.isFailure || normalized == null) {
      return ObjectResult<String>.failure(
        actionType: actionType,
        status: validationResult.status,
        error:
            validationResult.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.wireguardInvalidConfigFormat,
              localizationKey:
                  OpenfinErrorLocalizationKeys.wireguardInvalidConfigFormat,
              technicalMessage: 'WireGuard profile failed UAPI validation.',
            ),
      );
    }

    final Uint8List privateKeyBytes = WireguardKeyValidator.tryDecodeKeyBytes(
      normalized.interfaceConfig.privateKey,
    )!;
    final Uint8List publicKeyBytes = WireguardKeyValidator.tryDecodeKeyBytes(
      normalized.peerConfig.publicKey,
    )!;

    final StringBuffer buffer = StringBuffer()
      ..writeln('private_key=${_encodeLowerHex(privateKeyBytes)}')
      ..writeln('replace_peers=true')
      ..writeln('public_key=${_encodeLowerHex(publicKeyBytes)}');

    final String? presharedKey = normalized.peerConfig.presharedKey;
    if (presharedKey != null && presharedKey.isNotEmpty) {
      final Uint8List pskBytes = WireguardKeyValidator.tryDecodeKeyBytes(
        presharedKey,
      )!;
      buffer.writeln('preshared_key=${_encodeLowerHex(pskBytes)}');
    }

    final String effectiveEndpoint =
        (resolvedNumericEndpoint ?? normalized.peerConfig.endpoint).trim();
    buffer.writeln('endpoint=$effectiveEndpoint');

    final int? keepalive = normalized.peerConfig.persistentKeepaliveSeconds;
    if (keepalive != null && keepalive >= 0) {
      buffer.writeln('persistent_keepalive_interval=$keepalive');
    }

    buffer.writeln('replace_allowed_ips=true');
    for (final String allowedCidr in normalized.peerConfig.allowedIps) {
      buffer.writeln('allowed_ip=$allowedCidr');
    }

    return ObjectResult<String>.success(
      actionType: actionType,
      data: buffer.toString(),
    );
  }

  static String _encodeLowerHex(Uint8List bytes) {
    const String hexDigits = '0123456789abcdef';
    final StringBuffer hexBuffer = StringBuffer();
    for (final int byteValue in bytes) {
      hexBuffer
        ..write(hexDigits[(byteValue >> 4) & 0x0F])
        ..write(hexDigits[byteValue & 0x0F]);
    }
    return hexBuffer.toString();
  }
}

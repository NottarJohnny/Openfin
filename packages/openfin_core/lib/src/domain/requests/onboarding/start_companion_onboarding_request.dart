import 'package:meta/meta.dart';

import '../../models/network/ip_cidr_block.dart';
import '../../models/onboarding/companion_onboarding_capabilities.dart';
import '../../models/onboarding/wireguard_config_validator_callback.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to start an ephemeral Phone Companion LAN onboarding
/// HTTP listener bound strictly to a private RFC 1918 LAN IPv4 address.
@immutable
final class StartCompanionOnboardingRequest extends BaseRequest {
  /// Creates a [StartCompanionOnboardingRequest].
  StartCompanionOnboardingRequest({
    required this.capabilities,
    this.sessionTtl = defaultSessionTtl,
    this.maxInvalidSubmissionAttempts = defaultMaxInvalidSubmissionAttempts,
    this.maxPayloadBytes = defaultMaxPayloadBytes,
    Iterable<IpCidrBlock> existingWireguardAllowedIpBlocks =
        const <IpCidrBlock>[],
    this.wireguardConfigValidator,
    super.correlationId,
    super.serverId,
  }) : existingWireguardAllowedIpBlocks = List<IpCidrBlock>.unmodifiable(
         existingWireguardAllowedIpBlocks,
       ),
       super(actionType: ResultActionType.command);

  /// Hard default 5-minute TTL before the pairing session expires.
  static const Duration defaultSessionTtl = Duration(minutes: 5);

  /// Maximum allowed invalid `400` submissions before token revocation (`410`).
  static const int defaultMaxInvalidSubmissionAttempts = 10;

  /// Hard `64 KiB` streaming body limit preventing memory-exhaustion payloads.
  static const int defaultMaxPayloadBytes = 65536;

  /// Active capability flags and initial TV locale shaping the served HTML form
  /// and server-side submission validation.
  final CompanionOnboardingCapabilities capabilities;

  /// Hard TTL duration before the listener automatically stops and revokes its
  /// 256-bit pairing token.
  final Duration sessionTtl;

  /// Maximum number of invalid `400` payload submissions tolerated before the
  /// server revokes the token and closes with `410`.
  final int maxInvalidSubmissionAttempts;

  /// Hard byte cap applied while streaming `POST /pair/<TOKEN>/submit` bodies.
  final int maxPayloadBytes;

  /// Currently configured WireGuard profile's `AllowedIPs` CIDR blocks used to
  /// validate VPN Mode URLs when no replacement `.conf` is submitted.
  final List<IpCidrBlock> existingWireguardAllowedIpBlocks;

  /// Optional inline WireGuard `.conf` validator callback so malformed configs
  /// return structured HTTP `400` field errors without consuming the token.
  final WireguardConfigValidatorCallback? wireguardConfigValidator;
}

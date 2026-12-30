import '../../constants/openfin_error_codes.dart';
import '../../constants/openfin_error_localization_keys.dart';
import '../../requests/network/parse_wireguard_config_request.dart';
import '../../results/object_result.dart';
import '../credentials/openfin_server_url_validator.dart';
import '../network/ip_cidr_block.dart';
import '../network/wireguard_tunnel_profile.dart';
import '../seerr/seerr_auth_mode.dart';
import 'companion_field_validation_error.dart';
import 'companion_jellyfin_submission.dart';
import 'companion_onboarding_capabilities.dart';
import 'companion_payload_validation_result.dart';
import 'companion_seerr_submission.dart';
import 'companion_submitted_payload.dart';
import 'companion_wireguard_submission.dart';
import 'wireguard_config_validator_callback.dart';

/// Pure-Dart parser and validator for Phone Companion LAN onboarding JSON
/// payloads submitted via `POST /pair/<TOKEN>/submit`.
///
/// Enforces:
/// 1. At least one valid integration section (`wireguard`, `jellyfin`, or
///    `seerr`) must be submitted.
/// 2. Disabled integrations (per [CompanionOnboardingCapabilities]) are
///    rejected even if crafted raw HTTP payloads include them.
/// 3. WireGuard `.conf` text is validated first so its newly declared
///    `[Peer] AllowedIPs` CIDR blocks immediately authorize VPN Mode URLs
///    submitted in the same onboarding request.
/// 4. `Web` URLs strictly enforce `ADR-0005` HTTPS (explicit cleartext
///    `http://` fails with `insecureHttpUrlRejected`), and `VPN` URLs enforce
///    `ADR-0013` private-subnet / tunnel-DNS allowlists.
/// 5. Optional credentials must always form complete pairs (never username
///    without password or password without username/identifier).
abstract final class CompanionSubmissionValidator {
  /// Validates and normalizes [decodedJson] against [capabilities],
  /// [existingWireguardAllowedIpBlocks], and optional
  /// [wireguardConfigValidator].
  static Future<CompanionPayloadValidationResult> validate({
    required Object? decodedJson,
    required CompanionOnboardingCapabilities capabilities,
    Iterable<IpCidrBlock> existingWireguardAllowedIpBlocks =
        const <IpCidrBlock>[],
    WireguardConfigValidatorCallback? wireguardConfigValidator,
  }) async {
    if (decodedJson is! Map<Object?, Object?>) {
      return CompanionPayloadValidationResult.invalid(
        const <CompanionFieldValidationError>[
          CompanionFieldValidationError(
            fieldKey: 'payload',
            errorCode: OpenfinErrorCodes.companionOnboardingInvalidPayload,
            localizationKey:
                OpenfinErrorLocalizationKeys.companionOnboardingInvalidPayload,
          ),
        ],
      );
    }

    final List<CompanionFieldValidationError> errors =
        <CompanionFieldValidationError>[];
    List<IpCidrBlock> effectiveAllowedIpBlocks = List<IpCidrBlock>.unmodifiable(
      existingWireguardAllowedIpBlocks,
    );

    // Step 1: Parse and validate WireGuard first so any newly imported profile
    // supplies its `AllowedIPs` CIDR blocks for Jellyfin/Seerr VPN URL checks
    // within the very same onboarding submission.
    CompanionWireguardSubmission? wireguardSubmission;
    final Object? rawWireguardSection = decodedJson['wireguard'];
    if (rawWireguardSection != null) {
      if (rawWireguardSection is! Map<Object?, Object?>) {
        errors.add(
          const CompanionFieldValidationError(
            fieldKey: 'wireguard',
            errorCode: OpenfinErrorCodes.wireguardInvalidConfigFormat,
            localizationKey:
                OpenfinErrorLocalizationKeys.wireguardInvalidConfigFormat,
          ),
        );
      } else {
        wireguardSubmission = await _validateWireguardSection(
          sectionMap: rawWireguardSection,
          isEnabled: capabilities.isWireguardEnabled,
          wireguardConfigValidator: wireguardConfigValidator,
          errors: errors,
        );
        final WireguardTunnelProfile? validatedProfile =
            wireguardSubmission?.validatedProfile;
        if (validatedProfile != null) {
          effectiveAllowedIpBlocks = validatedProfile.parsedAllowedIpBlocks;
        }
      }
    }

    // Step 2: Parse and validate Jellyfin URLs and optional credentials.
    CompanionJellyfinSubmission? jellyfinSubmission;
    final Object? rawJellyfinSection = decodedJson['jellyfin'];
    if (rawJellyfinSection != null) {
      if (rawJellyfinSection is! Map<Object?, Object?>) {
        errors.add(
          const CompanionFieldValidationError(
            fieldKey: 'jellyfin',
            errorCode: OpenfinErrorCodes.companionOnboardingInvalidPayload,
            localizationKey:
                OpenfinErrorLocalizationKeys.companionOnboardingInvalidPayload,
          ),
        );
      } else {
        jellyfinSubmission = _validateJellyfinSection(
          sectionMap: rawJellyfinSection,
          isEnabled: capabilities.isJellyfinEnabled,
          allowedIpBlocks: effectiveAllowedIpBlocks,
          errors: errors,
        );
      }
    }

    // Step 3: Parse and validate Seerr URLs and optional credentials.
    CompanionSeerrSubmission? seerrSubmission;
    final Object? rawSeerrSection = decodedJson['seerr'];
    if (rawSeerrSection != null) {
      if (rawSeerrSection is! Map<Object?, Object?>) {
        errors.add(
          const CompanionFieldValidationError(
            fieldKey: 'seerr',
            errorCode: OpenfinErrorCodes.companionOnboardingInvalidPayload,
            localizationKey:
                OpenfinErrorLocalizationKeys.companionOnboardingInvalidPayload,
          ),
        );
      } else {
        seerrSubmission = _validateSeerrSection(
          sectionMap: rawSeerrSection,
          isEnabled: capabilities.isSeerrEnabled,
          allowedIpBlocks: effectiveAllowedIpBlocks,
          errors: errors,
        );
      }
    }

    if (errors.isNotEmpty) {
      return CompanionPayloadValidationResult.invalid(errors);
    }

    final CompanionSubmittedPayload payload = CompanionSubmittedPayload(
      wireguard: wireguardSubmission,
      jellyfin: jellyfinSubmission,
      seerr: seerrSubmission,
    );
    if (!payload.hasAnySection) {
      return CompanionPayloadValidationResult.invalid(
        const <CompanionFieldValidationError>[
          CompanionFieldValidationError(
            fieldKey: 'payload',
            errorCode: OpenfinErrorCodes.companionOnboardingInvalidPayload,
            localizationKey:
                OpenfinErrorLocalizationKeys.companionOnboardingInvalidPayload,
          ),
        ],
      );
    }

    return CompanionPayloadValidationResult.valid(payload);
  }

  static Future<CompanionWireguardSubmission?> _validateWireguardSection({
    required Map<Object?, Object?> sectionMap,
    required bool isEnabled,
    required WireguardConfigValidatorCallback? wireguardConfigValidator,
    required List<CompanionFieldValidationError> errors,
  }) async {
    final String? configText = _readTrimmedString(
      sectionMap,
      key: 'configText',
      fieldKey: 'wireguard.configText',
      errors: errors,
    );
    final String? profileName = _readTrimmedString(
      sectionMap,
      key: 'profileName',
      fieldKey: 'wireguard.profileName',
      errors: errors,
    );

    final bool hasConfigText = configText != null && configText.isNotEmpty;
    final bool hasProfileName = profileName != null && profileName.isNotEmpty;
    if (!hasConfigText && !hasProfileName) {
      return null;
    }

    if (!isEnabled) {
      errors.add(
        const CompanionFieldValidationError(
          fieldKey: 'wireguard',
          errorCode: OpenfinErrorCodes.featureFlagUnsupportedOnPlatform,
          localizationKey:
              OpenfinErrorLocalizationKeys.featureFlagUnsupportedOnPlatform,
        ),
      );
      return null;
    }

    if (!hasConfigText) {
      errors.add(
        const CompanionFieldValidationError(
          fieldKey: 'wireguard.configText',
          errorCode: OpenfinErrorCodes.wireguardInvalidConfigFormat,
          localizationKey:
              OpenfinErrorLocalizationKeys.wireguardInvalidConfigFormat,
        ),
      );
      return null;
    }

    WireguardTunnelProfile? validatedProfile;
    if (wireguardConfigValidator != null) {
      final ObjectResult<WireguardTunnelProfile> parseResult =
          await wireguardConfigValidator(
            ParseWireguardConfigRequest(
              rawConfigText: configText,
              suggestedProfileName: hasProfileName ? profileName : null,
            ),
          );
      if (parseResult.isFailure || parseResult.data == null) {
        errors.add(
          CompanionFieldValidationError(
            fieldKey: 'wireguard.configText',
            errorCode:
                parseResult.error?.code ??
                OpenfinErrorCodes.wireguardInvalidConfigFormat,
            localizationKey:
                parseResult.error?.localizationKey ??
                OpenfinErrorLocalizationKeys.wireguardInvalidConfigFormat,
          ),
        );
        return null;
      }
      validatedProfile = parseResult.data;
    } else {
      final String lowerConfig = configText.toLowerCase();
      if (!lowerConfig.contains('[interface]') ||
          !lowerConfig.contains('[peer]')) {
        errors.add(
          const CompanionFieldValidationError(
            fieldKey: 'wireguard.configText',
            errorCode: OpenfinErrorCodes.wireguardInvalidConfigFormat,
            localizationKey:
                OpenfinErrorLocalizationKeys.wireguardInvalidConfigFormat,
          ),
        );
        return null;
      }
    }

    return CompanionWireguardSubmission(
      rawConfigText: configText,
      profileName: hasProfileName ? profileName : null,
      validatedProfile: validatedProfile,
    );
  }

  static CompanionJellyfinSubmission? _validateJellyfinSection({
    required Map<Object?, Object?> sectionMap,
    required bool isEnabled,
    required List<IpCidrBlock> allowedIpBlocks,
    required List<CompanionFieldValidationError> errors,
  }) {
    final String? rawWebUrl = _readTrimmedString(
      sectionMap,
      key: 'webServerUrl',
      fieldKey: 'jellyfin.webServerUrl',
      errors: errors,
    );
    final String? rawVpnUrl = _readTrimmedString(
      sectionMap,
      key: 'vpnServerUrl',
      fieldKey: 'jellyfin.vpnServerUrl',
      errors: errors,
    );
    final bool useSameUrlForVpn = _readBoolean(
      sectionMap,
      key: 'useSameUrlForVpn',
      fieldKey: 'jellyfin.useSameUrlForVpn',
      errors: errors,
    );
    final String? rawUsername = _readTrimmedString(
      sectionMap,
      key: 'username',
      fieldKey: 'jellyfin.username',
      errors: errors,
    );
    final String? rawPassword = _readRawString(
      sectionMap,
      key: 'password',
      fieldKey: 'jellyfin.password',
      errors: errors,
    );

    final bool hasWebUrl = rawWebUrl != null && rawWebUrl.isNotEmpty;
    final bool hasVpnUrl = rawVpnUrl != null && rawVpnUrl.isNotEmpty;
    final bool hasUsername = rawUsername != null && rawUsername.isNotEmpty;
    final bool hasPassword = rawPassword != null && rawPassword.isNotEmpty;

    if (!hasWebUrl &&
        !hasVpnUrl &&
        !useSameUrlForVpn &&
        !hasUsername &&
        !hasPassword) {
      return null;
    }

    if (!isEnabled) {
      errors.add(
        const CompanionFieldValidationError(
          fieldKey: 'jellyfin',
          errorCode: OpenfinErrorCodes.featureFlagUnsupportedOnPlatform,
          localizationKey:
              OpenfinErrorLocalizationKeys.featureFlagUnsupportedOnPlatform,
        ),
      );
      return null;
    }

    final ({String? normalizedWebUrl, String? normalizedVpnUrl}) validatedUrls =
        _validateEndpointPair(
          sectionPrefix: 'jellyfin',
          rawWebUrl: rawWebUrl,
          rawVpnUrl: rawVpnUrl,
          useSameUrlForVpn: useSameUrlForVpn,
          allowedIpBlocks: allowedIpBlocks,
          errors: errors,
        );

    if (hasUsername && !hasPassword) {
      errors.add(
        const CompanionFieldValidationError(
          fieldKey: 'jellyfin.password',
          errorCode: OpenfinErrorCodes.invalidServerCredentials,
          localizationKey:
              OpenfinErrorLocalizationKeys.invalidServerCredentials,
        ),
      );
    } else if (!hasUsername && hasPassword) {
      errors.add(
        const CompanionFieldValidationError(
          fieldKey: 'jellyfin.username',
          errorCode: OpenfinErrorCodes.invalidServerCredentials,
          localizationKey:
              OpenfinErrorLocalizationKeys.invalidServerCredentials,
        ),
      );
    }

    if (validatedUrls.normalizedWebUrl == null &&
        validatedUrls.normalizedVpnUrl == null) {
      return null;
    }

    // WHY: Companion HTML forms default the "Use the same URL over VPN"
    // checkbox to unchecked (`false`). When a user submits a Web HTTPS URL
    // without a separate VPN URL, normalizing `effectiveUseSameUrlForVpn` to
    // `true` avoids downstream `OPENFIN_MISSING_VPN_MODE_SERVER_URL` failures.
    final bool effectiveUseSameUrlForVpn =
        useSameUrlForVpn ||
        (validatedUrls.normalizedWebUrl != null &&
            validatedUrls.normalizedVpnUrl == null);

    return CompanionJellyfinSubmission(
      webServerUrl: validatedUrls.normalizedWebUrl,
      vpnServerUrl: validatedUrls.normalizedVpnUrl,
      useSameUrlForVpn: effectiveUseSameUrlForVpn,
      username: hasUsername ? rawUsername : null,
      password: hasPassword ? rawPassword : null,
    );
  }

  static CompanionSeerrSubmission? _validateSeerrSection({
    required Map<Object?, Object?> sectionMap,
    required bool isEnabled,
    required List<IpCidrBlock> allowedIpBlocks,
    required List<CompanionFieldValidationError> errors,
  }) {
    final String? rawWebUrl = _readTrimmedString(
      sectionMap,
      key: 'webServerUrl',
      fieldKey: 'seerr.webServerUrl',
      errors: errors,
    );
    final String? rawVpnUrl = _readTrimmedString(
      sectionMap,
      key: 'vpnServerUrl',
      fieldKey: 'seerr.vpnServerUrl',
      errors: errors,
    );
    final bool useSameUrlForVpn = _readBoolean(
      sectionMap,
      key: 'useSameUrlForVpn',
      fieldKey: 'seerr.useSameUrlForVpn',
      errors: errors,
    );
    final String? rawAuthMode = _readTrimmedString(
      sectionMap,
      key: 'authMode',
      fieldKey: 'seerr.authMode',
      errors: errors,
    );
    final String? rawIdentifier = _readTrimmedString(
      sectionMap,
      key: 'identifier',
      fieldKey: 'seerr.identifier',
      errors: errors,
    );
    final String? rawPassword = _readRawString(
      sectionMap,
      key: 'password',
      fieldKey: 'seerr.password',
      errors: errors,
    );

    final bool hasWebUrl = rawWebUrl != null && rawWebUrl.isNotEmpty;
    final bool hasVpnUrl = rawVpnUrl != null && rawVpnUrl.isNotEmpty;
    final bool hasIdentifier =
        rawIdentifier != null && rawIdentifier.isNotEmpty;
    final bool hasPassword = rawPassword != null && rawPassword.isNotEmpty;

    // WHY: Companion HTML forms serialize the default `authMode` selector even
    // when the Seerr section is left completely untouched. Only URLs, the
    // reuse toggle, or credentials indicate the user intends to submit Seerr.
    if (!hasWebUrl &&
        !hasVpnUrl &&
        !useSameUrlForVpn &&
        !hasIdentifier &&
        !hasPassword) {
      return null;
    }

    if (!isEnabled) {
      errors.add(
        const CompanionFieldValidationError(
          fieldKey: 'seerr',
          errorCode: OpenfinErrorCodes.featureFlagUnsupportedOnPlatform,
          localizationKey:
              OpenfinErrorLocalizationKeys.featureFlagUnsupportedOnPlatform,
        ),
      );
      return null;
    }

    final ({String? normalizedWebUrl, String? normalizedVpnUrl}) validatedUrls =
        _validateEndpointPair(
          sectionPrefix: 'seerr',
          rawWebUrl: rawWebUrl,
          rawVpnUrl: rawVpnUrl,
          useSameUrlForVpn: useSameUrlForVpn,
          allowedIpBlocks: allowedIpBlocks,
          errors: errors,
        );

    SeerrAuthMode? resolvedAuthMode;
    if (hasIdentifier && !hasPassword) {
      errors.add(
        const CompanionFieldValidationError(
          fieldKey: 'seerr.password',
          errorCode: OpenfinErrorCodes.invalidServerCredentials,
          localizationKey:
              OpenfinErrorLocalizationKeys.invalidServerCredentials,
        ),
      );
    } else if (!hasIdentifier && hasPassword) {
      errors.add(
        const CompanionFieldValidationError(
          fieldKey: 'seerr.identifier',
          errorCode: OpenfinErrorCodes.invalidServerCredentials,
          localizationKey:
              OpenfinErrorLocalizationKeys.invalidServerCredentials,
        ),
      );
    } else if (hasIdentifier && hasPassword) {
      if (rawAuthMode == null || rawAuthMode.isEmpty) {
        resolvedAuthMode = SeerrAuthMode.jellyfin;
      } else {
        resolvedAuthMode = SeerrAuthMode.tryFromStorageValue(rawAuthMode);
        if (resolvedAuthMode == null) {
          errors.add(
            const CompanionFieldValidationError(
              fieldKey: 'seerr.authMode',
              errorCode: OpenfinErrorCodes.invalidServerCredentials,
              localizationKey:
                  OpenfinErrorLocalizationKeys.invalidServerCredentials,
            ),
          );
        }
      }
    }

    if (validatedUrls.normalizedWebUrl == null &&
        validatedUrls.normalizedVpnUrl == null) {
      return null;
    }

    // WHY: Companion HTML forms default the "Use the same URL over VPN"
    // checkbox to unchecked (`false`). When a user submits a Web HTTPS URL
    // without a separate VPN URL, normalizing `effectiveUseSameUrlForVpn` to
    // `true` avoids downstream `OPENFIN_MISSING_VPN_MODE_SERVER_URL` failures.
    final bool effectiveUseSameUrlForVpn =
        useSameUrlForVpn ||
        (validatedUrls.normalizedWebUrl != null &&
            validatedUrls.normalizedVpnUrl == null);

    return CompanionSeerrSubmission(
      webServerUrl: validatedUrls.normalizedWebUrl,
      vpnServerUrl: validatedUrls.normalizedVpnUrl,
      useSameUrlForVpn: effectiveUseSameUrlForVpn,
      authMode: resolvedAuthMode,
      identifier: hasIdentifier ? rawIdentifier : null,
      password: hasPassword ? rawPassword : null,
    );
  }

  static ({String? normalizedWebUrl, String? normalizedVpnUrl})
  _validateEndpointPair({
    required String sectionPrefix,
    required String? rawWebUrl,
    required String? rawVpnUrl,
    required bool useSameUrlForVpn,
    required List<IpCidrBlock> allowedIpBlocks,
    required List<CompanionFieldValidationError> errors,
  }) {
    final bool hasWebUrl = rawWebUrl != null && rawWebUrl.isNotEmpty;
    final bool hasVpnUrl = rawVpnUrl != null && rawVpnUrl.isNotEmpty;

    String? normalizedWebUrl;
    if (hasWebUrl) {
      if (OpenfinServerUrlValidator.isExplicitCleartextHttpUrl(rawWebUrl)) {
        errors.add(
          CompanionFieldValidationError(
            fieldKey: '$sectionPrefix.webServerUrl',
            errorCode: OpenfinErrorCodes.insecureHttpUrlRejected,
            localizationKey:
                OpenfinErrorLocalizationKeys.insecureHttpUrlRejected,
          ),
        );
      } else {
        normalizedWebUrl = OpenfinServerUrlValidator.tryNormalizeUserInputUrl(
          rawWebUrl,
        );
        if (normalizedWebUrl == null) {
          errors.add(
            CompanionFieldValidationError(
              fieldKey: '$sectionPrefix.webServerUrl',
              errorCode: OpenfinErrorCodes.invalidServerUrl,
              localizationKey: OpenfinErrorLocalizationKeys.invalidServerUrl,
            ),
          );
        }
      }
    }

    String? normalizedVpnUrl;
    if (useSameUrlForVpn) {
      if (!hasWebUrl) {
        errors.add(
          CompanionFieldValidationError(
            fieldKey: '$sectionPrefix.webServerUrl',
            errorCode: OpenfinErrorCodes.missingWebModeServerUrl,
            localizationKey:
                OpenfinErrorLocalizationKeys.missingWebModeServerUrl,
          ),
        );
      }
    } else if (hasVpnUrl) {
      normalizedVpnUrl = OpenfinServerUrlValidator.tryNormalizeVpnUserInputUrl(
        rawVpnUrl,
        allowedIpBlocks: allowedIpBlocks,
      );
      if (normalizedVpnUrl == null) {
        errors.add(
          CompanionFieldValidationError(
            fieldKey: '$sectionPrefix.vpnServerUrl',
            errorCode: OpenfinErrorCodes.disallowedVpnServerUrl,
            localizationKey:
                OpenfinErrorLocalizationKeys.disallowedVpnServerUrl,
          ),
        );
      }
    }

    if (!hasWebUrl && !hasVpnUrl && !useSameUrlForVpn) {
      errors.add(
        CompanionFieldValidationError(
          fieldKey: '$sectionPrefix.webServerUrl',
          errorCode: OpenfinErrorCodes.invalidServerUrl,
          localizationKey: OpenfinErrorLocalizationKeys.invalidServerUrl,
        ),
      );
    }

    return (
      normalizedWebUrl: normalizedWebUrl,
      normalizedVpnUrl: normalizedVpnUrl,
    );
  }

  static String? _readTrimmedString(
    Map<Object?, Object?> sectionMap, {
    required String key,
    required String fieldKey,
    required List<CompanionFieldValidationError> errors,
  }) {
    final Object? rawValue = sectionMap[key];
    if (rawValue == null) {
      return null;
    }
    if (rawValue is! String) {
      errors.add(
        CompanionFieldValidationError(
          fieldKey: fieldKey,
          errorCode: OpenfinErrorCodes.companionOnboardingInvalidPayload,
          localizationKey:
              OpenfinErrorLocalizationKeys.companionOnboardingInvalidPayload,
        ),
      );
      return null;
    }
    return rawValue.trim();
  }

  static String? _readRawString(
    Map<Object?, Object?> sectionMap, {
    required String key,
    required String fieldKey,
    required List<CompanionFieldValidationError> errors,
  }) {
    final Object? rawValue = sectionMap[key];
    if (rawValue == null) {
      return null;
    }
    if (rawValue is! String) {
      errors.add(
        CompanionFieldValidationError(
          fieldKey: fieldKey,
          errorCode: OpenfinErrorCodes.companionOnboardingInvalidPayload,
          localizationKey:
              OpenfinErrorLocalizationKeys.companionOnboardingInvalidPayload,
        ),
      );
      return null;
    }
    return rawValue;
  }

  static bool _readBoolean(
    Map<Object?, Object?> sectionMap, {
    required String key,
    required String fieldKey,
    required List<CompanionFieldValidationError> errors,
  }) {
    final Object? rawValue = sectionMap[key];
    if (rawValue == null) {
      return false;
    }
    if (rawValue is! bool) {
      errors.add(
        CompanionFieldValidationError(
          fieldKey: fieldKey,
          errorCode: OpenfinErrorCodes.companionOnboardingInvalidPayload,
          localizationKey:
              OpenfinErrorLocalizationKeys.companionOnboardingInvalidPayload,
        ),
      );
      return false;
    }
    return rawValue;
  }
}

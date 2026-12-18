import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/models/bootstrap/startup_preferences_snapshot.dart';
import '../../../domain/models/components/component_variant_preferences.dart';
import '../../../domain/models/feature_flags/feature_flag_state.dart';
import '../../../domain/models/network/network_transport_mode.dart';
import '../../../domain/models/preferences/media_detail_display_preferences.dart';
import '../../../domain/models/preferences/openfin_language_preference.dart';
import '../../../domain/models/preferences/openfin_theme_preferences.dart';
import '../../../domain/models/preferences/subtitle_appearance_preferences.dart';
import '../../../domain/requests/bootstrap/hydrate_startup_preferences_request.dart';
import '../../../domain/requests/components/get_component_variant_preferences_request.dart';
import '../../../domain/requests/feature_flags/get_feature_flags_request.dart';
import '../../../domain/requests/network/get_network_transport_mode_request.dart';
import '../../../domain/requests/preferences/get_language_preference_request.dart';
import '../../../domain/requests/preferences/get_media_detail_preferences_request.dart';
import '../../../domain/requests/preferences/get_subtitle_preferences_request.dart';
import '../../../domain/requests/preferences/get_theme_preferences_request.dart';
import '../../../domain/results/collection_result.dart';
import '../../../domain/results/object_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/results/result_action_type.dart';
import '../../../domain/results/result_status.dart';
import '../../../domain/services/bootstrap/startup_preferences_hydration_service.dart';
import '../../../domain/services/components/component_variant_preferences_service.dart';
import '../../../domain/services/feature_flags/feature_flag_service.dart';
import '../../../domain/services/network/network_transport_preferences_service.dart';
import '../../../domain/services/preferences/language_preference_service.dart';
import '../../../domain/services/preferences/media_detail_preferences_service.dart';
import '../../../domain/services/preferences/subtitle_preferences_service.dart';
import '../../../domain/services/preferences/theme_preferences_service.dart';

/// Pure-Dart implementation of [StartupPreferencesHydrationService] that loads
/// persisted appearance preferences, language preference, runtime feature
/// flags, and component variant selections in parallel before Frame 1 mounts.
///
/// ### Behavioral Invariants
/// - **Parallel Non-Blocking Hydration**: Launches theme, language, feature
///   flag, and component variant reads concurrently so cold-start latency
///   equals the single slowest local read rather than their sum.
/// - **Group-Isolated Corruption Recovery**: If one preference payload on disk
///   is corrupted (or contains a tampered core-required flag override), only
///   that group recovers to safe defaults while sibling valid groups are
///   preserved verbatim, returning `ResultStatus.partialSuccess` with the
///   per-group recovery errors recorded on [StartupPreferencesSnapshot].
final class LocalStartupPreferencesHydrationService
    implements StartupPreferencesHydrationService {
  /// Creates a [LocalStartupPreferencesHydrationService] coordinating
  /// [themePreferencesService], [languagePreferenceService],
  /// [featureFlagService], optional [componentVariantPreferencesService],
  /// optional [mediaDetailPreferencesService], and optional
  /// [subtitlePreferencesService].
  const LocalStartupPreferencesHydrationService({
    required ThemePreferencesService themePreferencesService,
    required LanguagePreferenceService languagePreferenceService,
    required FeatureFlagService featureFlagService,
    ComponentVariantPreferencesService? componentVariantPreferencesService,
    MediaDetailPreferencesService? mediaDetailPreferencesService,
    SubtitlePreferencesService? subtitlePreferencesService,
    NetworkTransportPreferencesService? networkTransportPreferencesService,
  }) : _themePreferencesService = themePreferencesService,
       _languagePreferenceService = languagePreferenceService,
       _featureFlagService = featureFlagService,
       _componentVariantPreferencesService = componentVariantPreferencesService,
       _mediaDetailPreferencesService = mediaDetailPreferencesService,
       _subtitlePreferencesService = subtitlePreferencesService,
       _networkTransportPreferencesService = networkTransportPreferencesService;

  /// Service loading persisted appearance preferences.
  final ThemePreferencesService _themePreferencesService;

  /// Service loading the persisted application language preference.
  final LanguagePreferenceService _languagePreferenceService;

  /// Service loading persisted runtime feature flag overrides.
  final FeatureFlagService _featureFlagService;

  /// Optional service loading persisted UI component variant selections.
  final ComponentVariantPreferencesService? _componentVariantPreferencesService;

  /// Optional service loading persisted Media Detail metadata pill visibility
  /// preferences.
  final MediaDetailPreferencesService? _mediaDetailPreferencesService;

  /// Optional service loading persisted text subtitle appearance preferences.
  final SubtitlePreferencesService? _subtitlePreferencesService;

  /// Optional service loading the persisted `Web` vs `VPN` network transport
  /// mode prior to Frame 1 so the fail-closed VPN gate is armed synchronously.
  final NetworkTransportPreferencesService? _networkTransportPreferencesService;

  @override
  Future<ObjectResult<StartupPreferencesSnapshot>> hydrateStartupPreferences(
    HydrateStartupPreferencesRequest request,
  ) async {
    try {
      final Future<ObjectResult<OpenfinThemePreferences>> themeFuture =
          _themePreferencesService.getThemePreferences(
            GetThemePreferencesRequest(correlationId: request.correlationId),
          );
      final Future<ObjectResult<OpenfinLanguagePreference>> languageFuture =
          _languagePreferenceService.getLanguagePreference(
            GetLanguagePreferenceRequest(correlationId: request.correlationId),
          );
      final Future<CollectionResult<FeatureFlagState>> featureFlagsFuture =
          _featureFlagService.getFeatureFlags(
            GetFeatureFlagsRequest(correlationId: request.correlationId),
          );
      final ComponentVariantPreferencesService? componentVariantsService =
          _componentVariantPreferencesService;
      final Future<ObjectResult<ComponentVariantPreferences>>
      componentVariantsFuture = componentVariantsService != null
          ? componentVariantsService.getComponentVariantPreferences(
              GetComponentVariantPreferencesRequest(
                correlationId: request.correlationId,
              ),
            )
          : Future<ObjectResult<ComponentVariantPreferences>>.value(
              const ObjectResult<ComponentVariantPreferences>.success(
                actionType: ResultActionType.fetch,
                data: ComponentVariantPreferences.empty,
              ),
            );

      final MediaDetailPreferencesService? mediaDetailService =
          _mediaDetailPreferencesService;
      final Future<ObjectResult<MediaDetailDisplayPreferences>>
      mediaDetailPreferencesFuture = mediaDetailService != null
          ? mediaDetailService.getMediaDetailPreferences(
              GetMediaDetailPreferencesRequest(
                correlationId: request.correlationId,
              ),
            )
          : Future<ObjectResult<MediaDetailDisplayPreferences>>.value(
              const ObjectResult<MediaDetailDisplayPreferences>.success(
                actionType: ResultActionType.fetch,
                data: MediaDetailDisplayPreferences.defaults,
              ),
            );

      final SubtitlePreferencesService? subtitleService =
          _subtitlePreferencesService;
      final Future<ObjectResult<SubtitleAppearancePreferences>>
      subtitlePreferencesFuture = subtitleService != null
          ? subtitleService.getSubtitlePreferences(
              GetSubtitlePreferencesRequest(
                correlationId: request.correlationId,
              ),
            )
          : Future<ObjectResult<SubtitleAppearancePreferences>>.value(
              const ObjectResult<SubtitleAppearancePreferences>.success(
                actionType: ResultActionType.fetch,
                data: SubtitleAppearancePreferences.defaults,
              ),
            );

      final NetworkTransportPreferencesService? transportService =
          _networkTransportPreferencesService;
      final Future<ObjectResult<NetworkTransportMode>> networkTransportFuture =
          transportService != null
          ? transportService.getTransportMode(
              GetNetworkTransportModeRequest(
                correlationId: request.correlationId,
              ),
            )
          : Future<ObjectResult<NetworkTransportMode>>.value(
              const ObjectResult<NetworkTransportMode>.success(
                actionType: ResultActionType.fetch,
                data: NetworkTransportMode.web,
              ),
            );

      final (
        ObjectResult<OpenfinThemePreferences> themeResult,
        ObjectResult<OpenfinLanguagePreference> languageResult,
        CollectionResult<FeatureFlagState> featureFlagsResult,
        ObjectResult<ComponentVariantPreferences> componentVariantsResult,
        ObjectResult<MediaDetailDisplayPreferences>
        mediaDetailPreferencesResult,
        ObjectResult<SubtitleAppearancePreferences> subtitlePreferencesResult,
        ObjectResult<NetworkTransportMode> networkTransportResult,
      ) = await (
        themeFuture,
        languageFuture,
        featureFlagsFuture,
        componentVariantsFuture,
        mediaDetailPreferencesFuture,
        subtitlePreferencesFuture,
        networkTransportFuture,
      ).wait;

      final OpenfinError? themeRecoveryError = _resolveGroupError(
        isSuccess: themeResult.isSuccess && themeResult.data != null,
        error: themeResult.error,
        fallbackTechnicalMessage:
            'ThemePreferencesService failed during startup hydration; '
            'default appearance restored.',
      );
      final OpenfinError? languageRecoveryError = _resolveGroupError(
        isSuccess: languageResult.isSuccess && languageResult.data != null,
        error: languageResult.error,
        fallbackTechnicalMessage:
            'LanguagePreferenceService failed during startup hydration; '
            'system locale restored.',
      );
      final OpenfinError? featureFlagsRecoveryError = _resolveGroupError(
        isSuccess: featureFlagsResult.isSuccess,
        error: featureFlagsResult.error,
        fallbackTechnicalMessage:
            'FeatureFlagService failed during startup hydration; '
            'default feature flags restored.',
      );
      final OpenfinError? componentVariantRecoveryError = _resolveGroupError(
        isSuccess:
            componentVariantsResult.isSuccess &&
            componentVariantsResult.data != null,
        error: componentVariantsResult.error,
        fallbackTechnicalMessage:
            'ComponentVariantPreferencesService failed during startup '
            'hydration; default component variants restored.',
      );
      final OpenfinError? mediaDetailPreferencesRecoveryError =
          _resolveGroupError(
            isSuccess:
                mediaDetailPreferencesResult.isSuccess &&
                mediaDetailPreferencesResult.data != null,
            error: mediaDetailPreferencesResult.error,
            fallbackTechnicalMessage:
                'MediaDetailPreferencesService failed during startup '
                'hydration; default Media Detail pill visibility restored.',
          );
      final OpenfinError? subtitlePreferencesRecoveryError = _resolveGroupError(
        isSuccess:
            subtitlePreferencesResult.isSuccess &&
            subtitlePreferencesResult.data != null,
        error: subtitlePreferencesResult.error,
        fallbackTechnicalMessage:
            'SubtitlePreferencesService failed during startup hydration; '
            'default subtitle appearance restored.',
      );
      final OpenfinError? networkTransportRecoveryError = _resolveGroupError(
        isSuccess:
            networkTransportResult.isSuccess &&
            networkTransportResult.data != null,
        error: networkTransportResult.error,
        fallbackTechnicalMessage:
            'NetworkTransportPreferencesService failed during startup '
            'hydration; fail-closed transport recovery applied.',
      );

      final StartupPreferencesSnapshot snapshot = StartupPreferencesSnapshot(
        themePreferences:
            themeResult.data ?? OpenfinThemePreferences.defaultPreferences,
        themeRecoveryError: themeRecoveryError,
        languagePreference:
            languageResult.data ?? OpenfinLanguagePreference.system,
        languageRecoveryError: languageRecoveryError,
        featureFlags: featureFlagsResult.items,
        featureFlagsRecoveryError: featureFlagsRecoveryError,
        componentVariantPreferences:
            componentVariantsResult.data ?? ComponentVariantPreferences.empty,
        componentVariantRecoveryError: componentVariantRecoveryError,
        mediaDetailPreferences:
            mediaDetailPreferencesResult.data ??
            MediaDetailDisplayPreferences.defaults,
        mediaDetailPreferencesRecoveryError:
            mediaDetailPreferencesRecoveryError,
        subtitlePreferences:
            subtitlePreferencesResult.data ??
            SubtitleAppearancePreferences.defaults,
        subtitlePreferencesRecoveryError: subtitlePreferencesRecoveryError,
        networkTransportMode:
            networkTransportResult.data ?? NetworkTransportMode.web,
        networkTransportRecoveryError: networkTransportRecoveryError,
      );

      if (snapshot.hasRecoveryErrors) {
        return ObjectResult<StartupPreferencesSnapshot>.success(
          actionType: request.actionType,
          status: ResultStatus.partialSuccess,
          data: snapshot,
          error: snapshot.primaryRecoveryError,
        );
      }

      return ObjectResult<StartupPreferencesSnapshot>.success(
        actionType: request.actionType,
        data: snapshot,
      );
    } on Object catch (caughtError, stackTrace) {
      final OpenfinError fallbackRecoveryError = OpenfinError(
        code: OpenfinErrorCodes.preferencesStorageCorrupted,
        localizationKey:
            OpenfinErrorLocalizationKeys.preferencesStorageCorrupted,
        technicalMessage:
            'Unexpected exception during pre-first-frame preferences '
            'hydration; restored safe defaults.',
        cause: caughtError,
        stackTrace: stackTrace,
      );
      final StartupPreferencesSnapshot fallbackSnapshot =
          StartupPreferencesSnapshot(
            themePreferences: OpenfinThemePreferences.defaultPreferences,
            themeRecoveryError: fallbackRecoveryError,
            languagePreference: OpenfinLanguagePreference.system,
            featureFlags: const <FeatureFlagState>[],
          );
      return ObjectResult<StartupPreferencesSnapshot>.success(
        actionType: request.actionType,
        status: ResultStatus.partialSuccess,
        data: fallbackSnapshot,
        error: fallbackRecoveryError,
      );
    }
  }

  /// Resolves the recovery error for a single preference group.
  ///
  /// Prefers the structured [error] emitted by the underlying service; when the
  /// service reported no error yet returned an unusable result ([isSuccess] is
  /// `false`), a generic `preferencesStorageCorrupted` error with
  /// [fallbackTechnicalMessage] is synthesized. Returns `null` for clean groups.
  static OpenfinError? _resolveGroupError({
    required bool isSuccess,
    required OpenfinError? error,
    required String fallbackTechnicalMessage,
  }) {
    if (error != null) {
      return error;
    }
    if (!isSuccess) {
      return OpenfinError(
        code: OpenfinErrorCodes.preferencesStorageCorrupted,
        localizationKey:
            OpenfinErrorLocalizationKeys.preferencesStorageCorrupted,
        technicalMessage: fallbackTechnicalMessage,
      );
    }
    return null;
  }
}
